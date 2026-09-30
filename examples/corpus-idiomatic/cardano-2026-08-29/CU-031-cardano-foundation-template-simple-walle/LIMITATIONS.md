# LIMITATIONS — CU-031-cardano-foundation-template-simple-walle

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## adabasic

- ExecuteTx exactly-one intent-input selection (inputs_with + expect [x], funds.ak:35-36) inexpressible: no input enumeration/counting projection on the locked surface (ABA-08/ABA-20).
- Inline PaymentIntent decode of the intent input (funds.ak:37-38) inexpressible: only the spent output's datum is exposed (Ctx.Datum, ABA-07/ABA-08).
- Marker-policy re-check (flatten + list.find + tuple expect, funds.ak:41-48) inexpressible: no value flattening or list iteration on the locked surface.
- Exact recipient payment (sum of lovelace paid to recipient == lovelace_amt, funds.ak:49-67) inexpressible: no loop (ABA-13), no output access, no amount comparison; the source's exact-equality (not >=) decision is therefore unenforceable, not weakened.
- Marker burn check (token_minted(mint, wallet_script_hash, INTENT_MARKER, -1), funds.ak:62-63) inexpressible: no mint projection; replay protection via burn is a recorded gap.
- Parameter owner relocated into datum field Owner (ABA-24(3)) — instance/trust-model change: parameter selection moves to output-datum configuration (CU-029/CU-041 pattern).
- Parameter wallet_script_hash deliberately not relocated: its only consumers are the inexpressible intent-mechanics legs, so a datum field would be dead payload; disclosed here rather than fabricated.
- Typed DIM required where the source ignores its own spend datum (funds.ak:22) — fail-closed tightening (CU-029 recorded pattern).
- Net acceptance relation: neither weaker nor stronger. Per redeemer: on ExecuteTx the artifact is weaker — it accepts an owner-signed ExecuteTx without the intent proof (gaps above); on Withdraw it is stronger — it requires a well-formed FundsDatum carrying Owner where the source ignores its datum (funds.ak:22; typed-DIM tightening, entry above). Whole-contract, the accepted spend set equals the source's existential-over-redeemers set (every owner-signed spend, via the unconditional Withdraw leg, funds.ak:73-75) modulo the datum-presence change under the ABA-24(3) relocation: the source also accepts owner-signed spends of datum-less or arbitrary-datum UTxOs at its script address (funds.ak:22 `Option<Data>` ignored; pinned driver simple-wallet/offchain/pycardano/simple_wallet.py:182-188, "carries one (or is datum-less)"), which the artifact's typed DIM refuses.
- Sibling validators intent.ak and wallet.ak of the same template are outside this row's pinned source-path; only funds.ak is translated.
- No time-fence or deadline exists in the source, so no ABA-21 boundary mapping applies; nothing was invented to fill it.

