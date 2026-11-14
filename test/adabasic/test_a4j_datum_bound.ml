open OUnit2

(* WO 2026-08-19: bind the script arguments. A DATUM declaration names the
   spending-datum fields (KEYHASH = field 0 bytes, TIME = field 1 integer —
   the V3 vesting shape Constr 0 [B beneficiary; I deadline]), and
   HAS_SIGNER / TX_LOWER_BOUND read their operand through DATUM.<field>. The
   point under test is the ONE-ARTIFACT property: compile once, then let only
   the datum and the transaction vary. Recompiling per case would pass with a
   constant-folding frontend and prove nothing, so every case below reuses the
   same compiled artifacts. *)

module Backend = Cabol_backend

(* The work-order surface, verbatim. *)
let source =
  "PROGRAM Vesting\n\
   DATUM beneficiary AS KEYHASH, deadline AS TIME\n\
   REQUIRE HAS_SIGNER DATUM.beneficiary\n\
   REQUIRE TX_LOWER_BOUND >= DATUM.deadline\n\
   ACCEPT\n"

let vesting_context ~beneficiary ~deadline ~signatories ~validity_lower =
  Cabol_kernel.Sc_fixture.to_script_context_data ~signatories ~validity_lower
    (Cabol_kernel.Sc_fixture.Spending
       { tx_id = "tx"; out_index = 0; redeemer_int = 0;
         deadline_posix_ms = deadline; lovelace_have = 1; lovelace_need = 1;
         datum_beneficiary = beneficiary })

let minting_context =
  Cabol_kernel.Sc_fixture.to_script_context_data
    ~signatories:[ "ben" ] ~validity_lower:2000
    (Cabol_kernel.Sc_fixture.Minting
       { currency_symbol = "pol"; redeemer_int = 0; lovelace_have = 1;
         lovelace_need = 1 })

(* Lane 89 B4 (FAM-2): key slots take exact 56-hex literals. The pair
   below stands in for any literal key: the "ab" hex decodes to 28 0xab
   bytes, matching the eval-route parity test. *)
let cust_hex = String.init 56 (fun i -> if i mod 2 = 0 then 'a' else 'b')
let cust_bytes = String.make 28 '\xab'

let compile_of src =
  let out = Cabol_adabasic.Surface.parse_and_compile src in
  match out.Backend.Compile.artifacts with
  | Some artifacts -> artifacts
  | None ->
      let rendered =
        String.concat "; "
          (List.map Backend.Diagnostic.to_string out.Backend.Compile.diagnostics)
      in
      assert_failure ("datum-bound source failed to compile: " ^ rendered)

let accepted artifacts data =
  Backend.Eval_reference.is_unit_success
    (Backend.Eval_reference.evaluate_validator_with_data artifacts data)

let rejected artifacts data = not (accepted artifacts data)

let contains haystack needle =
  let rec loop index =
    if index + String.length needle > String.length haystack then false
    else if String.sub haystack index (String.length needle) = needle then true
    else loop (index + 1)
  in
  loop 0

(** Compile once; the datum and the transaction are the only things that
    change from here on. *)
let test_one_artifact_many_datums _ =
  let artifacts = compile_of source in
  assert_equal ~printer:(fun stamp -> stamp) "[RESIDUAL-SC]"
    (Backend.Backend_artifacts.cli_stamp_of_option
       artifacts.Backend.Backend_artifacts.residual_mode);
  (* The work-order matrix: accept for ben/ben; a datum naming cust while ben
     signs must reject, which a baked-in "ben" could not do; accept once the
     signature follows the datum. *)
  assert_bool "ben datum, ben signs: accept"
    (accepted artifacts
       (vesting_context ~beneficiary:"ben" ~deadline:1000
          ~signatories:[ "ben" ] ~validity_lower:2000));
  assert_bool "cust datum, ben signs: reject"
    (rejected artifacts
       (vesting_context ~beneficiary:"cust" ~deadline:1000
          ~signatories:[ "ben" ] ~validity_lower:2000));
  assert_bool "cust datum, cust signs: accept"
    (accepted artifacts
       (vesting_context ~beneficiary:"cust" ~deadline:1000
          ~signatories:[ "cust" ] ~validity_lower:2000));
  (* The deadline is read the same way: raising it in the datum makes the same
     transaction too early, and catching up accepts again. *)
  assert_bool "raised datum deadline, unchanged transaction: reject"
    (rejected artifacts
       (vesting_context ~beneficiary:"ben" ~deadline:5000
          ~signatories:[ "ben" ] ~validity_lower:2000));
  assert_bool "raised datum deadline, caught-up transaction: accept"
    (accepted artifacts
       (vesting_context ~beneficiary:"ben" ~deadline:5000
          ~signatories:[ "ben" ] ~validity_lower:5000));
  assert_bool "one millisecond early: reject"
    (rejected artifacts
       (vesting_context ~beneficiary:"ben" ~deadline:5000
          ~signatories:[ "ben" ] ~validity_lower:4999))

