# LIMITATIONS — CU-166-plinth-plutarch-comparison-certifying-vo

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## cabol

- PPosInf validity lower bound: the source accepts (Certifying.hs 40) where the locked VALIDATE TIME-RANGE view rejects (CU-164 banner note) - strictly stronger on this one degenerate arm, which no confirmable transaction can carry; disclosed in the banner (CBL-26/28), not silenced.
- This lane wrote only the .cabol artifact per the work order; the banner carries the full disclosure and LIMITATIONS.md is left for controller reconciliation.
- Certificate tags beyond the source-hardcoded 0..3 are not numbered in the artifact (not load-bearing; WHEN OTHER covers them), so the pool/committee tags are named, not indexed.
- No parser/build run - forbidden by the work order (controller verifies); locked forms are accepted-pending-route per A6, recorded in the banner.

Lane uncertainties for the reviewer: 1) REDEEMER OF SCRIPT-CONTEXT as the VALIDATE TIME-RANGE operand is grammar-conformant (GRAMMAR 149-150, 183, 191) and CU-110 shows a bare integer REDEEMER referenced by name, but no prior artifact validates against the redeemer itself - r1 review should confirm the spelling reads as the expiration. 2) The PPosInf divergence direction assumes the locked lower-bound view rejects non-finite bounds (CU-164 banner note citing FC05 tx-valid-from) - not independently re-verified this session. 3) Certificate tags 4..7 numbering (genTxCert order) is not asserted by the artifact; only the source-hardcoded 0..3 and the tag-1/tag-1 pair are load-bearing.

## pascard

- Lane w3a (2026-12-07, Wave 3A PARTIAL, ADDENDUM 13(3)): the retired-verb form (CertKindIs, refused with [PASC-E2401] since Wave 2) is replaced by a compositional rendering of mkCertifyingValidator (Certifying.hs:83-90). The ScriptInfo must be a certifying purpose (the TCertifyingScript cast); the perror arm (Certifying.hs:90); it takes every other purpose; . The certificate is decoded with a user variant TTxCert over the constructors distinguished by pcertifyingValidator (Certifying.hs:59-77). Registration, index 0, passes outright. Deregistration, index 1, needs the validity range entirely after the expiration, StartsAfter against the Expiration parameter, like pisEntirelyAfter (Certifying.hs:30-40). Delegation and registration with delegation, indexes 2 and 3, need pisDelegateToAbstain (Certifying.hs:42-53); the delegation classes missing from the earlier form are rendered now. Every other certificate constructor fails the decode and rejects, like the default arm of the same pcond. The expiration is expirationData (Certifying.hs:83-85); it is the typed script parameter Expiration: Integer valued from the deployment sidecar r37-batteries/CU-166.params.json (1000). Battery r37-batteries/CU-166.json value-proves 22 rows at default and -O1 with the pinned pluc: all 6 source-accepts that the ledger can build are accepted (rows acc-reg-staking, acc-unreg-after-expiry, acc-deleg-vote-abstain, acc-regdeleg-vote-abstain, acc-index-selects-second-cert, acc-unreg-open-lower-bound-at-expiry) and all 15 source-rejects are rejected (rows rej-unreg-at-expiry, rej-unreg-before-expiry, rej-unreg-no-lower-bound, rej-deleg-vote-noconfidence, rej-deleg-vote-drep-credential, rej-deleg-stake-only, rej-deleg-stake-and-vote-abstain, rej-regdeleg-vote-noconfidence, rej-regdeleg-stake-only, rej-other-cert-reg-drep, rej-other-cert-pool-register, rej-index-selects-first-cert, rej-unreg-open-lower-bound-below-expiry, rej-spend-purpose-twin, rej-mint-purpose-twin), with no fail-open row. The open lower bound at the expiration (row acc-unreg-open-lower-bound-at-expiry) agrees with the source (time >= threshold, Certifying.hs:38).
- Disclosed difference F1 (fail-closed, ledger-unreachable): a positive-infinite lower bound passes the source; PPosInf (Certifying.hs:40); it fails StartsAfter here (row FAILCLOSED-unreg-lower-bound-posinf). No ledger transaction carries such a range.
- Disclosed precondition F2 (not value-proven): the surface does not expose the certificate payload of the ScriptInfo, so the certificate is the Tx.Certificates entry at the ScriptInfo index. The ledger builds the ScriptInfo certificate from exactly that entry, so the two agree on every ledger-built context; a hand-built context whose ScriptInfo certificate differs from the list entry is judged on the list entry (it could be rejected by the source and accepted here), and no battery row exercises that case. A ScriptInfo index outside the certificate list rejects.
- Registration and deregistration certificates with a field count other than the ledger's two fields (Certifying.hs reads only the constructor index) reject on the shallow arity check here; the ledger never builds them.
- (retired form, superseded w3a) the r32 PARTIAL form used the retired verb and dropped the delegation classes; the r32 battery covered the pre-Wave-2 surface and is no longer a live claim.

