# LIMITATIONS — CU-208-helios-time-lock

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## adabasic

- Wave 3c-2 re-expression (ADDENDUM 13(3)): the unit is open-world Structured BASIC (`VALIDATOR TimeLock SPENDING CONTEXT Ctx`) compiled through the shared `Cardano_ir` lowering; the v0.1.0 recorded gap (Helios datum shape) is retired. Result: FAITHFUL, 20 battery rows (9 accept/accept, 11 reject/reject, 0 disclosed; approved pluc, default and -O1).
- After the lock the beneficiary must sign (validator.hl:19-20), otherwise the owner must sign (validator.hl:22-24), kept through the closed-bound `VALIDITY_STARTS_AFTER` fence; the datum carries the lock and both parties (validator.hl:3-7) and any redeemer keeps the verdict (the Helios main takes no redeemer, validator.hl:17).
- Closed validity bounds only: `time_range.is_after` is Helios stdlib outside the pinned bytes, so no row uses an open-ended interval; every row is cited to validator.hl lines and carries the original's verdict.

## cabol

- Wave 3e-1 (FAITHFUL, ADDENDUM 16): the former strictly-stronger reject on unbounded lower bounds is retired. The validity range is now read as raw Data: a finite lower bound goes through `CALL "tx-valid-from"` and the strict `IS GREATER THAN` lock test (is_after: lockUntil < b closed, lockUntil <= b open); a NegInf (or other non-finite) lower end makes is_after false, so the owner branch runs and an owner-signed spend over an unbounded range accepts, exactly like the source. The old `infinite-range` gap row (which also mislabelled the beneficiary-signed case) is replaced by owner-accept / beneficiary-reject rows for NegInf and for the always-range.
- Source policy (validator.hl:17-29): after the lock the beneficiary must sign, otherwise the owner must sign; the redeemer is not read (main takes none); the datum is a required Constr 0 with exactly three fields (lockUntil, owner, beneficiary), so a two-field datum, a tag-1 datum, an integer datum and a datum-less spend all reject.
- traceIfFalse print() diagnostics have no acceptance effect and no attested cabol construct; both Helios trace labels are kept as comments.
- Helios is_after semantics come from the w1-r1 review of the Helios 0.10.6 IR (identical at 0.10.15); the Helios stdlib is not part of the pinned validator.hl bytes. PosInf lower bounds (ledger-unreachable) follow the NegInf reading and are not in the battery.
- Net acceptance relation: FAITHFUL. The 27-row original-wire battery (approved pluc, default and -O1) matches the original verdict on every row; zero disclosed gap rows.

## cardalog