Lane uncertainties for the reviewer: vodka/cocktail helper internals are not vendored in the pinned corpus copy (find over the corpus body returns no vodka/cocktail sources); key_signed/inputs_with/token_minted semantics were grounded in their usage within the pinned validators (funds.ak, intent.ak:24, wallet.ak) and the aiken.lock pin (sidan-lab/vodka 0.1.23), not in library source. Net acceptance is stated at two granularities (per (tx,redeemer) weaker; whole-contract equal via the source's own Withdraw escape hatch); the reviewer may want one canonical sentence in LIMITATIONS. Aiken VerificationKeyHash was typed as PaymentKeyHash (the surface's signer-hash type; matches Ctx.Signers element type and CU-030's schema note). No time-fence helper appears in this source, so ABA-21 pins nothing here. Parse route not run per lane law (controller verifies); locked-surface status is accepted-pending-route pending the controller's parse evidence.

## cabol

- Validator parameter owner: VerificationKeyHash (funds.ak:20) has no locked construct; relocated to WS-OWNER PIC X(28) VALUE SPACES (CBL-30(3) CU-084 spelling); deployment must fill it - instance/trust-model change, though an unfilled SPACES hash fails closed.
- Validator parameter wallet_script_hash: ScriptHash (funds.ak:20) declared as WS-WALLET-SCRIPT-HASH PIC X(28) VALUE SPACES; unreferenced in policy because all its consumer legs are gaps (declared so no source parameter is dropped).
- ExecuteTx leg 'exactly one spent input carrying quantity 1 of (wallet policy, INTENT_MARKER)' (funds.ak:35-36; vodka inputs_with) inexpressible - no inputs introspection; dropped.
- ExecuteTx leg 'that input's inline datum decodes as PaymentIntent{recipient, lovelace_amt, data}' (funds.ak:37-38) inexpressible - no cross-input datum view; dropped.
- ExecuteTx leg 'marker re-bind: intent value holds (wallet_script_hash, INTENT_MARKER)' (funds.ak:41-48) inexpressible - no value flatten/find; dropped.
- ExecuteTx leg 'lovelace paid to recipient equals lovelace_amt exactly (equality, not a floor)' (funds.ak:49-67) inexpressible - no outputs/address/lovelace_of view; dropped.
- ExecuteTx leg 'marker burned at quantity -1' (vodka token_minted, funds.ak:62-63) inexpressible - no mint view on the locked surface; dropped.
- ExecuteTx arm fail-closed (CBL-28(b)): REJECT after the owner-signature leg; net acceptance relation strictly stronger than source - artifact accepts only owner-signed Withdraw sweeps (Withdraw arm itself neither weaker nor stronger).
- Spending-datum LINKAGE position left an opaque FILLER: the source ignores its datum (Option<Data>), and any typed or OPTIONAL view would reject shapes the source accepts.

Lane uncertainties for the reviewer: intent.ak's comment says the intent is read 'as a reference input', but funds.ak filters spent tx.inputs and the pycardano driver spends the intent UTxO as a script input; I followed the code (consumed input) for the banner wording. VALIDATE SIGNATURE OF WS-OWNER USING TX-INFO OF SCRIPT-CONTEXT composes FC02's bare scratch target with LOCK's explicit USING clause; each half is attested, the composition itself has no canonical or accepted-pilot direct precedent. Per the ask I ran no parser, build, or compiler, so parse behavior of the locked forms (including the A6-expected rejection by today's pre-lock route) is unverified in this lane; the controller verifies. The sibling .abas/.clog/.karda/.pascard files in the unit directory are other lanes' artifacts; this lane wrote only the .cabol.

## cardalog

- owner: VerificationKeyHash parameter relocated to deployment relation funds_owner/1 (no validator-parameter construct; datum relocation would change policy — spent datum Option<Data> ignored); values fixed at deployment, none fabricated (CLG-19.3)
- wallet_script_hash: ScriptHash parameter has no call site — it feeds only intent-input/value/mint checks with no attested relation (CU-019 factory_marker_policy precedent)
- ExecuteTx exactly-one intent-input selection (inputs |> inputs_with + expect, funds.ak:35-36) inexpressible: no tx-inputs relation on the locked surface
- ExecuteTx inline-datum decode of the intent UTxO (funds.ak:37) inexpressible
- ExecuteTx PaymentIntent{recipient, lovelace_amt} destructuring (funds.ak:38, intent.ak:11-15) inexpressible
- ExecuteTx marker-policy re-bind via flatten |> list.find + expect Some((wallet_script_hash, "INTENT_MARKER", _)) (funds.ak:41-48) inexpressible
- ExecuteTx exact payment equality amt_to_recipient == lovelace_amt (outputs fold + lovelace_of, funds.ak:49-67) inexpressible: no outputs/lovelace aggregation relation attested on the locked surface
- ExecuteTx marker burn token_minted(mint, wallet_script_hash, "INTENT_MARKER", -1) (funds.ak:62-63) inexpressible: no mint-field relation
- Net acceptance weaker than source on the ExecuteTx leg: any owner-signed Constr-0 spend is accepted without the gapped intent-consumption/exact-payment/burn conditions; Withdraw leg and non-Spending/other-redeemer rejection match the source (CLG-17)
- funds_owner/1 is clauseless pending deployment facts: as shipped the signer leg fails closed, so the artifact accepts nothing until deployment supplies the owner; the recorded net acceptance relation describes the post-deployment program.
- Ignored spent-datum slot _OwnDatum (artifact:112,125) has no locked-fixture precedent (fixture binds just(...)); chosen because the source ignores its spent datum (_datum_opt: Option<Data>, funds.ak:22); the schema still validates the position per LD-D1.
- Tag dispatch rides body relations over tx_redeemer_constr, not a redeemer-pattern head (unattested, CLG-15); whole locked surface is accepted-pending-route per A6
- LD-D3 directive declarations (`:- predicate/1`, `:- argument/4`, `:- determinism/2`, artifact:75-89) used for the five local relations: authority-sanctioned supplemental forms that no canonical `.clog` uses yet (CLG-12); the `integer` type atom is taken from the pre-lock FC05 vocabulary (dispatch.clog:6-14) — pending-route with the whole artifact.
- No datum module imported: spent datum is untyped Option<Data>; PaymentIntent is the companion intent UTxO's datum