(** The route reads a spending datum, so a Minting context must fail closed:
    there is no datum to read, and the purpose gate rejects before any field
    is walked. *)
let test_minting_context_rejects _ =
  let artifacts = compile_of source in
  assert_bool "a Minting context must reject"
    (rejected artifacts minting_context)

(** The beneficiary must not be baked into the artifact — that is what makes
    one script serve every agreement. "ben" = 62656e, "cust" = 63757374. *)
let test_no_beneficiary_baked_into_artifact _ =
  let artifacts = compile_of source in
  let uplc = artifacts.Backend.Backend_artifacts.uplc_text in
  assert_bool "signer comparison is live" (contains uplc "equalsByteString");
  assert_bool "uplc must not bake in the test beneficiary"
    (not (contains uplc "62656e"));
  assert_bool "uplc must not bake in the alternate beneficiary"
    (not (contains uplc "63757374"));
  assert_equal ~msg:"same source compiles to the same bytes"
    ~printer:(fun text -> String.length text |> string_of_int)
    uplc (compile_of source).Backend.Backend_artifacts.uplc_text

(** Partial shapes and mixtures with the literal legs. *)
let test_partial_shapes_and_literal_mix _ =
  (* KEYHASH only: the beneficiary comes from the datum, the deadline stays a
     source literal. *)
  let keyhash_only =
    "PROGRAM Vesting\n\
     DATUM beneficiary AS KEYHASH\n\
     REQUIRE HAS_SIGNER DATUM.beneficiary\n\
     ACCEPT\n"
  in
  let keyhash_artifacts = compile_of keyhash_only in
  assert_bool "keyhash-only: ben datum, ben signs: accept"
    (accepted keyhash_artifacts
       (vesting_context ~beneficiary:"ben" ~deadline:1000
          ~signatories:[ "ben" ] ~validity_lower:2000));
  assert_bool "keyhash-only: cust datum, ben signs: reject"
    (rejected keyhash_artifacts
       (vesting_context ~beneficiary:"cust" ~deadline:1000
          ~signatories:[ "ben" ] ~validity_lower:2000));
  (* A literal signer composes with the datum-bound signer: both must sign. *)
  let mixed =
    Printf.sprintf
      "PROGRAM Vesting\n\
       DATUM beneficiary AS KEYHASH\n\
       REQUIRE HAS_SIGNER %s\n\
       REQUIRE HAS_SIGNER DATUM.beneficiary\n\
       ACCEPT\n"
      cust_hex
  in
  let mixed_artifacts = compile_of mixed in
  assert_bool "literal and datum signers both present: accept"
    (accepted mixed_artifacts
       (vesting_context ~beneficiary:"ben" ~deadline:1000
          ~signatories:[ "ben"; cust_bytes ] ~validity_lower:2000));
  assert_bool "literal signer missing: reject"
    (rejected mixed_artifacts
       (vesting_context ~beneficiary:"ben" ~deadline:1000
          ~signatories:[ "ben" ] ~validity_lower:2000));
  (* TIME only: the deadline comes from the datum, anyone may sign when late. *)
  let time_only =
    "PROGRAM Vesting\n\
     DATUM deadline AS TIME\n\
     REQUIRE TX_LOWER_BOUND >= DATUM.deadline\n\
     ACCEPT\n"
  in
  let time_artifacts = compile_of time_only in
  assert_bool "time-only: late transaction accepts"
    (accepted time_artifacts
       (vesting_context ~beneficiary:"ben" ~deadline:1000
          ~signatories:[ "anyone" ] ~validity_lower:1000));
  assert_bool "time-only: too early rejects"
    (rejected time_artifacts
       (vesting_context ~beneficiary:"ben" ~deadline:2000
          ~signatories:[ "anyone" ] ~validity_lower:1999));
  (* Field names match case-insensitively, COBOL-style. *)
  let case_insensitive =
    "PROGRAM Vesting\n\
     DATUM Beneficiary AS KEYHASH\n\
     REQUIRE HAS_SIGNER DATUM.BENEFICIARY\n\
     ACCEPT\n"
  in
  assert_bool "uppercase reference resolves against the declared field"
    (accepted (compile_of case_insensitive)
       (vesting_context ~beneficiary:"ben" ~deadline:1
          ~signatories:[ "ben" ] ~validity_lower:2000))

