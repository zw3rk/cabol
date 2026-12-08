# LIMITATIONS — CU-133-plutus-cardano-samples

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## cabol

- Off-chain wallet endpoints ('bounty' funding MathBounty.hs:126-133, 'solution' claim :151-172, schema :121-123) and emulator trace (:188-204) not translated — wallet-side code with no on-chain surface (CU-107/CU-124 posture); on-chain policy unaffected.
- Source deadline leg is commented out (mDeadline :51, 'Deadline not reached' :63-66): not translated and no validity-range check added (A2 — no strengthening).
- No-signature/no-output-destination design preserved: any correct guess consumes the bounty; no signer or output check added (A2).
- Square computed in PIC S9(18) COMP-5 (CBL-22 carrier) vs source arbitrary-precision Integer; magnitudes with |x*x| >= 10^18 exceed the carrier's declared width — behavior carrier-defined on this surface, unverified (no execution allowed).
- Datum shape rejection delegated to the boundary: wrong tag/arity/type shapes reject at the TAG 0 OPTIONAL decode (Phase 8 profile) rather than via in-body EVALUATE MATCHING; direction matches the source's pattern-match failure (reject).
- No semantic-equivalence claim made or proven: translation is textual/structural fidelity only; controller owns verification.

Lane uncertainties for the reviewer: License recorded exactly as the work order gives it (Apache-2.0); W7 includes user-ruling promotions whose corpus license records were empty or copyleft, so if CC-0133 is among them this value reflects the ruling, not an independent registry check (I read only the pinned source file, hash-verified twice). Parse conformance NOT verified: the ask prohibits running builds/parsers, so the controller must verify; this artifact uses only LOCK/CU-124/CU-107-sanctioned forms, which the style guide (A6) says the pre-lock route may reject pending-route. The square runs in the surface-mandated PIC S9(18) COMP-5 carrier vs the source's arbitrary-precision Integer; carrier behavior at |x*x| >= 10^18 is unverified here. The unit directory also holds four sibling-language artifacts written by parallel lanes; I touched only the .cabol.

## pascard
- Lane w3d2 (FAITHFUL, Wave 3d-2): the RECORDED-GAP refusal form is retired; `require(X * X = D.Target)` renders validateSolution (MathBounty.hs:60-62) directly (the surface now has `*` and Integer `=`). The datum decodes strictly as the one-field record MathBountyDatum Constr 0 [target] (MathBounty.hs:49-54; rows rej-datum-wrong-tag, rej-datum-two-fields, rej-datum-bare-integer, rej-no-datum) and the redeemer decodes strictly as a bare Integer (rows rej-redeemer-constr-wrapped, rej-redeemer-bytes); a right root accepts (rows acc-square-of-3-is-9, acc-negative-root, acc-zero, acc-one, acc-large-square, acc-bounty-example-target-4-solution-2) and a wrong guess or off-by-one target rejects (rows rej-wrong-guess, rej-guess-is-target, rej-guess-off-by-one-low, rej-target-off-by-one-high, rej-target-off-by-one-low, rej-negative-target, rej-zero-guess-nonzero-target, rej-large-wrong-square); a non-spending purpose fails the SpendingScript cast (row rej-minting-purpose-twin). Battery r37-batteries/CU-133.json value-proves 21/21 rows at default and -O1 with the pinned pluc (6 accepts, 15 rejects, zero disclosed divergences). Net relation vs the source: exact on the battery. The commented-out mDeadline leg (MathBounty.hs:51, :63-66) is dead source text and is not rendered; trace labels (traceIfFalse Wrong guess, :62) have no acceptance effect and are not rendered; the off-chain endpoints (:126-204) are host effects.
- (retired form, superseded w3d2) Lane l88 r27 (batch E1, verified centrally):
- (retired form, superseded w3d2) RECORDED GAP: Fail-open (any solution accepted, no arithmetic on the surface); located refusal, no artifact ships
- (retired form, superseded w3d2) Honest guard SolutionSquaresToTarget: solution* solution == target via validateSolution (MathBounty.hs:60-62); no multiplication/arithmetic on this surface (PAS-15(11)). [CAP:ARITH]
- (retired form, superseded w3d2) Battery refs: CU-133.prefail.json (fail-open proof vs the current compiling form, runner reports CLAIM-NOT-VERIFIED) and CU-133.json (refusal battery, rows [], claim RECORDED-GAP, runner reports CLAIM-VERIFIED).
- (retired form, superseded w3d2) Net acceptance relation vs source: the unit accepts nothing (no artifact ships); the recorded cost is liveness only. Review sets the posture (PAS-19).
- (retired form, superseded w3d2) `pascard parse` stays exit 0 (route-sweep compatibility); `pascard check` and `pascard compile` (default, -O1) refuse with the located [PASC-EP-E008] unknown-predicate diagnostic and no artifact is written.

