# LIMITATIONS — CU-204-vesting

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## adabasic

- FAITHFUL (Wave 3d-2 open-world re-expression, ADDENDUM 13(3)): the unit is open-world Structured BASIC (`VALIDATOR Vest SPENDING CONTEXT Ctx` with the `VestingAction` CHOICE) compiled through the shared `Cardano_ir` lowering; the retired v0.1.0 closed-world spelling (refused with [ABAS-E2109]) is replaced. The Wave 3d-2 battery has 19 original-shaped rows: 5 accept/accept, 14 reject/reject, 0 disclosed, at default and -O1 (approved pluc).
- The datum is the Helios struct as a bare 3-item Data list `[creator, beneficiary, deadline]` (vesting.hl:3-7), read positionally through `FOR EACH` field capture with `REQUIRE N = 3`: a two-field list carries no deadline to read and rejects (vesting.hl:6), and a byte-string deadline fails the Time decode on both sides. The redeemer is the enum `Cancel` constr 0 | `Claim` constr 1 (vesting.hl:9-12), dispatched by `SELECT CASE`. `now` is `tx.time_range.start` (vesting.hl:16): the artifact first requires a finite lower bound at or after -1000000000000000 (no POSIX time lies below it), which the -infinity rows fail exactly as the unreadable `now` fails in the source. Cancel (vesting.hl:19-25) is then lower strictly before the deadline (`NOT VALIDITY_STARTS_AT_OR_AFTER`) with the creator signed; Claim (vesting.hl:26-32) is lower strictly after the deadline (`VALIDITY_STARTS_AFTER`) with the beneficiary signed. Reward and penalty traces are dropped; the unit is spending-only.

## cabol

- Source trace("VS1:")..trace("VS4:") labels (vesting.hl:21-31) dropped: pure diagnostics, no locked construct, no acceptance effect.
- Both time legs read the raw finite range start explicitly (lane 53 r2, READ-RANGE-START via the data-constr probes): Helios time_range.start ignores the lower-bound closure, so no effective-bound spelling is exact — the previous tx-valid-from / IS AFTER spellings are removed. Cancel accepts iff raw start < deadline, Claim iff raw start > deadline; a non-finite start rejects as the source's unset-start error does.
- Net acceptance relation (CBL-28): equal to the source — per redeemer, accepts exactly the source's time-fence && signature conjunction on closed, open and non-finite lower bounds (corrects the r2 "neither weaker nor stronger" label: the bullet describes exactness); unknown redeemer tags reject via WHEN OTHER and a missing datum rejects via IS OMITTED ELSE, matching the source's enum/datum decoding.
- No parameterized subroutines or redeemer-arity introspection used; both redeemer arms are fieldless per the source enum, so no expressibility gap was hit beyond the dropped trace labels.

Lane uncertainties for the reviewer: 1) WHEN CONSTR n () nullary arms: attested in accepted corpus set (CU-005/CU-017/CU-021/CU-039) and Blaster fixtures, not in LOCK/FC set (CU-005 disclosed same). 2) Raw range-start reads via the data-constr probes on a DATA-declared interval (lane 53 r2): the probe family is corpus-attested (CU-157/CU-028), the interval application is new and flagged in the banner for senior review. 3) WS-NOW is PIC S9(18) COMP-5 compared against a USAGE POSIX-TIME datum field — integer-to-integer, but the exact type mix is unattested (FC05 compared COMP-5 vs COMP-5); LOCK bars spelling DEADLINE as COMP-5 (range restriction). 4) The NegInf-start error claim is grounded in vendored helios.js:27327 (three field_0 extractions), reasoned, not executed. 5) Lane token w1-cc-0204-cabol used verbatim per work order, matching W1 sibling CU-039. Parse/compile intentionally not run (controller verifies).

## cardalog

