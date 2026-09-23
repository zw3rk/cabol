# LIMITATIONS — CU-154-plutus-apps-use-case-vesting

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## adabasic

- Retention leg (validate line 140: locked >= remainingFrom t1 + remainingFrom t2) inexpressible: no value-locked-by projection, no Value arithmetic/comparison, no interval containment, no loop — ABA-20 gaps; artifact fails closed, accepts nothing (strictly stronger than source).
- Signer leg (line 145) expressible in isolation (ABA-15 form) but deliberately not spelled: acceptance without the retention proof would authorize draining unvested tranches (ABA-22(b) fail-closed).
- Validator parameters (two tranches: POSIX date + Value; owner PaymentPubKeyHash) have no locked construct; ABA-24(3) datum relocation declined and disclosed (dead fields; trust-model change).
- Source datum and redeemer are unit: no USES schema, no DIM, no SELECT CASE written — nothing to decode.
- Off-chain contract half untranslated: vest funds/retrieve funds endpoints, liveness Alive/Dead accounting, InsufficientFundsError pre-check, payIntoContract balancing are client code with no on-chain counterpart on this surface.
- Contract/validator names are ABI-neutral choices (PlutusAppsVesting/Retrieve, mirroring sibling CU-144), deviating from ABA-17's Family* shape; flagged for controller reconciliation.
- availableFrom's inclusive-from boundary (Interval.from d contains range) is described in comments only; no time comparison spelled, so ABA-21 helper mapping does not arise.
- Parse check (dune exec adabasic -- parse) not run — forbidden by the work order; controller owns route verification.
- No LIMITATIONS.md/VERIFICATION.md written — controller-owned per the work order; gaps and provenance live here and in the artifact's provenance comments.

Lane uncertainties for the reviewer: Parse route NOT run: the work order forbids running parsers/compilers (controller verifies); every form used is fixture/authority-sanctioned, so accepted-pending-route per A5/A6 is the controller's to establish. Three judgment calls for the senior reviewer: (1) contract/validator names PlutusAppsVesting/Retrieve mirror sibling CU-144 (same source repo) rather than ABA-17's Family* shape; ABI-neutral either way (LD-A3). (2) ABA-24(3) datum relocation default declined — relocated fields would be read by no statement and would move the owner from a trusted constant to transaction-supplied data; disclosed at .abas:44-53. (3) The expressible signer leg is described in comments but not spelled before the REJECT, following the accepted CU-144/CU-032/CU-001 bare-REJECT precedent for a partially-expressible policy.

## cabol

- Value-accounting leg inexpressible: no Value type, no valueLockedBy/ownHash intrinsic, no Value geq (CBL-25/CBL-26) — remainingActual >= remainingExpected is untranslated.
- Net acceptance relation: artifact is strictly stronger than the source (accepted set is a subset) — it accepts exactly owner-signed spends whose validity range starts at or after both tranche dates (fully-vested region, where source remainingExpected = 0); source-permitted partial withdrawals between the dates and pre-vest full re-locks reject here (CBL-28(b) fail-closed).
- VestingParams relocated from validator parameters to the spending datum (CBL-30(3) instance/trust-model change); the source datum and redeemer are unit ().
- Tranche amounts are carried as opaque Data positions (no Value representation exists to type them) and are not policy-readable.
- Off-chain endpoints (vest funds/retrieve funds, InsufficientFundsError, Alive/Dead liveness, mustValidateInTimeRange/mustBeSignedBy drivers) untranslated — wallet-side tx assembly with no on-chain expression.
- Infinite/malformed validity lower bounds reject when the checked lower-bound view is evaluated; the source treats them as nothing-available and could still accept a full re-lock transaction (fail-closed direction, disclosed).
- Uses locked-surface forms (USAGE DATA TAG n, OPTIONAL, USAGE POSIX-TIME/-RANGE, VALIDATE ... USING) expected to be rejected by today's pre-lock parse route per style-guide A6 — parse not run per the ask's no-parser rule; accepted-pending-route, controller verifies.
- Header sha256 banner line is 87 columns (exceeds fixed-form Area B col 72), matching the accepted CU-144 sibling convention; forced by the one-token-per-line header requirement.