- (retired form, superseded w3d2) Core policy x*x == y via validateSolution (MathBounty.hs:60-62) inexpressible: no arithmetic operator (PAS-15(11), only >= evidenced) - the retired form accepted any spend of the bounty output.
- (retired form, superseded w3d2) Integer equality spells with = (CU-022/CU-058); the MathBounty leg stays dropped on its multiplication operator (PAS-15(11)), so x*x == y is not instantiated [CAP:ARITH].
- (retired form, superseded w3d2) Bare-Integer redeemer has no surface form: no action enum declared (would fabricate a redeemer ABI) and no case dispatch written (CU-141/FC02 precedent, PAS-18).
- (retired form, superseded w3d2) Net acceptance relation: strictly weaker than source (relation documented in PAS-19(c); CU-084/CU-081/CU-159 precedent).
- Source's commented-out deadline leg (mDeadline/deadlineReached, :51, :63-66, :105, :197-198) left untranslated as dead source text; no validity guard added.
- Off-chain bounty/solution endpoints (:126-172) and emulator trace with target 4 / 10_000_000 lovelace / solution 2 (:188-204) not translated - wallet/host effects (A7, PAS-15(14)).
- (retired form, superseded w3d2) Datum field mTarget renamed target (de-Hungarianed lowercase per PAS-14); same one-field Integer ABI.
- Signer, validity-interval, value, output and mint constraints: the source activates none of them and none is added; the whole body is the squaring leg.

(retired form, superseded w3d2) Lane uncertainties for the reviewer: License recorded exactly as the work order gives it (Apache-2.0) per the W7 user-ruling promotion caveat; I corroborated the pinned snapshot's plutus-cardano-samples.cabal 'License: Apache-2.0' field but the snapshot contains no LICENSE text file to read, and I did not audit upstream licensing beyond that. Program name PlutusCardanoSamplesMathBounty is my derivation (PAS-14 unit slug + subject, CU-081 pattern); the work order pinned none. Shell 2 with the explicit purpose clause follows the CU-159 structural twin; a reviewer could prefer CU-141's shell 1 (purpose in header only) - policy content identical. The parse gate was NOT run by this lane (ask forbids parsers/builds; controller verifies); per the style guide this shell-2 route-register form is expected to parse, but that is unverified here.
- (retired form, superseded w3d2) Lane l88 FAM-1 port (2026-11-13): artifact rewritten from the retired route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts). Preserved checks: no checks (purpose-gated accept-all). Verdict battery pairs-2.json CU-133-plutus-cardano-samples agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 9 contexts.

## adabasic