## adabasic

- Wave 3c-3 re-expression (ADDENDUM 13(3)): the unit is open-world Structured BASIC (`VALIDATOR Certifying CERTIFYING CONTEXT Ctx`) compiled through the shared `Cardano_ir` lowering; the recorded gap (certifying envelope and certificate-index dispatch) is retired. Result: PARTIAL, 50 battery rows (14 accept/accept, 31 reject/reject, 5 disclosed; approved pluc, default and -O1).
- The validator mkCertifyingValidator (Certifying.hs:83-90) runs for a certifying ScriptInfo and rejects every other purpose (:88-90). The certificate is `Ctx.Cert`, the certificate carried by the ScriptInfo (`PCertifyingScript _idx certData`, :88-89), decoded with the user `CHOICE TxCert` over the constructors the source distinguishes (pcertifyingValidator, :59-77): registration, index 0, passes (:66); deregistration, index 1, needs `VALIDITY_STARTS_AFTER(Ctx.Validity, Expiration)` (pisEntirelyAfter, :30-40); delegation and registration with delegation, indexes 2 and 3, need the delegatee at field 1 to be a vote delegation to the abstain DRep (pisDelegateToAbstain, :42-53, :70, :74), rendered by the helper `DelegatesToAbstain` over `CHOICE Delegatee` / `CHOICE DRep`; every other certificate constructor fails the decode and rejects, like the default arm (:77). The ScriptInfo index and the redeemer are never read (:88).
- The expiration (expirationData, Certifying.hs:84-85) is the typed `PARAMETER Expiration AS Integer` delivered through the `--params` sidecar (tested instance 1000). An open finite lower bound at the expiration passes and a closed one does not, as in the source (:38, battery rows cited to :36-38).
- Disclosed difference D1 (fail-closed, ledger-unreachable, 1 row): a positive-infinite lower bound passes the source (Certifying.hs:40); the validity fence rejects it here. No ledger transaction carries such a lower bound.
- Disclosed difference D2 (arity strictness, 4 rows, ledger-unreachable): the source reads only constructor indexes and the cited fields (Certifying.hs:61-63, :66-67, :49-51, :72-74), so a registration with extra fields, a deregistration with no fields, an abstain DRep that carries a field, and a registration with delegation lacking the deposit field would pass it. The typed decode here checks each constructor's field count and rejects them. The ledger builds none of these shapes.
- Not fed by any row: certificate payloads whose delegatee or DRep tags the source reads without bounds (only the rows cited above), and a ScriptInfo certificate that differs from the entry of Tx.Certificates at the ScriptInfo index: both source and artifact read the ScriptInfo certificate (:88-89), so no list-entry precondition arises. Verdicts are source-derived from Certifying.hs; the original was not executed on this wire.

## karda