Lane uncertainties for the reviewer: Posture judgment: signature-only would be fail-open on the value leg, so I took CBL-28(b) — the expressible time sub-legs as hard gates; a reviewer might prefer the CU-089 reject-all shape (also CBL-28-conformant). The Interval.from-contains → IS AT OR AFTER mapping follows CBL-27's opshin contains(make_from(d),r) pin; Plutus's own Interval.contains has no direct campaign precedent but is the same F>=d shape, read from the source (Vesting.hs:109-116), not from a Plutus doc fetched this session. Datum field order (d1,a1,d2,a2,owner) is my flattening of the nested source record. Per the ask I ran no parser/build: locked forms are expected to fail the pre-lock route (style-guide A6); the controller verifies.

## cardalog

- Value-preservation conjunct (Vesting.hs:134-140) inexpressible (CLG-15): no tx-output/own-address relation for valueLockedBy, no multi-asset Value type or geq/+/-/zero algebra, no Value literal form; carried by declared-clauseless unvested_value_preserved/1.
- Posture CLG-17(b) fail-closed: entry accepts no context; net acceptance relation is stronger than the source — rejects every context, including every context the source accepts; supplying deployment facts would NOT complete the policy (the comparison itself has no surface spelling).
- Validator parameters (two tranches + owner, :93-99, applied :152-155) relocate to deployment relations (CLG-19.3, CU-019/CU-144 disposition): vesting_owner/1 declared without facts; instance/trust-model change — parameter selection moves to deployment configuration.
- Tranche dates/amounts have no call site: they feed only the gapped conjunct (CU-019 marker-policy precedent).
- Time-fence mapping recorded in header, not coded: availableFrom's contains(from d) range would spell tx_validity_start(TxInfo, From), From >= TrancheDate (CLG-16, inclusive, exact on finite bounds per pinned Interval.hs:355-356/298-299/402-410/277-279/230); no standalone goal written because the source states no independent time conjunct — coding it would reject source-accepted early spends that leave value and accept source-rejected drains after the dates.
- Edge deviations of the recorded mapping, immaterial under the fail-closed entry: infinite/malformed validity lower bounds fail tx_validity_start/2 where the source treats the tranche as unavailable; empty validity ranges are contained per Interval.hs:404 while the checked view has no emptiness notion.
- Off-chain PAB logic (endpoints :73-75, address helper :159-160, error type :162-171, contract loop :173-181, vest/retrieve builders :183-194/:198-234 incl. availableAt/InsufficientFundsError) has no on-chain locked-surface counterpart; untranslated by design.
- LD-D3 directive forms (:- predicate/argument/determinism) are authority-sanctioned supplemental forms, not fixture-attested (CLG-12); traversal_bound is fixture-attested.
- Locked-form artifact: accepted-pending-route per A6 — the campaign check route still rejects the locked fixture surface at the base commit; no check was run this session (lane runs no compiler; controller verifies).
- Reviewer field left 'queued' per CLG-19.1; senior review pending, no self-acceptance.

Lane uncertainties for the reviewer: Mechanism choice: the gapped conjunct is carried by a declared-but-clauseless relation (attested CU-144/CU-019) rather than CU-017's literal no-clause entry; effect is identical (entry matches no admissible context) but a reviewer may prefer the bare form. Sibling-language CU-154 artifacts (.pascard/.cabol/.karda/.abas) appeared in the unit directory while this lane worked; I did not read them — per-language posture reconciliation is controller-owned (CLG-18) and this lane's subject choice (validate is the sole on-chain policy) is unambiguous. The interval mapping cites the pinned IntersectMBO/plutus@c3077e3665ff V1 Interval.hs (from/contains/lowerBound/inclusiveLowerBound read directly); plutus-apps' Ledger.Interval re-export source is absent from the sparse pinned checkout, so that hop rests on the import chain. No compiler check was run (lane law; controller verifies).

## karda