- FAITHFUL (Wave 3d-2 open-world re-expression, ADDENDUM 13(3)): the unit is open-world Structured BASIC (`VALIDATOR Bounty SPENDING CONTEXT Ctx`) compiled through the shared `Cardano_ir` lowering; the retired v0.1.0 closed-world spelling (refused with [ABAS-E2109]) is replaced. The Wave 3d-2 battery has 10 original-shaped rows: 4 accept/accept, 6 reject/reject, 0 disclosed, at default and -O1 (approved pluc).
- The datum is `MathBountyDatum {mTarget :: Integer}` (MathBounty.hs:49-52, unstableMakeIsData :54), rendered as `TYPE MathBountyDatum CONSTR 0` with field `Goal AS Integer` (`Target` is a reserved word for the contract target line). The redeemer is the bare proposed solution, `RedeemerType MathBounty Integer` (MathBounty.hs:76-77), read as `DIM X AS Integer = Ctx.Redeemer`. The policy is the single leg `REQUIRE X * X = D.Goal` (validateSolution, MathBounty.hs:60-62); the deadline conjunct (mDeadline, deadlineReached, :51, :63-68) is commented out in the source itself and is dead text. A datum of another tag or arity, or a non-integer redeemer, fails the typed decode on both sides; non-spending purposes reject.
- Off-chain bounty/solution endpoints (MathBounty.hs:126-172) and the emulator test trace with target 4 / 10_000_000 lovelace / solution 2 constants (:188-204) are wallet/host effects, not on-chain policy, and are not translated.

## karda

- Source's single policy leg x*x == y consumes the redeemer; the locked policy receives [tx;datum] only (PHASE8 authority line 922; KRD-15(4)/(6)) — leg inexpressible, rendered fail-closed 0b (KRD-17(b)); net acceptance relation strictly stronger (rejects every transaction).
- The source's deadline leg (mDeadline datum field :51, deadlineReached conjunction :63-66) is commented out in the source itself; treated as non-policy and not resurrected.
- Datum module MathBountyDatumV1 is a stand-in; mTarget uses the POSIXTime spelling for a non-time arbitrary-precision integer (attested integer field type, authority line 958; CU-063/CU-013/CU-056 module convention) — recorded stretch.
- The combinator's required-Just datum fix (KRD-15(3)) adds a datum-presence demand the source's untyped wrapper states differently — acceptance-moot since the policy rejects every input.
- Off-chain machinery — bounty/solution endpoints (:126-133, :151-172), params/schema (:102-123), address projections (:91-99), endpoints loop (:177-181), emulator trace (:188-204, target 4 / 10_000_000 lovelace / solution 2) — has no locked-surface representation; only the on-chain validator subset is translated.
- No identity or time literal is fabricated (KRD-12); the validator has no build-time parameters, so no KRD-19(3) relocation applies.
- Checks not run (out of lane scope, controller verifies): dune karda syntax route, semantic-equivalence evaluation, reviewer acceptance.

Lane uncertainties for the reviewer: License: the pinned checkout contains no LICENSE file (verified by ls); Apache-2.0 is recorded verbatim from the ask's corpus-row record per the W7 license caveat — a user-ruling promotion row, disclosed here as required. Reviewer field left 'queued'; the senior review is pending and never self-accepted. Syntax route not exercised: the ask forbids running parsers/compilers, and the style guide's verification note records that the campaign-base karda route rejects the locked surface anyway — verification is accepted-pending-route (A6) with controller-owned re-verification at the wave gate. MathBountyDatumV1 is a datum-module stand-in resolved from the installed module set (fixture/campaign convention); its on-disk definition is controller-owned, not lane-authored.

## cardalog