- traceIfFalse (validator.hl:9-16) elided: prints a message and returns its test unchanged — pure instrumentation; the locked surface has no trace construct; acceptance relation unchanged.
- Infinite/malformed validity lower bound: the source routes to an arm (NegInf -> owner arm, Helios ir-defs.js:3109-3111; PosInf -> beneficiary arm) while cardalog tx_validity_start/2 fails the checked view (Phase 8 FC01 profile), so both clauses reject. Net acceptance relation: neither weaker nor stronger than the source on all finite validity lower bounds (both arms exact at the boundary tick, closed and open); strictly stronger (rejects) only on infinite-lower-bound transactions.
- Trailing consts TIME_LOCK/OWNER/BENEFICIARY/DATUM (validator.hl:31-41) are deployment template placeholders substituted by validator.js changeParam (validator.js:29-32), not on-chain policy — untranslated and no hex literals fabricated for them (CLG-10, CLG-19.3).
- Datum schema module time_lock_datum_v1 is named per the <contract>_datum_v1 convention but is not a resolvable product at the base commit; the whole artifact is accepted-pending-route (A6, CLG-15; HARNESS.md baseline: today's checker rejects locked forms). No compile/check was run, per lane law.
- Source's else-arm negation is expressed positively as the exact integer complement (LockUntil >= From) rather than \+ — no negation construct used (CLG-15); behavior identical on integers.

Lane uncertainties for the reviewer: License: the ask fixes 'unknown'; the repo has no LICENSE file (.corpus-provenance.json:9 license_files: []) but package.json:11 declares "ISC" — controller may wish to reconcile the registry. Lane id: the ask's exact value w1-cc-0208-cardalog is used in the header; CLG-19.2's unit-based convention would spell wave-cu-208-helios-time-lock-cardalog — work order wins. is_after grounding used the HeliosLang/compiler v0.10.6 tag fetched this session, matching the repo's own package-lock.json:23 pin; the corpus checkout contains no Helios compiler source. No parser/checker/build was run (lane law; controller verifies) — all artifact checks were static, plus the sha256 verification.

## karda

- Wave 3d-3 (open-world re-expression): the unit is `PlutusV3.spending[`data; `data; timelock]`. The Helios 0.10.6 multi-field struct Datum{lockUntil, owner, beneficiary} (validator.hl:3-7) is a Data LIST [lockUntil, owner, beneficiary]; the artifact reads it with `PlutusV3.unList`, re-wraps the list as a `Constr 0` field list (`PlutusV3.constr[0; fields]`) and decodes it with the record codec (`int` lock, `bytes` owner, `bytes` beneficiary), so the list must have exactly three fields of those kinds.
- Decision: `hasTimeLockPassed` is `tx.time_range.is_after(datum.lockUntil)` (validator.hl:20), the strict lower-bound fence `tx.valid.from > lock`; after the lock the beneficiary must sign (validator.hl:23-24), before it the owner must sign (validator.hl:26-27), as membership in the complete signatory list (`is_signed_by`). An unbounded lower bound has not passed, so the owner branch applies. The redeemer is any Data and is never read (validator.hl:18); a datum-less spend and non-spending purposes reject.
- Not covered by the 16-row battery (stated so FAITHFUL is not over-read): the source's field getters are lazy (headList/tailList chain), so a 2-element datum list takes the owner branch and a list of four or more fields passes, while the artifact's exact three-field record decode rejects both (fail-closed, no wrong-accept); a non-integer lock rejects on both sides but a wrong-kind field on the branch NOT taken is also rejected here (eager record decode). A +infinity lower bound (not ledger-valid) is not after the lock here (owner branch), whereas the source routes it to the beneficiary arm; open lower bounds use the effective view (open t reads t+1), the documented open-lower-bound class.
- Parameter position: the template constants TIME_LOCK, OWNER and BENEFICIARY (validator.hl:31-41) are deployment placeholders substituted off-chain, not on-chain policy; the schedule is read from the datum. The traceIfFalse diagnostics (validator.hl:9-16) have no acceptance effect and no trace facility exists.
- Net acceptance relation: 16-row original-shaped battery, 6 original accepts, 10 original rejects, 16 MATCH + 0 disclosed DIFFs, 0 wrong-accepts. Claim: FAITHFUL.
- `karda compile` exit 0 at default and -O1; `karda check` exit 0.

## pascard

- Lane w3c (2026-12-08, FAITHFUL): the Wave 3c-2 compositional surface renders the Helios time lock over the original wire ABI: the struct Datum is a bare three-item list [lockUntil, owner, beneficiary] decoded as `list of Data` and read by position, main takes no redeemer (row acc-redeemer-ignored), and the Spending ScriptInfo is taken through the `as TSpendingScript` cast so any other purpose fails closed (row rej-minting-purpose). hasTimeLockPassed (validator.hl:20, tx.time_range.is_after datum.lockUntil) is the strict StartsAfter fence on the lower bound, so a lower bound equal to lockUntil and an unbounded lower bound take the owner branch (rows acc-owner-at-lock-boundary, acc-owner-unbounded-lower, rej-beneficiary-at-boundary and rej-beneficiary-unbounded-lower). After the lock the beneficiary must sign (validator.hl:22-25; rows acc-beneficiary-after-lock and acc-beneficiary-extra-signer accept; rows rej-owner-after-lock and rej-unsigned-after-lock reject). Before the lock the owner must sign (validator.hl:25-28; row acc-owner-before-lock accepts; rows rej-beneficiary-before-lock and rej-unsigned-before-lock reject). Short datums, byte-string lockUntil and datum-less spends fail closed (rows rej-short-datum, rej-lock-not-integer and rej-no-datum). Live battery r37-batteries/CU-208.json: 16 rows, CLAIM-VERIFIED FAITHFUL at default and -O1 with zero fail-open rows.
- Datum encoding: the Helios struct Datum is a three-field bare list, not a Constr (the original wire shape), so every accepting row carries the list and the artifact reads its fields by position instead of declaring a Constr record (rows acc-owner-before-lock and acc-beneficiary-after-lock).
- Disclosure (ledger-unreachable class, no battery row): the strict fence reads the lower bound with the surface tick convention, so a synthetic open lower bound at lockUntil differs by one tick from the source raw read (the open-lower-bound ruling). The traceIfFalse messages are dropped (PAS-15(4)); the trailing TIME_LOCK, OWNER and BENEFICIARY constants and the DATUM placeholder are off-chain application scaffolding and are not translated.
- (retired form, superseded w3c) Lane l88 r28 RECORDED-GAP: the locked-surface corpus form could not spell the bare-list datum nor the owner-before-lock guard and refused with a located diagnostic; retired by the FAITHFUL rewrite above.

## R4-P3 CC-0238 posture (2026-10-13, lane R4P3)

Class derivation (strict callback-subject mesh, DESIGN-REVIEW.md SS1 method):
this unit's higher-order-callback (CC-0238 sub-shape (b)) bullets are:

  - adabasic #2: traceIfFalse helper inlined into REQUIREs — FUNCTION has no locked spelling (ABA-20).
  - pascard #5: traceIfFalse helper dropped — no function declarations (PAS-15(7)).

The class closes as a RECORDED RE-DERIVATION POSTURE; the terminal state is
the goal's own law: "Higher-order callbacks close by recorded posture (CC-0238) — do not invent interpreter surfaces" (RESIDUAL-CLOSURE-2026-10-05.goal:131-132).

Why no locked surface can carry the shape: every blocked form above is a
FUNCTION-TYPED value — a caller-supplied callback or a source-defined
subroutine. No language in the family has a function-typed datum field, a
function literal, or a function-declaration form on the locked surface
(cabol CBL-25 — "no user-defined FUNCTION/PROCEDURE definition"; pascard
PAS-15(7); adabasic ABA-20 FUNCTION row; karda KRD-15 sanctions q lambdas
only as local binders, never function-valued parameters; cardalog CLG-15
excludes call/1 and closure forms), and the landed R4-P1 deployment-sidecar
parameter channel cannot host one — "Parameter values are DATA ONLY: the
channel must not carry functions (CC-0238 posture)" (SUB-PARAM-1,
STYLE-GUIDE.md). No interpreter surface exists or will be invented to
evaluate a stored function (goal law above).

