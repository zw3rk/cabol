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

- SELECT CASE REDEEMER spells but the source redeemer is an ignored parameter (VestingValidator.java:12) with no variants to select, so none is rendered; no arm dropped.
- Deadline field is decoded but never read — faithful to the source, whose validate never reads it and whose isPastDeadline helper (:7-9) is dead code; the artifact deliberately adds no deadline REQUIRE (would strengthen the source); no ABA-21 boundary reading applies since no policy time fence exists.
- Net acceptance relation (stated in artifact): on stand-in-decodable data neither weaker nor stronger than the source; on data whose deadline field fails PosixTime decoding the artifact is stronger (rejects at the DIM).
- 32-byte beneficiary width (DECIDED ledger-impossible): the source compares raw bytes and accepts a 32-byte beneficiary signed by the same 32 bytes; the locked surface offers no 32-byte signer width beyond the attested 28-byte PaymentKeyHash CONSTs (ABA-20-keyhash-eq.abas) -- the disclosed row rejects here.
- USES VestingDatumV1 is the campaign datum-module stand-in; no schema products resolve at campaign base 2c2700dcc.
- Verification route not executed by this lane (prohibited); Reviewer header left 'queued' per ABA-24 for the controller.

Lane uncertainties for the reviewer: The parse route (dune exec adabasic -- parse <file>) was NOT run — the ask prohibits running parsers/builds; the controller verifies. Every form used is cited to the locked fixture (test/family/locked_fc01/family_vesting_claim.abas:1-15) or Phase 8 LD-A3/LD-A4, and the sibling W6 conventions were taken from CU-231/CU-232 adabasic artifacts read this ask; expected route status is accepted-pending-route per HARNESS, but that check is unrun by me. signedBy semantics are grounded by reading the pinned repo's julc-stdlib ContextsLib.java at the same commit (read-only); the entry point's call into it (:15) is unambiguous. Datum field types are stand-in typings by use — the source fields are raw PlutusData; the deadline carrier-typing deviation (DIM rejects non-PosixTime deadline data the source would ignore) is disclosed in the artifact rather than silenced.

## karda

- The pinned file's effective policy has NO deadline leg — isPastDeadline (source:7-9) is dead code; translated as dropped with header disclosure, no guard added (adding one would reject spends the source accepts).
- Datum fields typed by role (PlutusV3.PubKeyHash; PlutusV3.POSIXTime) over the source's raw PlutusData — the locked typed constrType module form is the only sanctioned datum shape (KRD-14); encoding refinement recorded in the header, not silent. Verdict consequence (PARTIAL direction): a non-integer deadline (bytes, Constr, List) is source-accepted (PlutusData fields carry no guard, StrictBoundaryGenerator.java:166) and rejected here (disclosed wrong-reject, fail-closed; 3 r37 battery rows).
- VestingDatumV1 is the locked campaign stand-in resolved from the installed module set; no schema products exist to machine-verify field typing at this base commit.
- No time-fence guard exists to spell: had the dead helper been live, its strict currentTime > deadline reading (source:8-9) would map to the KRD-16 strict family (> over the effective validity view).
- Route/parser check not run per lane law (ask forbids builds/parsers; controller verifies) — locked-form artifact is accepted-pending-route.
- Off-chain halves of the julc playground (julc-examples tests, e.g. VestingValidatorTest.java's own inline simplified validators) have no on-chain locked-surface representation and are not translated.

Lane uncertainties for the reviewer: 1) require message "unauthorized" is adopted from the locked fixture (fixture:4) since the Java source states no failure message; a reviewer may prefer a vesting-specific string. 2) Route check NOT run (ask forbids parsers/builds; controller verifies) — locked-form artifact is accepted-pending-route per the style-guide verification note (base-commit route rejects the locked fixture, evidence 2026-09-22). 3) Raw-PlutusData → PubKeyHash/POSIXTime field typing is the role reading (ContextsLib.java:107-117; README.md:212; authority's own datum example lines 947-953); unverifiable until schema products exist. 4) Source-side behavior on malformed signatory elements is the JuLC runtime's decode concern, not pinned by the example — the artifact's net-relation sentence scopes malformed-input strictness accordingly.
- Datum probe shapes Constr 1 [bytes, int] (tag-1) and Constr 0 [bytes, int, int] (three-field) reject on both sides (battery rows datum-tag-1, datum-three-fields; fail-closed on the strict decode).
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
## karda-r37 battery (CU-233-julc-java-examples)
- The r37 battery carries the ORIGINAL's verdict in `expect` -- 12 rows (11 carried + 1 new deadline-list row), 5 original accepts, 7 original rejects, 9 MATCH + 3 disclosed DIFFs (deadline bytes/Constr/List, all fail-closed), 0 wrong-accepts at default and -O1.
- Texts corrected: the unit no longer claims identical accept sets -- the non-integer-deadline source-accept drop is stated in the header and here. Claim: PARTIAL.