- Tag dispatch via tx_redeemer_constr/1 is pre-lock attested (FC05/FC06) and pending-route on the locked surface (CLG-15); artifact is accepted-pending-route (A6).
- Imported schema modules cardano_plutus_v3 and vesting_datum_v1 are not yet resolvable products at the base commit (CLG-15; A6 accepted-pending-route).
- LD-D3 predicate/argument/determinism directives for the four local relations are authority-sanctioned supplemental forms, not fixture-attested (CLG-12).
- Open-lower-bound txs (a class real contexts do not carry): tx_validity_start/2's t+1 ms normalization diverges by one tick, in either arm's direction, from Helios's raw extraction; closed bounds are exact — net acceptance neither weaker nor stronger (stated in header per CLG-17).
- Source .trace("VS1..VS4") debug wrappers dropped — off-chain only, no on-chain policy counterpart (disclosed in header).
- Datum constructor vesting_datum/3 carries CU-204's three-field Datum and coincides in name with the FC01 fixture's two-field vesting_datum/2 (CU-041 precedent, disclosed in header).
- No compiler/parser check run (forbidden by the ask): surface conformance verified by text-level checks only (grep over code lines for forbidden constructs; directive-order listing); the controller verifies the route.

Lane uncertainties for the reviewer: Lane id `w1-cc-0204-cardalog` taken verbatim from the ask (sibling W1 lanes CU-021/CU-022 use the same shape); CLG-19.2's `wave-<unit-slug>` shape differs — controller may reconcile. Helios time-fence semantics are grounded in this pin's own vendored compiler (vesting/src/helios.js `__helios__timerange__start` = raw field extraction failing on non-finite bounds; `toValidTimeRangeData` always writes the closed flag; `__helios__tx__is_signed_by` = signatory membership); other Helios versions were not checked. CLG-16's meshjs/pycardano driver citations are cardano-templates files not present in this repo (I looked); strictness here rests on the source's literal `<`/`>`. No cardalog route run (forbidden by the ask) — parse/check status is the controller's; locked forms are accepted-pending-route per the style-guide baseline.

## karda

- Wave 3d-3 (open-world re-expression): the unit is `PlutusV3.spending[`data; `data; vesting]`. The Helios 0.10 multi-field struct Datum{creator, beneficiary, deadline} (vesting.hl:3-7) is a Data LIST [creator, beneficiary, deadline]; the artifact reads it with `PlutusV3.unList`, re-wraps the list as a `Constr 0` field list (`PlutusV3.constr[0; fields]`) and decodes it with the record codec (`bytes`, `bytes`, `int`), so the list must have exactly three fields of those kinds.
- Redeemer: the enum Cancel | Claim (vesting.hl:9-12) is read by its Constr tag with `PlutusV3.unConstrTag` (Cancel 0, Claim 1); any other tag, and a non-Constr redeemer, rejects.
- Decision: `now` is `tx.time_range.start` (vesting.hl:16), the RAW lower-bound value of the validity interval with the closed/open flag ignored. The artifact decodes `tx.validity` (Interval, lower Bound, Extended Finite/NegInf/PosInf) and requires a Finite lower bound; an infinite lower bound has no finite time and rejects. Cancel needs `now < deadline` and the creator among the signatories (vesting.hl:19-25); Claim needs `now > deadline` and the beneficiary among the signatories (vesting.hl:26-32), signing as membership in the complete signatory list (`is_signed_by`). A datum-less spend and non-spending purposes reject. The trace labels VS1-VS4 have no acceptance effect and no trace facility exists.
- Not covered by the 19-row battery (stated so FAITHFUL is not over-read): the source's field getters are lazy (headList/tailList chain), so a list of four or more fields passes there while the artifact's exact three-field record decode rejects it (fail-closed, no wrong-accept); a wrong-kind field on a leg the redeemer does not use (for example a non-bytes beneficiary under Cancel) is also rejected here by the eager record decode.
- Net acceptance relation: 19-row original-shaped battery, 5 original accepts, 14 original rejects, 19 MATCH + 0 disclosed DIFFs, 0 wrong-accepts. Claim: FAITHFUL.
- `karda compile` exit 0 at default and -O1; `karda check` exit 0.