Closest sanctioned spelling (what re-derivation does today, per language
carrying (b) bullets in this unit):

  - adabasic — flat legs of one SPENDING validator with the delegated policy carried as owed-policy comments (ABA-20 FUNCTION row; no iteration, ABA-13; posture rungs ABA-22).
  - pascard — flat legs in the PAS-17 shell (guard comparisons; no function declarations, PAS-15(7)); the callback's per-case policy restates flat or drops disclosed (PAS-19 posture rungs).

Single-bullet unit: a source-defined helper function re-derived by inlining (the adabasic cell's applied instance of this posture).

Unblocking condition: a FUTURE campaign's explicit surface design — a
sanctioned function-typed parameter/combinator form worked across all five
languages. Unreachable in this campaign by law: SUB-PARAM-1 fixes the
parameter channel DATA ONLY, and the goal forbids inventing the interpreter
surface. Until then the terminal state is the recorded re-derivation
posture: concrete first-order instances, per-language spellings above.

## r31 (lane 94 r31, B6)
- Class: FAITHFUL (was RECORDED-GAP E3102), rows=10 accepts=5/5 rejects=5/5 dflt_o1_agree=True.
- Battery: test/cardalog/corpus_batteries/CU-208-helios-time-lock_battery.py (10 rows read directly off validator.hl).
- Change: sibling time_lock_datum_v1 installed next to the unit (E3102 retired); the pre-existing two-clause unit compiles unchanged, plus a -inf-lower owner clause (lower_is_neginf head match) rendering the NegInf -> false arm.
- Note: +inf lower bound would take the source's beneficiary leg but no reachable transaction carries one (never satisfiable); unrendered, recorded in the unit header.

## r32 (lane 94, review r31 B1)
- Class: RECORDED-GAP (r31 FAITHFUL withdrawn), rows=0, refusal CLOG-E3102 at
  CU-208-helios-time-lock.clog:80:1-80:39 (route compile; check passes, compile
  refuses default and -O1).
- Cause: the original Datum is a Helios 0.10.6 multi-field struct, lowered by the
  pinned compiler to List [I lockUntil, B owner, B beneficiary] (validator.hl:3-7;
  @hyperionbt/helios 0.10.6; Helios changelog 2022/11/25), not Constr. The r31
  Constr-0 schema and its 10/10 rows ran on the wrong wire shape.
- The locked surface has no positional list-datum destructure, so the list-datum
  schema module time_lock_list_datum_v1 is unwritten; no artifact ships and
  nothing here accepts what the original rejects. Battery retired.
## r34 battery record (lane 90 r31 batch-06)
- Value battery CU-208-helios-time-lock.json (4 rows, source-shaped ScriptContext data, 2 source-accept + 2 source-reject rows) ends
  CLAIM-VERIFIED at compile default and -O1: every row matches at both levels.
- Net relation vs the source: strictly stronger - beneficiary after-lock spends here match the source; the owner before-lock arm the source accepts is refused here.
- Prover log: r34-batteries/CU-208-helios-time-lock.log
## karda-r36 battery (CU-208-helios-time-lock)
- Lane 90 r36 converts the unit to RECORDED-GAP: the r34 PARTIAL claim rested on Constr artifact-shaped datums, but the source wire shape is the Helios List [lockUntil, owner, beneficiary] (validator.hl:3-7; 0.10.6 struct rule), and Constr datums are source-rejected (unListData error at validator.hl:20). A constrType record always decodes Constr tag 0 (KRD-14); no locked view reads a List datum past its head (`first`/`count` exist; no tail/index prim, `field` is Constr-only), so the owner/beneficiary positions are unreachable.
- Prefail proof: r36-batteries/CU-208-helios-time-lock.prefail.{karda,json} — 4 non-original-shaped Constr-datum rows (source rejects at validator.hl:20, pre-gap form wrong-admitted) from the reviewer group-C value battery (CONSTR/* WRONG-ACCEPT rows), re-verified this session with the pinned karda exe and pluc. Expect CLAIM-NOT-VERIFIED.
- The shipped unit refuses: `karda check` / `karda compile` (default and -O1) exit 1 with the located KARD-E2905 (`ListDatumTimeLockHolds`) diagnostic; no artifact ships. Pre-gap karda-section arm claims describe the pre-gap form only and are superseded by this record.