Lane uncertainties for the reviewer: vodka 0.1.23 helper sources are not in the pinned corpus snapshot (aiken.lock:10-12 pins sidan-lab/vodka 0.1.23; corpus search found only aiken-design-patterns hits), so inputs_with/token_minted semantics are read from funds.ak's own usage and comments; the six affected checks are inexpressible on this surface regardless, but exact helper behavior (e.g. inputs_with matching) is unverified against the library. tx_redeemer_constr/1 is used without local declaration following accepted pilot precedent (CU-017/CU-019), treated as imported from cardano_plutus_v3. date field pinned to 2026-09-22 by the ask though today is 2026-09-23. No compiler route was run per lane law; the controller owns verification (hash check WAS run: shasum -a 256 matched).

## karda

- Redeemer dispatch (ExecuteTx/Withdraw) has no locked construct (KRD-15(4)); both arms collapse to the shared owner-signature leg, losing per-redeemer granularity.
- inputs_with selection of the single intent-marker wallet input (source lines 35-36) untranslated — input traversal views are pre-lock route only (KRD-15(5)).
- Inline-datum read of another output and PaymentIntent decode (source lines 37-38) untranslated — foreign-output datum access is not a sanctioned TxInfo view (KRD-06).
- Marker policy re-check over the flattened output value (source lines 41-48) untranslated — value flattening/find traversal is pre-lock route only (KRD-15(5)).
- Exact-payment leg, sum of lovelace to recipient == lovelace_amt (source lines 49-60, 67), untranslated — output/value sums are pre-lock route only (KRD-15(5)); no weaker surrogate stated.
- Marker-burn leg token_minted(mint, wallet, "INTENT_MARKER", -1) (source lines 62-63, 67) untranslated — mint/policy inspection is pre-lock route only (KRD-15(6)); no surrogate stated.
- owner validator parameter relocated to datum field `owner (PubKeyHash, constrType tag 0) per KRD-19(3): instance/trust-model change — the spent UTxO must now carry the datum where the source required none.
- wallet_script_hash parameter dropped with the ExecuteTx path: no ScriptHash constrType field type is attested (fixture module form attests PubKeyHash and POSIXTime) and no identity-literal spelling exists (KRD-12); nothing fabricated.
- Net acceptance relation: neither weaker nor stronger — the artifact accepts exactly the owner-signed spends carrying the relocated datum, equal to the source's existential-over-redeemers set modulo the datum-presence change; the exact-payment and anti-replay burn enforcement is lost per redeemer but the source's Withdraw arm already admits those owner-signed flows.
- No syntax-route check run (lane law forbids builds/parsers; base-commit route rejects the locked surface per the style guide's verification note) — accepted-pending-route per A6, controller re-verifies.

Lane uncertainties for the reviewer: The net-equal acceptance claim rests on Withdraw being exactly the owner signature (source line 75) and ExecuteTx implying it (line 67); I read that from the verified source file. If the controller prefers the ExecuteTx flow represented despite the collapse, the family idiom (separate artifacts per decision path, KRD-15(4)) conflicts with this lane's one-artifact law — controller call. FundsDatumV1/FundsDatum spelling is chosen by analogy to CU-032's SimpleWalletDatumV1; the module is not written by this lane (interlock I-6) and must resolve from the installed module set like VestingDatumV1. No syntax-route check was run: the ask forbids builds/parsers, and the style guide's verification note records the base-commit route rejecting the locked fixture — accepted-pending-route per A6, controller re-verifies at the integration gate.

## pascard

- ExecuteTx exactly-one-intent-input selection (inputs_with + expect [x], funds.ak:35-36) inexpressible - no collection iteration (PAS-15(6)) or FindOutput-style lookup (PAS-15(8)); dropped.
- Inline-datum decode of the consumed intent input (funds.ak:37-38) inexpressible - surface reads only the spent output's own datum; dropped.
- Marker-provenance re-check of wallet_script_hash against the marker's currency symbol (funds.ak:41-48) inexpressible - no value decomposition; wallet_script_hash has no surviving use and was not carried as a dead datum field (disclosed, not relocated).
- Marker burn token_minted(mint, wallet_script_hash, INTENT_MARKER, -1) (funds.ak:62-63) inexpressible - only the positive one-shot MintsExactlyOne() is evidenced (FC04), which asserts the opposite of a burn; not used, so burn-based replay protection is lost.
- Exact-equality payment amount (funds.ak:67) rendered as ValuePaidToAtLeast (PAS-12; ValuePaidToExactly is a forbidden invented form) - artifact accepts overpayment tips the source rejects.
- Trust-model move: owner (validator parameter) and PaymentIntent fields relocated from script configuration / the intent UTxO's inline datum to the spent output's datum (PAS-21(3)) - a recorded instance/trust-model deviation, no key hash invented.
- recipient typed Address in source; rendered PaymentKeyHash (only evidenced identity type, PAS-15(10)) - script-address recipients unrepresentable.
- PaymentIntent.data: ByteArray field dropped - no ByteArray/opaque-bytes type on the surface; field is policy-unread.
- Source funds datum is unused Option<Data>; artifact instead requires a well-formed FundsDatum on the spent output - an added constraint the source lacks.
- Net acceptance relation: neither weaker nor stronger - drops intent-flow constraints while adding the datum-shape requirement and moving signer/recipient/amount selection into the datum; neither accepting set contains the other.
- No validity-interval constraint exists in the source; none added (informational, not a deviation).
- Parse gate (dune exec pascard -- parse) NOT run - ask forbids parsers/builds; controller owns verification (accepted-pending-route per A5/A6).

Lane uncertainties for the reviewer: Shell: the ask pins no shell; I chose PAS-17 shell 2 matching CU-030 (W1 sibling, same repo) over shell 1 (CU-005) so purpose is source-visible; the shell-2 + action-enum + case-dispatch composition follows CU-030 exactly. Relocating the PaymentIntent fields onto the spent datum (they live on the consumed intent UTxO in the source) is my reading of PAS-21(3)'s relocation default applied to source-read data; a reviewer could prefer a minimal owner-only datum with the whole ExecuteTx flow recorded as gaps (then both branches coincide). wallet_script_hash was deliberately NOT carried as a datum field since all three of its uses are inexpressible; a dead field seemed worse than disclosure. lovelace_amt rendered lovelaceAmt per the PAS-14 snake_case ban; CU-005 kept source snake_case, so convention varies. Program name matches CU-032's expansion of the same truncated slug. Parse gate NOT run (ask forbids parsers/compiles; controller verifies per A5/A6).

Controller unit-level reconciliation (T-31 final review, 2026-09-30): the unit's five languages disclose two splits, each sanctioned per-cell by its own language's ladder; this note records the controller's unit-level endorsement so the registry describes one reviewed unit. (1) ExecuteTx continuation posture: cabol's Constr-0 arm requires the owner signature and then rejects unconditionally (the continuation cannot be verified on the locked surface; CBL-28(b) — accepting without the continuation legs would authorize draining the vault; LIMITATIONS:32 'strictly stronger'), while pascard/adabasic/karda/cardalog accept ExecuteTx on the owner signature alone ('ExecuteTx weaker' per cell) — the source's own authorization root, with the unverifiable continuation recorded as a gap rather than a reject trigger. (2) Owner carrier: cabol keeps WS-OWNER as a VALUE SPACES placeholder with relocation rejected as policy-changing (CBL-30(3)) and cardalog carries funds_owner/1 clauseless on the same reasoning, while pascard/adabasic/karda relocate the owner into a datum key-hash field, each disclosing its trust-model change. All five choices are individually disclosed and reviewer-sanctioned (w1-r1 O-6 ruled the granularity wording a non-defect); per-language rung discretion within the sanctioned ladders is the campaign's recorded convention, and no cell is silent about its own direction. Harmonization (fail-closed on the continuation, as in cabol) remains available to any future revise.