(** Lane 89 B4 (FAM-2): key slots take exact 56-hex literals — the
    56-hex literal form keeps working; a bare label is a located
    refusal, not raw bytes. *)
let test_literal_forms_still_compile _ =
  let literal =
    Printf.sprintf
      "PROGRAM Vesting\n\
       REQUIRE HAS_SIGNER %s\n\
       REQUIRE TX_LOWER_BOUND >= 1000\n\
       ACCEPT\n"
      cust_hex
  in
  let artifacts = compile_of literal in
  assert_bool "literal signer and deadline accept"
    (accepted artifacts
       (vesting_context ~beneficiary:"ben" ~deadline:1000
          ~signatories:[ cust_bytes ] ~validity_lower:1000));
  assert_bool "literal deadline, too early rejects"
    (rejected artifacts
       (vesting_context ~beneficiary:"ben" ~deadline:1000
          ~signatories:[ cust_bytes ] ~validity_lower:999));
  (* A bare label in the key slot is refused at its line. *)
  (match
     (Cabol_adabasic.Surface.parse_and_compile
        "PROGRAM Vesting\n\
         REQUIRE HAS_SIGNER ben\n\
         REQUIRE TX_LOWER_BOUND >= 1000\n\
         ACCEPT\n")
       .diagnostics
   with
  | { Backend.Diagnostic.primary = Some loc; message; _ } :: _ ->
      assert_equal ~msg:"bare label refusal line" ~printer:string_of_int 2
        loc.Backend.Diagnostic.line_start;
      assert_bool "bare label refusal names the key law"
        (contains message "are not keys")
  | _ -> assert_failure "a bare key label was not a located refusal");
  (* The W10-D008 undeclared spelling is untouched. *)
  ignore
    (compile_of
       (Printf.sprintf
          "PROGRAM Vesting\n\
           REQUIRE HAS_SIGNER %s\n\
           REQUIRE TX_LOWER_BOUND >= DATUM_DEADLINE\n\
           ACCEPT\n"
          cust_hex))

(** A datum error reports the line it is about. *)
let expect_error_line expected src =
  let out = Cabol_adabasic.Surface.parse_and_compile src in
  match (out.Backend.Compile.artifacts, out.Backend.Compile.diagnostics) with
  | Some _, _ -> assert_failure "malformed datum source unexpectedly compiled"
  | None, { Backend.Diagnostic.primary = Some loc; _ } :: _ ->
      assert_equal ~msg:"located diagnostic line" ~printer:string_of_int
        expected loc.Backend.Diagnostic.line_start
  | None, _ ->
      assert_failure "expected a located error diagnostic (with a primary line)"

