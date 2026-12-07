# LIMITATIONS — CU-233-julc-java-examples

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## cabol

- No expressibility gap: the source policy is one signer leg and renders decision-exact on the locked surface.
- Dead code not rendered: static helper isPastDeadline (java:7-9) is never invoked from the entrypoint; parameterized subroutines do not exist on this surface (CBL-25), and rendering it could not change acceptance. Its strict fence would have been expressible (VALIDATE TIME-RANGE ... IS AFTER, CBL-27 strict family), so no capability gap is recorded.
- Datum field deadline (java:5) is declared but unenforced in the source; kept in the decode (position is the encoding, CBL-09) and deliberately given no VALIDATE TIME-RANGE leg — adding one would strengthen the policy beyond the source (A2).
- Net acceptance relation (CBL-28): neither weaker nor stronger on datums whose fields conform to the intended types (28-byte beneficiary bytestring, integer deadline); stronger — rejects at decode — on datums whose unread deadline field is not integer data. Accepts iff the spending datum decodes as Constr 0 [28-byte payment-key hash, POSIX time] and the beneficiary key signed; the 28-byte typed pin cannot flip a decision (equality with a 28-byte signatory hash implies equal length; malformed beneficiary rejects in both).
- Parser not run (lane law: no builds/parsers; controller verifies). Locked-surface forms are expected to be rejected by today's pre-lock route per style-guide A6 — row should be recorded accepted-pending-route after controller verification.

Lane uncertainties for the reviewer: CONTRACT-ID chosen as CU-233-JULC-VESTING (CBL-20 unit-prefix + subject); sibling W6 lanes picked their own naming shapes for CU-231/232, so the controller may want to reconcile the unit's cross-language naming. Row subject needed no CBL-29 selection: the ask pins exactly one file, which is the whole subject. Reviewer header left 'queued' per CBL-30(1) — never self-filled. The LINKAGE reproduces the locked fixture's forms; per style-guide A6 they are expected to fail the current pre-lock parse route.

## pascard

- Named helper declarations have no locked-surface form (PAS-15(7)); the source's isPastDeadline is dead code (never referenced by the entrypoint) and is untranslated, not inlined.
- PosixTime nominal type absent (PAS-15(10)); deadline carried as Integer and unread by both source entrypoint and artifact - no validity guard exists in the source to translate.
- No validity-interval, value, output, or mint constraint in the source entrypoint; none added (PAS-10/PAS-19 posture).
- Parse gate (`dune exec pascard -- parse`) not run by this lane - prohibited by the work order; reported as not run, controller verifies.

Lane uncertainties for the reviewer: 1) Typing seam, disclosed in header: the pinned example passes the PlutusData datum field to the byte[]-parameterized stdlib signedBy (only overload, ContextsLib.java:107); I translated the stdlib-documented semantics (byte-string-equality signatory membership, :103-117). A reviewer could alternatively read the example as not-compiling-as-pinned; the policy reading is unaffected. 2) Because the source entrypoint never checks the deadline, this cell deliberately carries no StartsAfter/StartsAtOrAfter guard, unlike sibling vesting cells CU-041/CU-112 whose sources do check it - a reviewer skimming the vesting name might expect one; the header states why. 3) Parse gate not run by this lane (ask prohibits parsers/compilers); shell-2 route-register form is expected to parse per the style-guide parse-gate note - controller to verify with dune exec pascard -- parse.
- Lane l88 FAM-1 port (2026-11-13): artifact rewritten from the retired route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts). Preserved checks: SignedBy(datum.beneficiary) (deadline field carried, unchecked). Verdict battery pairs-2.json CU-233-julc-java-examples agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 11 contexts. Also: datum Integer fields are re-spelled PosixTime (locked datum records admit only PaymentKeyHash/PosixTime-typed fields, PASC-EP-E008; wire encoding is identically I(n); unread integer values stay unchecked).

## adabasic