- Source value-preservation leg (valueLockedBy/ownHash output-value traversal + Value.geq, Vesting.hs:134-140) has no locked-surface spelling (KRD-15(5)/(6); no Value type); artifact fails closed in the partially-released regime.
- Net acceptance relation vs source: strictly stronger - never accepts a source-rejected spend; rejects source-admissible owner-signed partial retrievals before both tranche dates (relation stated in artifact header per KRD-17).
- VestingParams relocated into the VestingDatumV1.VestingDatum datum record (KRD-19(3)) - instance/trust-model change: tranche/owner selection moves to output-datum configuration; per-parameter script address of typedValidator (Vesting.hs:149-160) does not survive.
- Tranche amounts (Values) omitted from the datum record: no multi-asset Value type on the locked surface; a lovelace-integer narrowing was not fabricated; amount configuration is not expressible (acceptance unaffected - amounts are consulted only by the fail-closed leg).
- Spend requires a decodable VestingDatum on the spent UTxO where the source carried a () datum (combinator boundary, KRD-15(3)).
- () redeemer never reaches the policy (KRD-15(4)); the source ignores it too, so no acceptance change thereby.
- Offchain client machinery (vest/retrieve endpoints, Liveness loop, InsufficientFundsError, totalAmount/availableAt, testnet contractAddress, Vesting.hs:101-122,159-234) has no on-chain locked-surface representation; on-chain validator subset translated faithfully.
- Signature gate sequenced before the tranche gates; the source checks the value leg first - acceptance-neutral (conjunction order affects diagnostics only).
- Syntax route not run (lane law: no builds/parsers/compilers in the lane; controller verifies); locked-surface artifact is accepted-pending-route per the style guide's verification note / checklist A6.

Lane uncertainties for the reviewer: The containment->'>=' mapping rests on the standard Plutus Interval.contains/Interval.from hull semantics as used at Vesting.hs:109-116; the Interval library source is not in the pinned plutus-apps snapshot, so I could not re-read it here. The mapping agrees with the KRD-16 opshin-contains ruling (CU-112 .karda:39, r1 ACCEPT) and the fixture's own >= spelling. valueLockedBy's direction (value this tx pays back to the script's own address) is read from standard Plutus Contexts documentation, not pinned source; either reading keeps the leg inexpressible and the fully-released regime vacuous, so the acceptance relation is unaffected. The VestingDatumV1 module record (tranche1Date/tranche2Date/owner) is described in the header; module files are integration/controller-owned (single-file lane law). Reviewer stays queued; no self-accept.

## pascard

- Value-conservation leg dropped: valueLockedBy(own) >= remainingFrom tranche1 + remainingFrom tranche2 (Vesting.hs:134-140) has no form — no value-locked-by-script construct; Value ops, arithmetic, conditionals are PAS-15(12)/(11)/(5) gaps; net relation: artifact is strictly weaker than the source (fail-open on this leg), not fail-closed.
- No validity guard substituted for the dropped leg: StartsAfter/StartsAtOrAfter on tranche dates would invent policy the source lacks (it admits owner-signed txs before vesting when enough value stays locked).
- Validator parameters relocated to the datum (PAS-21(3)): trust-model change — per-output tranche/owner configuration becomes possible where the source fixes one configuration per validator instance; no key hash invented.
- Source datum and redeemer are both () — the datum now carries the relocated configuration and the redeemer stays unconstrained.
- Tranche amounts are multi-asset Values in the source; rendered as Integer fields (single-asset scale) — PAS-15(10) — unread, their only use was the dropped leg.
- Tranche dates are POSIXTime in the source; rendered as Integer fields (no PosixTime type, PAS-15(10)), no unit conversion — unread, only used by the dropped leg.
- Helpers totalAmount/availableFrom/remainingFrom/availableAt have no declaration form on this surface (PAS-15(7)) — described in the header, not declared.
- Off-chain contract (vest funds / retrieve funds endpoints, liveness bookkeeping, InsufficientFundsError, tx building and submission, Vesting.hs:162-234) untranslated — wallet/PAB host orchestration; no procedures-as-effects or I/O (PAS-15(14)).
- Parse gate not run: the ask forbids running parsers/builds; the controller verifies (dune exec pascard -- parse). Artifact uses only PAS-17(2) route-register forms, expected to parse per the style-guide parse-gate note.

Lane uncertainties for the reviewer: Shell was not pinned in the work-order text I received; I chose PAS-17(2) params-before-purpose following the same-repo same-commit sibling CU-144 and pilot precedents CU-041/CU-112. The locked exemplar's uses/era shell would be accepted-pending-route under the style-guide parse-gate note; mine is a route-register artifact expected to parse. Posture for the dropped value leg: the surface offers no reject (PAS-15(4)) and no unsatisfiable require, so I rendered the expressible signer leg, recorded the strictly-weaker net relation per PAS-19 (never claiming fail-closed), and left final posture to senior review. I kept the four unread tranche fields in the datum (CU-041 unread-field precedent) to preserve the source parameter shape; a reviewer could prefer dropping them.