- No certifying combinator on the locked surface (KRD-15(2)) — no entry registered (KRD-17 no-export); the artifact deploys nothing on-chain.
- ScriptInfo/PCertifyingScript access (:86-90) and the four-way certificate constr-index dispatch (:62-77) are unspellable — recorded (KRD-15(4)/(6)).
- Registration arm's unconditional accept (:66, KRD-15(8), CU-162 precedent) and the reject fall-through (:77) are recorded, not rendered.
- pisDelegateToAbstain's constructor-index inspections and positional field traversal (:42-53, :70/:74) are recorded; only the conjoined equality decision is rendered over relocated tags.
- PPosInf validity lower bound: source accepts (:40), locked view rejects on access — artifact stronger on that class; PNegInf (:39): both reject.
- expiration has no locked destination — named contract parameter only (KRD-19(3) datum relocation unavailable on a non-spending path); no identity literals involved, so no placeholder question arises.
- Syntax route not run (ask prohibits parsers/builds) — locked-form artifact is accepted-pending-route (checklist A6), controller verifies.
- Plinth twin CertifyingPlinth.hs (sha256 aa4f39ee…, hashed this session) is cited for constructor names/helper semantics only; the row-pinned Plutarch source alone is translated.

Lane uncertainties for the reviewer: 1) Novelty disclosed in-artifact for reviewer: the entirelyAfter kernel takes tx and reads the documented tx[`validity;`from] view — no accepted karda kernel has taken tx before (attested tx-lambdas are combinator policies, e.g. CU-020's validateSpend). The CU-089 bounds-by-parameter alternative was declined because it would record a KRD-15-sanctioned view as a gap; it is offered in-artifact as a reviewer fallback leaving the decision and net relation unchanged. 2) pisEntirelyAfter is the repo's own helper, not one of KRD-16's two pinned library helpers; its closure branch (Certifying.hs:38, twin :43-44) is arm-for-arm the vodka derivation, so the strict > spelling was applied — the reviewer may want this recorded as added KRD-16 grounds. 3) Syntax check NOT run (ask prohibits parsers/builds); accepted-pending-route per the style-guide verification note/A6 — the campaign-base route rejects locked forms; controller verifies at the integration gate. 4) Only the .karda file is mine; the .abas/.cabol/.clog/.pascard in the unit dir are sibling lanes' concurrent outputs.

## cardalog

- Certifying purpose has no locked head constructor (0 occurrences across 112 artifacts, this session's census) — gap recorded, never swapped to spending_script (CLG-15).
- ScriptInfo certificate carrier (PCertifyingScript, Certifying.hs:88) unexpressible — locked surface exposes no scriptInfo beyond the spending head.
- Arbitrary-Data constr index/field decode (:61-63, 48-50) has no locked form (CLG-04) — certificate/delegatee/DRep dispatch gapped.
- Redeemer-carried expiration threshold (pasInt, :85) unbindable — payload-bearing redeemer unattested (CLG-09/CLG-15); recorded, not relocated (no datum slot; trust-model refusal per CU-060/CU-162).
- Strict valid_after comparison (CLG-16-exact: From > Threshold over tx_validity_start/2) recorded in header, not rendered — a free threshold would be fail-open on the time axis (CLG-07).
- Whole-policy CLG-17(b) reject-all: entry declared, no clause, no tag-fact ladder (dead-fact rule, CU-162); net acceptance relation strictly stronger — empty acceptance set.
- PPosInf lower-bound arm (source True, :40) vs tx_validity_start/2 failure — fail-closed deviation, subsumed under reject-all.
- punsafeCoerce POSIXTime→Integer decode and phoistAcyclic plumbing are host machinery, not policy — not translated (A7).
- No datum module, no traversal_bound, no LD-D3 directives: no spending datum, no signatory enumeration, no local helper relations (unused bounds are located errors, LD-D2).
- Accepted-pending-route per A6: locked-form artifact; no parser/build/compiler run in this lane (work-order prohibition) — controller verifies.

Lane uncertainties for the reviewer: 1. Reviewer token queued per CLG-19.1; senior review pending, never self-accepted. 2. CU-166 unit directory did not exist; this lane created it with the cardalog artifact only — SOURCE.md/LIMITATIONS.md/VERIFICATION.md assembly is controller-owned (CU-164 layout); sibling language lanes may land later. 3. Lane id written w5-cu-166-cardalog following the same-day same-repo sibling CU-162; CLG-19.2 spells wave-<unit-slug>-cardalog — controller may normalize across the wave. 4. Scalus sibling citations (TxCert/Delegatee/DRep enum indices, Contexts.scala:184-194/136-139/87-90, sha256 4a55e6c7… recomputed this session) are off-surface facts used only to name the raw indices the source dispatches on. 5. Check route NOT run — work order forbids parsers/builds/compilers; accepted-pending-route per A6/HARNESS baseline 2026-09-22; controller verifies.

## karda — R1 K1 residual disposition (2026-10-07, lane K1)

- Terminal state: recorded-gap. The artifact stays refused — `KARD-E2832` at
  the module span ("this artifact applies none") — and the refusal is CORRECT
  under the register: the no-export posture records a gap in LIMITATIONS, it
  does not check green (KRD-17; KRD-22's DON'T). No part of the artifact was
  rewritten to force a route pass.
- Sharpened blocking form: the CERTIFYING purpose (the source's sole endpoint): no certifying combinator exists (the KRD-15(2) amendment keeps certifying recorded), and registering a spending/rewardingValidator would swap the source's purpose (KRD-03).
- Unblocks at: R3 purposes (a certifying combinator).
- Net acceptance relation: no entry is registered — the artifact deploys nothing on-chain; it accepts nothing and rejects nothing.
- Route evidence: `dune exec karda -- check <artifact>` exits 1 with
  `KARD-E2832 line 1, column 1-line 1, column 1` (re-run 2026-10-07 on branch
  family/k1-res01); artifact bytes unchanged by lane K1. The posture is
  regression-pinned by `test/karda/test_k1_no_export_postures.ml`.

## karda — R4-P2 R4P2K residual disposition (2026-10-13, lane R4P2K)

- Terminal state: recorded-gap; no artifact byte was changed. The artifact stays refused — KARD-E2832 at the module span, 'this artifact applies none' (KRD-17 no-export posture). Blocking form (unchanged): the CERTIFYING purpose (the source's sole endpoint): no certifying combinator exists (the KRD-15(2) amendment keeps certifying recorded), and registering a spending/rewardingValidator would swap the source's purpose (KRD-03). Unblocks at R3 purposes (a certifying combinator). R4-P2 parameterization finding: expiration is integer-valued (POSIXTime) and the bullet's own record says 'no identity literals involved' — this is one of exactly two parameters in the karda recorded-gap set the landed KRD-29 channel could carry — but the artifact is a lambda library with no entry: KRD-03/KRD-05 give no certifying endpoint to state, a `params:` block on a no-export module would still refuse (KARD-E2832), and no `tx`-independent consuming body exists for a library lambda. When the certifying combinator lands, entirelyAfter re-expresses with a `params:` block naming `expiration` plus the deployment sidecar.
- Route evidence: `dune exec karda -- check <artifact>` exit 1 (KARD-E2832 at the module span (this artifact applies none); re-run 2026-10-13 on branch family/r4p2k-res01). The KRD-29 parameter channel (R4-P1) does not flip this row: see the finding above; the note refresh is the terminal work (goal §0.7; COMMON-LAWS terminal states).

## r29 (lane 94, ADDENDUM 16)
- Class: PARTIAL, rows=6 accepts=1/2 rejects=4/4 dflt_o1_agree=True.
- Battery: test/cardalog/corpus_batteries/CU-166-plinth-plutarch-comparison-certifying-vo_battery.py.
- Disclosure: Registration leg rendered on now-locked certifying head (pilot gaps 1-3 FALSE); deregistration/delegation stay fail-closed (threshold int-coercion, nested cert fields).