- Wave 3a re-expression (ADDENDUM 13(3)): the unit is open-world Structured BASIC (`VALIDATOR Vesting SPENDING CONTEXT Ctx`) compiled through the shared `Cardano_ir` lowering. The v0.1.0 stand-in schema (`USES VestingDatumV1`) is retired: the datum record is declared in the file.
- `TYPE VestingDatum CONSTR 0` mirrors `record VestingDatum(PlutusData beneficiary, PlutusData deadline)` (VestingValidator.java:5). `Beneficiary` is a `ByteString` of any width, because signedBy compares the key as raw bytes (VestingValidator.java:14-15); `Deadline` stays `Data`, because validate never reads it. The old disclosed differences (a non-integer deadline rejecting at the datum decode, and a 32-byte beneficiary rejecting for width) no longer apply: the battery feeds a bytes deadline, a Constr deadline, a Map deadline and 27- and 32-byte beneficiaries, and every verdict matches the source.
- The sole policy gate is `REQUIRE Datum.Beneficiary IN Ctx.Signers` then `ACCEPT` (signatory membership, VestingValidator.java:15). The redeemer is an ignored parameter (VestingValidator.java:12) and is not read. The helper isPastDeadline (VestingValidator.java:7-9) is never called from validate, so the artifact adds no deadline condition.
- Datum shape: the declared record decodes only a Constr tag 0 with two fields; a missing datum, a tag-1 datum and a three-field datum reject, as the battery rows record for the source.
- Every other purpose rejects (a spending validator only; VestingValidator.java:3).
- Net acceptance relation: FAITHFUL on the 23 battery rows (11 accept/accept, 12 reject/reject, 0 disclosed), default and -O1.

## karda

- Wave 3a (open-world re-expression): `PlutusV3.spending[Vesting; `data; vesting]` with `Vesting: PlutusV3.constr[0; `beneficiary`deadline ! (`pkh;`data)]` and the beneficiary membership fold `(tx.sigs ? d.beneficiary) < #tx.sigs`. The deadline is the source's untyped PlutusData field (VestingValidator.java:5), carried by the `data codec and never read, so non-integer deadline datums are admitted exactly as the source admits them (the r37 DIFFs of the retired surface no longer exist). The v0.1.0 `PlutusV3.spendingValidator` route no longer exists; this artifact replaces it.
- Net acceptance relation: the decision is the source's own beneficiary-signature gate (VestingValidator.java:13-15) with the record's exact tag/arity boundary. 12-row original-shaped battery, 5 original accepts, 7 original rejects, 12 MATCH, 0 wrong-accepts at default and -O1. Claim: FAITHFUL.
Off-wire datum shapes: tag-1 (Constr 1 [B, I]) is rejected on both sides (verdicts match); the three-field datum Constr 0 [B, I, I] is rejected on both sides (verdicts match, exact record arity).

- `karda compile` exit 0 at default and -O1; `karda check` exit 0.

## cardalog

- Dead source helper isPastDeadline (src:7-9, never invoked by validate) untranslated as policy; wiring it in would strengthen acceptance (source admits any beneficiary-signed spend regardless of deadline); its strict comparison is recorded in the artifact header only.
- Named Java constructs (class/record/static helper/annotations, src:3-16) have no locked-surface form (CLG-15); their content is fully subsumed by export_validator/1 + the head pattern + tx_signer/2 (CU-232 subsumption precedent).
- Datum fields are opaque PlutusData in the source; typed payment_key_hash (beneficiary, only use is signedBy) and integer (deadline, helper's BigInteger signature) by the imported datum module -- CU-041 typing move, disclosed not silent.
- Schema modules cardano_plutus_v3 / vesting_datum_v1 named locked-surface imports but not yet resolvable products at base commit -> accepted-pending-route (A6, CLG-15).
- No builds, parsers, or compilers run per work order; locked-surface conformance checked by fixture/authority cross-reference only -- controller runs the parse gate (A5/A6).

Lane uncertainties for the reviewer: Entry atom vesting_claim/1 is free vocabulary (CLG-14; selection is export_validator-driven) -- a reviewer may relabel. Datum module vesting_datum_v1 coincides with the locked fixture's import; here the coincidence is exact (same two fields, same order: beneficiary, deadline), so no schema entry beyond the fixture's is assumed -- its product status at base commit is the recorded A6 gap. Beneficiary/deadline typed payment_key_hash/integer by the datum module while the source fields are opaque PlutusData (the CU-041 schema-typing move, disclosed). No parse/check run (work order bars parsers/compilers; base route rejects locked forms, HARNESS.md 2026-09-22): accepted-pending-route (A6), controller verifies. Lane id written in CLG-19.2's wave-<unit-slug>-cardalog form; same-wave sibling CU-232 used a short form -- controller may normalize to coverage.jsonl.

## r29 (lane 94, ADDENDUM 16)
- Class: FAITHFUL, rows=6 accepts=2/2 rejects=4/4 dflt_o1_agree=True.
- Battery: test/cardalog/corpus_batteries/CU-233-julc-java-examples_battery.py.
- Disclosure: Exact signer policy; deadline helper dead in source; no drops.
