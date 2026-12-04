open OUnit2

(* WO 2026-08-19: bind the script arguments. FAM-1 (lane 96): the flip is
   armed, so every PROGRAM/DATUM legs source below retires with the located
   ABAS-SURFACE-RETIRED diagnostic naming the forward CONTRACT model. The
   datum-bound verdict shapes live on the forward twin (FC01 WITH-form port,
   parity table row 2: datum-bound beneficiary/deadline). *)

module Backend = Cabol_backend

(* The work-order surface, verbatim. *)
let source =
  "PROGRAM Vesting\n\
   DATUM beneficiary AS KEYHASH, deadline AS TIME\n\
   REQUIRE HAS_SIGNER DATUM.beneficiary\n\
   REQUIRE TX_LOWER_BOUND >= DATUM.deadline\n\
   ACCEPT\n"

(* Lane 89 B4 (FAM-2): key slots take exact 56-hex literals. The pair
   below stands in for any literal key: the "ab" hex decodes to 28 0xab
   bytes, matching the eval-route parity test. *)
let cust_hex = String.init 56 (fun i -> if i mod 2 = 0 then 'a' else 'b')

let contains haystack needle =
  let rec loop index =
    if index + String.length needle > String.length haystack then false
    else if String.sub haystack index (String.length needle) = needle then true
    else loop (index + 1)
  in
  loop 0

(* FAM-1 (lane 96): the flip is armed — a PROGRAM/DATUM legs source retires
   on the Surface facade with the located ABAS-SURFACE-RETIRED diagnostic
   naming the forward CONTRACT model. *)
let assert_retired name src =
  let out = Cabol_adabasic.Surface.parse_and_compile src in
  assert_bool
    (Printf.sprintf "%s: must not produce artifacts" name)
    (out.Backend.Compile.artifacts = None);
  match out.Backend.Compile.diagnostics with
  | { Backend.Diagnostic.code; primary = Some loc; _ } :: _ ->
      assert_equal ~printer:(fun c -> c) "ABAS-SURFACE-RETIRED" code;
      assert_equal ~msg:"retirement is located at the head"
        ~printer:string_of_int 1 loc.Backend.Diagnostic.line_start;
      assert_bool
        (Printf.sprintf "%s: names the forward model" name)
        (List.exists
           (fun (d : Backend.Diagnostic.t) ->
             contains (Backend.Diagnostic.to_string d) "vesting_fc01.abas")
           out.Backend.Compile.diagnostics)
  | _ -> assert_failure (name ^ ": retirement carried no diagnostic")

(** FAM-1 (lane 96): the datum-bound legs source retires. The datum-bound
    verdict matrix this test pinned lives on the forward twin (FC01
    WITH-form port, parity table row 2). *)
let test_one_artifact_many_datums _ =
  assert_retired "datum-bound vesting" source

(** FAM-1 (lane 96): the datum-bound legs source retires; the purpose gate
    this test pinned is subsumed by the retirement. *)
let test_minting_context_rejects _ =
  assert_retired "datum-bound vesting, minting context" source

(** FAM-1 (lane 96): the datum-bound legs source retires — there is no
    artifact to inspect. The no-baked-keys property lives on the forward
    artifact (forward CONTRACT cells). *)
let test_no_beneficiary_baked_into_artifact _ =
  assert_retired "datum-bound vesting, no-baked-keys source" source

(** FAM-1 (lane 96): the partial-shape legs sources retire. The datum-bound
    verdict shapes live on the forward twin (FC01 WITH-form port). *)
let test_partial_shapes_and_literal_mix _ =
  (* KEYHASH only: the beneficiary comes from the datum, the deadline stays a
     source literal. *)
  assert_retired "datum keyhash-only"
    "PROGRAM Vesting\n\
     DATUM beneficiary AS KEYHASH\n\
     REQUIRE HAS_SIGNER DATUM.beneficiary\n\
     ACCEPT\n";
  (* A literal signer composes with the datum-bound signer: both must sign. *)
  assert_retired "datum mixed literal+datum signers"
    (Printf.sprintf
      "PROGRAM Vesting\n\
       DATUM beneficiary AS KEYHASH\n\
       REQUIRE HAS_SIGNER %s\n\
       REQUIRE HAS_SIGNER DATUM.beneficiary\n\
       ACCEPT\n"
      cust_hex);
  (* TIME only: the deadline comes from the datum. *)
  assert_retired "datum time-only"
    "PROGRAM Vesting\n\
     DATUM deadline AS TIME\n\
     REQUIRE TX_LOWER_BOUND >= DATUM.deadline\n\
     ACCEPT\n";
  (* Field names match case-insensitively, COBOL-style — retired before use. *)
  assert_retired "datum case-insensitive field"
    "PROGRAM Vesting\n\
     DATUM Beneficiary AS KEYHASH\n\
     REQUIRE HAS_SIGNER DATUM.BENEFICIARY\n\
     ACCEPT\n"

(** FAM-1 (lane 96): the literal legs forms retire; the bare-label and
    undeclared spellings retire before their old refusals. *)
