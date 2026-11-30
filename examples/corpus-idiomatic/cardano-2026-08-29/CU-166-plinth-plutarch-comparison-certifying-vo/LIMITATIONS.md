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
- Lane l88 r32 (PARTIAL, ADDENDUM 16, review r31 B1): the CertifyingScript cast plus CertKindIs(ctx.TxInfo, 0) or (CertKindIs 1 and StartsAfter(expiration)) renders the kept legs exactly; the expiration rides a typed Integer script parameter. Battery r32-batteries/CU-166.json: 9 rows (7 accept/reject + 1 FC deleg-abstain + 1 purpose twin pair counted). Dropped fail-closed: delegation classes 2/3 (abstain delegatee). Disclosed: other cert kinds dropped.
- Lane l88 r27 (batch E3, verified centrally):
- (retired verdict, superseded r32) RECORDED GAP: Vacuous (fail-closed placeholder-signer posture rejects every transaction, including every source-accepted certificate); located refusal, no artifact ships
- Honest guard CertifyingScriptAuthorizesCertificate (PCertifyingScript match + certificate dispatch, Certifying.hs:83-90); the certifying ScriptInfo view is unexposed (PAS-05).
- Battery refs: r27 battery CU-166.prefail.json (gap proof vs the current compiling form, runner reports CLAIM-NOT-VERIFIED: vacuity (two source-accepted certificates, both rejected)) and CU-166.json (refusal battery, rows [], claim RECORDED-GAP, runner reports CLAIM-VERIFIED).

- (retired form, superseded r32) purpose certifying was claimed to have no surface clause (gap 13, PAS-15(13)) - clauseless shell carried the purpose in the header only, never swapped to spending. The claim was false: `ctx.ScriptInfo as PlutusV3.CertifyingScript` ships (probe/CU-166 compiles and value-checks).
- (retired form, superseded r32) certifying script-info view was claimed unexposed (only SpendingScript downcast evidenced, PAS-05) - the certificate, its constr index and Delegatee/DRep field inspection were recorded, not rendered. The claim was false: CertKindIs/CertCredIs ship (examples/pascard/purpose_certifying.pascard).
- (retired form, superseded r32) redeemer integer expiration was claimed to have no carrier (no constructor-payload binding, no integer redeemer predicate) - sunset leg untranslated; datum relocation and placeholder threshold declined (PAS-21(3)/A7, certifying consumes no datum). The claim was false: expirationData is an applied script parameter under V3, carried as a typed `expiration: Integer` param (probe/CU-166).
- pisEntirelyAfter maps to strict StartsAfter (PAS-16) - recorded for any future rendering; not rendered because a uniform guard would misgate the source's accept-outright registration class
- +inf validity lower bound passes vacuously in source (Certifying.hs:40) where the surface guard rejects non-finite bounds - recorded fail-closed subclass on the degenerate empty-interval arm (no battery row instantiates +inf lower; the agreed -inf rejection is evidenced by row rej-unreg-neginf).
- no redeemer enum declared: source dispatches no redeemer constructor (bare integer, :85), so PAS-18 raises no wire position to protect
- trust-model inversion explicitly rejected: re-casting the certificate dispatch as a redeemer enum would let the submitter choose the accept-outright class
- posture PAS-19(b) fail-closed via PAS-21(3) 56-zero placeholder signatory on the delegation class — the vote-delegation arms are dropped fail-closed (row FAILCLOSED-deleg-abstain: source accepts, artifact rejects; rej-deleg-stake, rej-regdrep reject as source); registration exact (rows acc-regstaking, acc-unreg-after-expiry accept; rej-unreg-at-expiry, rej-unreg-neginf reject, all agreeing with the source); net acceptance relation strictly stronger than the source on the dropped class (disclosed liveness loss).
- pcheck, pasConstr decomposition, phoistAcyclic and punsafeCoerce are host machinery, not policy - not translated (A7)
- parse gate not run (ask forbids parsers/builds/compilers) - controller verifies; route-register forms expected to parse per the style guide's parse-gate note