## pascard

- Lane w3c (2026-12-08, FAITHFUL): the Wave 3c-2 compositional surface renders the Helios vesting validator over the original wire ABI: the struct Datum is a bare three-item list [creator, beneficiary, deadline] decoded as `list of Data` and read by position, the Redeemer enum is Cancel constr 0 | Claim constr 1, and the Spending ScriptInfo is taken through the `as TSpendingScript` cast so any other purpose fails closed (row rej-minting-purpose). The finite lower bound that the source reads as now before the switch (vesting.hl:16) is required up front, so -infinity lower bounds reject in both arms (rows rej-unbounded-lower-cancel and rej-unbounded-lower-claim). Cancel (vesting.hl:19-25) needs a lower bound strictly before the deadline and the creator signature (rows acc-cancel-before-deadline, acc-cancel-extra-signer and acc-cancel-last-tick-before accept; rows rej-cancel-at-deadline, rej-cancel-after-deadline, rej-cancel-unsigned and rej-cancel-beneficiary-signs reject). Claim (vesting.hl:26-32) needs a lower bound strictly after the deadline and the beneficiary signature (rows acc-claim-after-deadline and acc-claim-far-after accept; rows rej-claim-at-deadline, rej-claim-before-deadline, rej-claim-unsigned and rej-claim-creator-signs reject). Short datums, byte-string deadlines and datum-less spends fail closed (rows rej-cancel-short-datum, rej-deadline-not-integer and rej-no-datum). Live battery r37-batteries/CU-204.json: 19 rows, CLAIM-VERIFIED FAITHFUL at default and -O1 with zero fail-open rows.
- Datum encoding: the Helios struct Datum is a three-field bare list, not a Constr (the original wire shape), so every accepting row carries the list and the artifact reads its fields by position instead of declaring a Constr record (rows acc-cancel-before-deadline and acc-claim-after-deadline).
- Disclosure (ledger-unreachable classes, no battery row): the finite-lower-bound guard is `StartsAtOrAfter` at -1000000000000000, so a lower bound below that value rejects where the source reads it (no POSIX time lies there), and the time fences read the lower bound with the surface tick convention, so a synthetic open lower bound at the deadline differs by one tick from the source raw read (the open-lower-bound ruling). The source trace labels VS1..VS4 are dropped (PAS-15(4)).
- (retired form, superseded w3c) Lane l88 r27 RECORDED-GAP: the locked-surface corpus form refused for lack of a before-form and a bare-list datum spelling; retired by the FAITHFUL rewrite above (r27-batteries/CU-204.retired.pascard keeps the form for the prefail probe).

## r32 (lane 94, review r31 B1 sweep)
- Gapdemo wire fix: the fed datum is now List [creator, beneficiary, deadline],
  the true Helios 0.11.x multi-field struct encoding (lley154/helios-examples
  pins @hyperionbt/helios ^0.11.2; vendored vesting/src/helios.js v0.11.2
  StructStatement.getConstrIndex = -1; 2022/11/25 changelog). The r31
  Constr-0 declaration was the same B1 class as CU-208. REJECT-ALL preserved
  (6 rows, disclosed=3).
## karda r34 battery (CU-204)

- RECORDED GAP (lane 90 r31): ACCEPTED redeemer-mislabeled post-deadline spends the source REJECTS (vesting.hl:16) and REJECTED Cancel clawbacks the source ACCEPTS (vesting.hl:19-25); converted to a located
  KARD-E2905 refusal (`RedeemerDispatchSelectsClaim`), no artifact ships. Gap proof:
  r34-batteries/CU-204-vesting.prefail.log (CLAIM-NOT-VERIFIED default/-O1); refusal:
  r34-batteries/CU-204-vesting.log (CLAIM-VERIFIED).