- Whole-policy gap: the redeemer payload read (proposal Integer x, MathBounty.hs:62) has no locked construct — no relation reads an integer redeemer; tx_redeemer_constr/1 narrows tags only (CLG-15; CU-110:53-57).
- Whole-policy gap: arithmetic construction x*x (MathBounty.hs:62) is unattested beyond ground comparisons (CLG-07/CLG-15; CU-110:70-75) — either gap alone is disqualifying.
- Posture: reject-all (CLG-17(b)) — entry exported, intentionally no clause; net acceptance strictly stronger than the source (source conditionally accepts a spend whose proposal squares to the datum target; artifact rejects every context); the datum-expressible spending-shell clause was refused (CU-103:88-92/CU-113:85-87/CU-110:77-83) as fail-open on the source's Wrong-guess rejection class.
- No tag-fact ladder and no LD-D3 declarations (unlike CU-110): the source defines no redeemer constants; its only integers are off-chain trace test values (MathBounty.hs:196-202), not fabricated as facts (CLG-10/A7; CU-201:38 no-dead-fact rule).
- No datum-module import and no traversal_bound: no clause references the datum shape (CU-110:112-114 precedent) and no signer enumeration exists (unused bounds are located errors, LD-D2/CLG-13); datum contract MathBountyDatum(mTarget::Integer) recorded in header only.
- Off-chain endpoints bounty/solution (MathBounty.hs:126-172) and emulator trace (:188-204) are tx-builder/wallet code with no on-chain counterpart — untranslated by design; the on-chain validator is the row subject (no CLG-18 selection needed).
- Commented-out deadline leg (MathBounty.hs:51,63-66) is inactive in the source and absent here — no time policy translated.
- Accepted-pending-route (A6): locked forms not runnable on today's check route (CLOG-LC2-E-PARSE baseline; style guide Read-first 1); the route was not run by this lane (forbidden by the ask) and remains controller-owned.

Lane uncertainties for the reviewer: License Apache-2.0 recorded exactly as pinned by the work order per the W7 caveat; CU-133 is a W7 makeup row admitted under the 2026-09-30 user license rulings — I did not independently inspect the upstream repo's LICENSE file. Reviewer field stays 'queued'; a senior review is pending (never self-accepted). The cardalog check route was NOT run — the ask forbids builds/parsers and the controller owns route verification; artifact is accepted-pending-route per A6 (the locked fixture itself fails today's route; HARNESS.md baseline 2026-09-22). Sibling .abas/.karda/.pascard files in the unit directory belong to parallel lanes; untouched.

## Controller unit-level reconciliation (H-4 consistency pass, 2026-10-05)

A single fresh-eyes cross-language pass (the T-31 pattern; read-only)
scored this unit's five cells together post-Q-R and recorded the
controller reconciliation the W7 reviews deferred:

- Subject consistent (validateSolution math-bounty, spending x5, deadline
leg dead text in all five). Rung split: cabol exact (width corner
disclosed), adabasic/karda/cardalog fail-closed (each with its own
sanctioned form), versus pascard bare-accept documented fail-open —
and cardalog's own disclosure proves the datum-shell WAS expressible
(it refused precisely the shell pascard ships). PasCard's no-reject-
channel capability argument (PAS-15(4)) is weaker here than in CU-214;
scored consistent-with-capability for pascard, discretionary at unit
level. Both cells' net relations are accurate and disclosed.
- Ledger reality (sweep-qr-final-reverification.jsonl): 5/5 match the ledger (all IMPROVE, exit 0).
- Disposition: SPLIT ENDORSED for the record (every cell accurate and disclosed);
harmonization declined for this campaign — the fail-closed majority is
noted for any re-expression pass, and re-ordering the pascard cell
would change a reviewed accept set post-acceptance.

## r29 (lane 94, ADDENDUM 16)
- Class: PARTIAL, rows=6 accepts=0/3 rejects=3/3 dflt_o1_agree=True.
- Battery: test/cardalog/corpus_batteries/CU-133-plutus-cardano-samples_battery.py.
- Disclosure: Clauseless reject-all artifact; 3 source-accepted squares (7/-7/5) disclosed, 3 source rejects matched.

- Lane 90 r31 (ADDENDUM 13(3) corpus ledger): RECORDED GAP. The source's single leg consumes the redeemer (x*x==y); the checked TxInfo views carry no proposed solution and no guard over tx and datum alone approximates the equation, so the artifact admitted nothing and is replaced by a refusal. Battery CU-133-plutus-cardano-samples.prefail proves the gap against the pre-gap form (CLAIM-NOT-VERIFIED, default and -O1, pinned pluc); battery CU-133-plutus-cardano-samples.json re-verifies the refusal (CLAIM-VERIFIED, KARD-E2905 SolutionSquaresToTarget).