Lane uncertainties for the reviewer: Shell: PAS-17(1) clauseless per same-repo same-wave CU-162 (certifying purpose clause is gap 13); a reviewer could prefer shell 2, but a purpose spending clause would misstate the source (PAS-03 never-swap). Posture rung (b) follows the CU-143 W5 governance convention via CU-162; CU-164's render-expressible-legs pattern is unavailable (no leg spellable). Net relation (strictly stronger, empty acceptance) matches the unit's adabasic sibling. Plinth twin (sha256 aa4f39ee8e070ad857a40148bb35b882835b38fc41cbd2c9838cfaa4f6c89b25) and driver test/Certifying/Test/Certifying.hs (:156 apply order, positive/negative cases) were read for corroboration only - outside the row-pinned hash. Parse gate NOT run (ask forbids parsers/builds); controller verifies. Reviewer token left queued.
- Lane l88 FAM-1 port (2026-11-13): artifact rewritten from the retired route-register shape to the ep_* locked surface. Preserved checks: SignedBy(signatory zero-key const). Verdict battery pairs-2d.json CU-166-plinth-plutarch-comparison-certifying-vo agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 11 contexts.

## adabasic

- RECORDED GAP (lane 99 r27): this unit ships no adabasic artifact. `adabasic check` and `adabasic compile` (default and -O 1) refuse `CU-166-plinth-plutarch-comparison-certifying-vo.abas` with [ABAS-E2279] at line 117 (the `DIM CertInputs AS Integer = Ctx.Inputs` projection); the refusal line is kept (ledger pins it).
- Diagnostic vs capability: [ABAS-E2279] is a shape refusal ("initialized DIM has no checked lowering for this shape"); the gap is the certifying envelope plus index dispatch per the line-1 header guard, which the DIM line itself names.
- CERTIFYING purpose not rendered: CERTIFYING CONTEXT validators spell and evaluate on this surface (probe ABA-20-certifying.abas); owed policy recorded as unshipped REJECT records on a SPENDING shell (record only; nothing ships)
- Certificate selector unobservable (script-info projection unexposed, ABA-08): the 0-3 index dispatch is recorded, not rendered
- Expiration script argument recorded, not relocated: PARAMETER declarations exist in the legacy shell (probe ABA-13-foreach-ok.abas declares PARAMETERs) but cannot be consumed in a SPENDING CONTEXT body (probe ABA-20-param-select.abas); Integer CONSTs spell as values (probe ABA-16-const-int.abas) but no const literal is invented for the pin (FAM-2); ABA-24 datum relocation not taken
- Deregistration leg content expressible in isolation (Ctx.ValidityStart > expiration) but not rendered: uniform application would reject source-accepted registrations and accept source-rejected non-abstain delegations (policy change, ABA-22)
- Source's +infinite lower bound passes (:40) where the locked projection rejects infinite bounds (LD-A3) — recorded deviation, never exercised by the repo's own driver
- Delegation legs' raw Constr field inspection unspellable (ABA-07; in-file CONSTR type declarations pre-lock, ABA-20)
- Route evidence (lane 99 r27, prebuilt checker): check and compile (default, -O 1) all refuse with [ABAS-E2279] at line 117; no artifact is produced. The earlier "parse route NOT RUN" expectation is superseded.
- Record provenance: this adabasic section is controller-assembled (the lane wrote the one artifact file only); the limitations record lives in the header comments per W5 sibling convention.

Lane uncertainties for the reviewer: 1) Parse route not run — the ask forbids parsers/compilers ('the controller verifies'); the artifact uses only fixture/authority forms (CONTRACT/TARGET/VALIDATOR/SPENDING CONTEXT/REJECT/END, apostrophe comments) so it should route like sibling W5 reject-all cells, but that is unverified here. 2) No VERIFICATION.md/LIMITATIONS.md written: lane law forbids writing outside the one artifact file, so the limitations record lives in the header comments (same as W5 siblings CU-060/CU-162, whose dirs carry only the 5 language files); the controller may generate the ancillary docs at acceptance. 3) The Delegatee/DRep constr-index reading (DelegVote=1, DRepAlwaysAbstain=1) is grounded in the repo's own driver outcomes (Test/Certifying.hs:75-81, 99-143), not a ledger-tag specification.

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