let test_diagnostics_are_located _ =
  (* Unknown field, at the REQUIRE that uses it. *)
  expect_error_line 3
    "PROGRAM Vesting\n\
     DATUM beneficiary AS KEYHASH, deadline AS TIME\n\
     REQUIRE HAS_SIGNER DATUM.nosuch\n\
     ACCEPT\n";
  (* A TIME field used where a KEYHASH is needed. *)
  expect_error_line 3
    "PROGRAM Vesting\n\
     DATUM beneficiary AS KEYHASH, deadline AS TIME\n\
     REQUIRE HAS_SIGNER DATUM.deadline\n\
     ACCEPT\n";
  (* A KEYHASH field used where a TIME is needed. *)
  expect_error_line 4
    "PROGRAM Vesting\n\
     DATUM beneficiary AS KEYHASH, deadline AS TIME\n\
     REQUIRE HAS_SIGNER DATUM.beneficiary\n\
     REQUIRE TX_LOWER_BOUND >= DATUM.beneficiary\n\
     ACCEPT\n";
  (* A datum reference with no DATUM declaration at all. *)
  expect_error_line 2
    "PROGRAM Vesting\n\
     REQUIRE HAS_SIGNER DATUM.beneficiary\n\
     REQUIRE TX_LOWER_BOUND >= DATUM.deadline\n\
     ACCEPT\n";
  (* Declaration errors, at the DATUM line. *)
  expect_error_line 2
    "PROGRAM Vesting\n\
     DATUM beneficiary AS STRING\n\
     REQUIRE HAS_SIGNER DATUM.beneficiary\n\
     ACCEPT\n";
  expect_error_line 2
    "PROGRAM Vesting\n\
     DATUM beneficiary AS KEYHASH, deadline AS STRING\n\
     REQUIRE HAS_SIGNER DATUM.beneficiary\n\
     ACCEPT\n";
  expect_error_line 2
    "PROGRAM Vesting\n\
     DATUM a AS KEYHASH, b AS KEYHASH\n\
     REQUIRE HAS_SIGNER DATUM.a\n\
     ACCEPT\n";
  expect_error_line 2
    "PROGRAM Vesting\n\
     DATUM a AS KEYHASH, a AS TIME\n\
     REQUIRE HAS_SIGNER DATUM.a\n\
     ACCEPT\n";
  expect_error_line 2
    "PROGRAM Vesting\n\
     DATUM beneficiary KEYHASH\n\
     REQUIRE HAS_SIGNER DATUM.beneficiary\n\
     ACCEPT\n";
  (* The declaration must precede the requirements. *)
  expect_error_line 3
    (Printf.sprintf
       "PROGRAM Vesting\n\
        REQUIRE HAS_SIGNER %s\n\
        DATUM beneficiary AS KEYHASH\n\
        ACCEPT\n"
       cust_hex);
  (* Mixtures that the datum route does not take, each at its own line. *)
  expect_error_line 4
    "PROGRAM Vesting\n\
     DATUM beneficiary AS KEYHASH\n\
     REQUIRE HAS_SIGNER DATUM.beneficiary\n\
     REQUIRE VALUE_PAID_TO ben >= 5\n\
     ACCEPT\n";
  expect_error_line 2
    "PROGRAM Vesting\n\
     REQUIRE VALUE_PAID_TO DATUM.beneficiary >= 5\n\
     ACCEPT\n";
  expect_error_line 3
    "PROGRAM Vesting\n\
     DATUM deadline AS TIME\n\
     REQUIRE TX_LOWER_BOUND >= DATUM_DEADLINE\n\
     ACCEPT\n";
  expect_error_line 3
    "PROGRAM Vesting\n\
     DATUM beneficiary AS KEYHASH\n\
     REQUIRE REDEEMER_MESSAGE \"hello\"\n\
     ACCEPT\n";
  expect_error_line 3
    "PROGRAM Vesting\n\
     DATUM beneficiary AS KEYHASH\n\
     REQUIRE SIGNER_COUNT 1 OF a\n\
     ACCEPT\n";
  (* A bare DATUM operand is a botched reference, not a signer named DATUM. *)
  expect_error_line 2
    "PROGRAM Vesting\n\
     REQUIRE HAS_SIGNER DATUM\n\
     ACCEPT\n"

let suite =
  "a4j-datum-bound"
  >::: [
         "one-artifact-many-datums" >:: test_one_artifact_many_datums;
         "minting-context-rejects" >:: test_minting_context_rejects;
         "no-beneficiary-baked-into-artifact"
         >:: test_no_beneficiary_baked_into_artifact;
         "partial-shapes-and-literal-mix" >:: test_partial_shapes_and_literal_mix;
         "literal-forms-still-compile" >:: test_literal_forms_still_compile;
         "diagnostics-are-located" >:: test_diagnostics_are_located;
       ]

let () = run_test_tt_main suite
