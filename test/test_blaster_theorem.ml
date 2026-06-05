(** Blaster theorem annotation tests. *)

open OUnit2

let base_contract verification =
  Printf.sprintf {|
IDENTIFICATION DIVISION.
CONTRACT-ID. BLASTER-THEOREM-TEST.
SCRIPT-PURPOSE. SPENDING.

DATA DIVISION.
LINKAGE SECTION.
01 VESTING-DATUM.
   05 BENEFICIARY-PKH PIC X(56).
   05 DEADLINE-TIMESTAMP PIC S9(18) USAGE COMP-5.
01 VESTING-REDEEMER.
   05 FILLER PIC X(1).
01 VESTING-CONTEXT.
   05 SCR-SIGNATORIES FIELD-INDEX SIGNATORIES OCCURS 10 TIMES.
      10 SCR-SIGNATORY-PKH PIC X(56).
   05 SCR-VALID-RANGE FIELD-INDEX VALID-RANGE.
      10 SCR-RANGE-START PIC S9(18) USAGE COMP-5.

%s
PROCEDURE DIVISION.
MAIN.
    VALIDATE SIGNATURE OF BENEFICIARY-PKH.
    VALIDATE TIME-RANGE IS AFTER DEADLINE-TIMESTAMP.
    ACCEPT.

END CONTRACT BLASTER-THEOREM-TEST.
|} verification

let spending_theorem = {|
VERIFICATION DIVISION.
BLASTER SECTION.
THEOREM VESTING-SUCCESS-IMPLIES-UNLOCK-CONDITIONS.
   FOR SPENDING.
   ASSUME VALID LEDGER CONTEXT.
   IF SCRIPT ACCEPTS
      THEN TRANSACTION SIGNED BY BENEFICIARY-PKH
       AND VALIDITY-RANGE START IS AFTER DEADLINE-TIMESTAMP.
END-THEOREM.

|}

let minting_contract = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. BLASTER-MINT-THEOREM-TEST.
SCRIPT-PURPOSE. MINTING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
ON-CHAIN-IO SECTION.
REFERENCE-INPUT-CONTROL.
    SELECT MINT-AUTH-UTXO ASSIGN TO
        UTXO-REFERENCE "a1b2c3d4e5f6a1b2c3d4e5f6a1b2c3d4e5f6a1b2c3d4e5f6a1b2c3d4#0".

DATA DIVISION.
LINKAGE SECTION.
01 MINT-REDEEMER.
   05 FILLER PIC X(1).
01 MINT-DATUM.
   05 FILLER PIC X(1).
01 MINT-CONTEXT.
   05 SCR-INPUTS FIELD-INDEX INPUTS OCCURS 20 TIMES.
      10 SCR-INPUT-TX-HASH PIC X(64).
      10 SCR-INPUT-TX-IDX PIC 9(5).
   05 SCR-MINTED FIELD-INDEX MINT OCCURS 5 TIMES.
      10 SCR-MINTED-POLICY PIC X(56).
      10 SCR-MINTED-NAME PIC X(64).
      10 SCR-MINTED-QTY PIC S9(18) USAGE COMP-5.

PROCEDURE DIVISION.
MAIN.
    ACCEPT.

VERIFICATION DIVISION.
BLASTER SECTION.
THEOREM NFT-MINT-SUCCESS-IMPLIES-ONE-SHOT.
   FOR MINTING.
   ASSUME VALID LEDGER CONTEXT.
   IF SCRIPT ACCEPTS
      THEN INPUTS CONTAIN MINT-AUTH-UTXO COUNT 1
       AND MINT CONTAINS CURRENT-POLICY-ID ASSET-COUNT 1
       AND MINT CONTAINS CURRENT-POLICY-ID TOTAL-QUANTITY 1.
END-THEOREM.

END CONTRACT BLASTER-MINT-THEOREM-TEST.
|}

let parse code =
  match Cabol_parser.Parse.parse_string ~filename:"blaster_test.cabol" code with
  | Ok program -> program
  | Error err ->
      assert_failure
        (Printf.sprintf "unexpected parse error: %s"
           (Cabol_parser.Parse.format_error err))

let assert_parse_fails code =
  match Cabol_parser.Parse.parse_string ~filename:"blaster_bad.cabol" code with
  | Ok _ -> assert_failure "expected parse failure"
  | Error _ -> ()

let compile_to_uplc program =
  Cabol_cps.Transform_utils.reset_var_counter ();
  Cabol_uplc.Codegen_textual.reset_codegen_counter ();
  Cabol_uplc.Span_tree_enhanced.reset_span_counter ();
  Cabol_uplc.Uplc_ast.reset_names ();
  let cps = Cabol_cps.Transform.transform_program program in
  let cps = Cabol_cps.Optimize.optimize_at_level
    Cabol_common.Optimization_level.O1 cps in
  let field_info = Cabol_cps.Field_analysis.analyze_program program cps in
  let uplc =
    Cabol_uplc.Codegen_textual.generate_validator_program_with_field_info
      field_info cps.params cps.body
  in
  Cabol_uplc.Uplc_pp.string_of_program uplc

let test_parse_spending_theorem _ =
  let program = parse (base_contract spending_theorem) in
  match program.Cabol_common.Ast.verification.node.blaster_theorems with
  | [ theorem ] ->
      assert_equal "VESTING-SUCCESS-IMPLIES-UNLOCK-CONDITIONS"
        theorem.node.theorem_name;
      assert_bool "valid ledger assumption captured"
        theorem.node.assume_valid_context
  | xs ->
      assert_failure
        (Printf.sprintf "expected one theorem, got %d" (List.length xs))

let test_parse_minting_theorem_after_procedure _ =
  let program = parse minting_contract in
  match program.Cabol_common.Ast.verification.node.blaster_theorems with
  | [ theorem ] ->
      assert_equal "NFT-MINT-SUCCESS-IMPLIES-ONE-SHOT"
        theorem.node.theorem_name
  | xs ->
      assert_failure
        (Printf.sprintf "expected one theorem, got %d" (List.length xs))

let test_bad_assumption_rejected _ =
  let bad =
    String.map
      (fun c -> c)
      (base_contract
         (String.concat "\n" [
           "VERIFICATION DIVISION.";
           "BLASTER SECTION.";
           "THEOREM BAD-THEOREM.";
           "   ASSUME VALID CHAIN CONTEXT.";
           "   IF SCRIPT ACCEPTS THEN TRANSACTION SIGNED BY BENEFICIARY-PKH.";
           "END-THEOREM.";
           "";
         ]))
  in
  assert_parse_fails bad

let test_theorem_does_not_change_uplc _ =
  let without = parse (base_contract "") |> compile_to_uplc in
  let with_theorem = parse (base_contract spending_theorem) |> compile_to_uplc in
  assert_equal without with_theorem

let suite =
  "Blaster theorem annotations" >::: [
    "parse_spending_theorem" >:: test_parse_spending_theorem;
    "parse_minting_theorem_after_procedure" >::
      test_parse_minting_theorem_after_procedure;
    "bad_assumption_rejected" >:: test_bad_assumption_rejected;
    "theorem_does_not_change_uplc" >:: test_theorem_does_not_change_uplc;
  ]

let () = run_test_tt_main suite