let test_literal_forms_still_compile _ =
  assert_retired "literal signer and deadline"
    (Printf.sprintf
      "PROGRAM Vesting\n\
       REQUIRE HAS_SIGNER %s\n\
       REQUIRE TX_LOWER_BOUND >= 1000\n\
       ACCEPT\n"
      cust_hex);
  (* A bare label in the key slot retires at the head. *)
  assert_retired "bare key label"
    "PROGRAM Vesting\n\
     REQUIRE HAS_SIGNER ben\n\
     REQUIRE TX_LOWER_BOUND >= 1000\n\
     ACCEPT\n";
  (* The undeclared spelling retires before use checking. *)
  assert_retired "undeclared deadline spelling"
    (Printf.sprintf
      "PROGRAM Vesting\n\
       REQUIRE HAS_SIGNER %s\n\
       REQUIRE TX_LOWER_BOUND >= DATUM_DEADLINE\n\
       ACCEPT\n"
      cust_hex)

(** FAM-1 (lane 96): a legs-route source retires at the head. *)
let expect_retired src =
  let out = Cabol_adabasic.Surface.parse_and_compile src in
  match (out.Backend.Compile.artifacts, out.Backend.Compile.diagnostics) with
  | Some _, _ -> assert_failure "retired datum source unexpectedly compiled"
  | None, { Backend.Diagnostic.code; primary = Some loc; _ } :: _ ->
      assert_equal ~printer:(fun c -> c) "ABAS-SURFACE-RETIRED" code;
      assert_equal ~msg:"retirement is located at the head" ~printer:string_of_int
        1 loc.Backend.Diagnostic.line_start
  | None, _ ->
      assert_failure "expected a located retirement diagnostic (with a primary line)"

let test_diagnostics_are_located _ =
  (* Unknown field, at the REQUIRE that uses it. *)
  expect_retired
    "PROGRAM Vesting\n\
     DATUM beneficiary AS KEYHASH, deadline AS TIME\n\
     REQUIRE HAS_SIGNER DATUM.nosuch\n\
     ACCEPT\n";
  (* A TIME field used where a KEYHASH is needed. *)
  expect_retired
    "PROGRAM Vesting\n\
     DATUM beneficiary AS KEYHASH, deadline AS TIME\n\
     REQUIRE HAS_SIGNER DATUM.deadline\n\
     ACCEPT\n";
  (* A KEYHASH field used where a TIME is needed. *)
  expect_retired
    "PROGRAM Vesting\n\
     DATUM beneficiary AS KEYHASH, deadline AS TIME\n\
     REQUIRE HAS_SIGNER DATUM.beneficiary\n\
     REQUIRE TX_LOWER_BOUND >= DATUM.beneficiary\n\
     ACCEPT\n";
  (* A datum reference with no DATUM declaration at all. *)
  expect_retired
    "PROGRAM Vesting\n\
     REQUIRE HAS_SIGNER DATUM.beneficiary\n\
     REQUIRE TX_LOWER_BOUND >= DATUM.deadline\n\
     ACCEPT\n";
  (* Declaration errors, at the DATUM line. *)
  expect_retired
    "PROGRAM Vesting\n\
     DATUM beneficiary AS STRING\n\
     REQUIRE HAS_SIGNER DATUM.beneficiary\n\
     ACCEPT\n";
  expect_retired
    "PROGRAM Vesting\n\
     DATUM beneficiary AS KEYHASH, deadline AS STRING\n\
     REQUIRE HAS_SIGNER DATUM.beneficiary\n\
     ACCEPT\n";
  expect_retired
    "PROGRAM Vesting\n\
     DATUM a AS KEYHASH, b AS KEYHASH\n\
     REQUIRE HAS_SIGNER DATUM.a\n\
     ACCEPT\n";
  expect_retired
    "PROGRAM Vesting\n\
     DATUM a AS KEYHASH, a AS TIME\n\
     REQUIRE HAS_SIGNER DATUM.a\n\
     ACCEPT\n";
  expect_retired
    "PROGRAM Vesting\n\
     DATUM beneficiary KEYHASH\n\
     REQUIRE HAS_SIGNER DATUM.beneficiary\n\
     ACCEPT\n";
  (* The declaration must precede the requirements. *)
  expect_retired
    (Printf.sprintf
       "PROGRAM Vesting\n\
        REQUIRE HAS_SIGNER %s\n\
        DATUM beneficiary AS KEYHASH\n\
        ACCEPT\n"
       cust_hex);
  (* Mixtures that the datum route does not take, each at its own line. *)
  expect_retired
    "PROGRAM Vesting\n\
     DATUM beneficiary AS KEYHASH\n\
     REQUIRE HAS_SIGNER DATUM.beneficiary\n\
     REQUIRE VALUE_PAID_TO ben >= 5\n\
     ACCEPT\n";
  expect_retired
    "PROGRAM Vesting\n\
     REQUIRE VALUE_PAID_TO DATUM.beneficiary >= 5\n\
     ACCEPT\n";
  expect_retired
    "PROGRAM Vesting\n\
     DATUM deadline AS TIME\n\
     REQUIRE TX_LOWER_BOUND >= DATUM_DEADLINE\n\
     ACCEPT\n";
  expect_retired
    "PROGRAM Vesting\n\
     DATUM beneficiary AS KEYHASH\n\
     REQUIRE REDEEMER_MESSAGE \"hello\"\n\
     ACCEPT\n";
  expect_retired
    "PROGRAM Vesting\n\
     DATUM beneficiary AS KEYHASH\n\
     REQUIRE SIGNER_COUNT 1 OF a\n\
     ACCEPT\n";
  (* A bare DATUM operand is a botched reference, not a signer named DATUM. *)
  expect_retired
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
