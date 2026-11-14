open OUnit2

module A = Cabol_adabasic

let cli_path =
  match Sys.getenv_opt "ADABASIC_A5_CLI" with
  | Some path -> path
  | None -> Filename.concat (Sys.getcwd ()) "_build/default/src/adabasic/adabasic_main.exe"

let fc01_source = {|CONTRACT Fc01Vesting
TARGET Cardano.PlutusV3
TYPE Signers AS LIST OF PaymentKeyHash MAX 8
VALIDATOR Claim SPENDING
PARAMETER TxSigners AS Signers
PARAMETER Beneficiary AS PaymentKeyHash
PARAMETER TxValidityLower AS PosixTime
PARAMETER Deadline AS PosixTime
REQUIRE SIGNER_PRESENT(TxSigners, Beneficiary)
REQUIRE VALIDITY_STARTS_AT_OR_AFTER(TxValidityLower, Deadline)
ACCEPT
END VALIDATOR
END CONTRACT|}

let fc01_golden = {|CONTRACT Fc01Vesting [at fc01.abas:1:1]
  TARGET Cardano.PlutusV3
  TYPE Signers AS LIST OF PAYMENTKEYHASH MAX 8 [at fc01.abas:3:1]
  VALIDATOR Claim SPENDING [at fc01.abas:4:1]
    PARAMETER TxSigners AS Signers [at fc01.abas:5:1]
    PARAMETER Beneficiary AS PAYMENTKEYHASH [at fc01.abas:6:1]
    PARAMETER TxValidityLower AS POSIXTIME [at fc01.abas:7:1]
    PARAMETER Deadline AS POSIXTIME [at fc01.abas:8:1]
    [statement 0] REQUIRE SIGNER_PRESENT(TxSigners, Beneficiary) [at fc01.abas:9:1]
    [statement 1] REQUIRE VALIDITY_STARTS_AT_OR_AFTER(TxValidityLower, Deadline) [at fc01.abas:10:1]
    [statement 2] ACCEPT [at fc01.abas:11:1]
  END VALIDATOR
END CONTRACT
|}

let mixed_source = {|contract Mixed
TARGET cardano.plutusv3
type vals as list of integer max 2
function Add(left as integer, right as integer) as integer
return left + right
end function
validator v spending
parameter iTems as vals
parameter Flag as boolean
let Total = Add(1, 2)
if Flag then
require (Total = 3) and true
accept
else
reject "no"
end if
end validator
end contract|}

let mixed_golden = {|CONTRACT Mixed [at mixed.abas:1:1]
  TARGET Cardano.PlutusV3
  TYPE vals AS LIST OF INTEGER MAX 2 [at mixed.abas:3:1]
  FUNCTION Add(left AS INTEGER, right AS INTEGER) AS INTEGER [at mixed.abas:4:1]
    RETURN left + right [at mixed.abas:5:8]
  END FUNCTION
  VALIDATOR v SPENDING [at mixed.abas:7:1]
    PARAMETER iTems AS vals [at mixed.abas:8:1]
    PARAMETER Flag AS BOOLEAN [at mixed.abas:9:1]
    [statement 0] LET Total AS INTEGER = Add(1, 2) [at mixed.abas:10:1]
    [statement 1] IF Flag THEN [at mixed.abas:11:1]
      [statement 2] REQUIRE (Total = 3) AND TRUE [at mixed.abas:12:1]
      [statement 3] ACCEPT [at mixed.abas:13:1]
    ELSE
      [statement 4] REJECT "no" [at mixed.abas:15:1]
    END IF
  END VALIDATOR
END CONTRACT
|}

let branch_source = {|CONTRACT Branch
TARGET Cardano.PlutusV3
VALIDATOR Gate SPENDING
PARAMETER Flag AS Boolean
IF Flag THEN
ACCEPT
ELSE
REJECT "closed ""now"""
END IF
END VALIDATOR
END CONTRACT|}

let branch_golden = {|CONTRACT Branch [at branch.abas:1:1]
  TARGET Cardano.PlutusV3
  VALIDATOR Gate SPENDING [at branch.abas:3:1]
    PARAMETER Flag AS BOOLEAN [at branch.abas:4:1]
    [statement 0] IF Flag THEN [at branch.abas:5:1]
      [statement 1] ACCEPT [at branch.abas:6:1]
    ELSE
      [statement 2] REJECT "closed ""now""" [at branch.abas:8:1]
    END IF
  END VALIDATOR
END CONTRACT
|}

let control_source = {|CONTRACT Control
TARGET Cardano.PlutusV3
TYPE Values AS LIST OF Integer MAX 2
VALIDATOR Check SPENDING
PARAMETER Choice AS Integer
PARAMETER Items AS Values
SELECT CASE Choice
CASE 1
ACCEPT
CASE ELSE
REJECT "other"
END SELECT
END VALIDATOR
VALIDATOR Loop SPENDING
PARAMETER Items AS Values
FOR EACH Item IN Items
REQUIRE Item > 0
NEXT Item
ACCEPT
END VALIDATOR
END CONTRACT|}

let control_golden = {|CONTRACT Control [at control.abas:1:1]
  TARGET Cardano.PlutusV3
  TYPE Values AS LIST OF INTEGER MAX 2 [at control.abas:3:1]
  VALIDATOR Check SPENDING [at control.abas:4:1]
    PARAMETER Choice AS INTEGER [at control.abas:5:1]
    PARAMETER Items AS Values [at control.abas:6:1]
    [statement 0] SELECT CASE Choice [at control.abas:7:1]
    CASE 1 [at control.abas:8:1]
      [statement 1] ACCEPT [at control.abas:9:1]
    CASE ELSE
      [statement 2] REJECT "other" [at control.abas:11:1]
    END SELECT
  END VALIDATOR
  VALIDATOR Loop SPENDING [at control.abas:14:1]
    PARAMETER Items AS Values [at control.abas:15:1]
    [statement 0] FOR EACH Item IN Items [at control.abas:16:1]
      [statement 1] REQUIRE Item > 0 [at control.abas:17:1]
    NEXT Item
    [statement 2] ACCEPT [at control.abas:19:1]
  END VALIDATOR
END CONTRACT
|}

let reduction_source = {|CONTRACT RecoveryVault
TARGET Cardano.PlutusV3
VALIDATOR Claim SPENDING
PARAMETER Beneficiary AS PaymentKeyHash
PARAMETER Deadline AS PosixTime
PARAMETER MinimumPaid AS Lovelace
DIM Paid AS Lovelace
FOR EACH Output IN TRANSACTION OUTPUTS UP TO 8
  IF OUTPUT_PAID_TO(Output, Beneficiary) THEN
    SUM Output.Lovelace INTO Paid
  ELSE
    REQUIRE TRUE
  END IF
NEXT Output
REQUIRE TRANSACTION_SIGNED_BY(Beneficiary)
REQUIRE TRANSACTION_VALIDITY_STARTS_AT_OR_AFTER(Deadline)
REQUIRE Paid >= MinimumPaid
ACCEPT
END VALIDATOR
END CONTRACT|}

let reduction_golden = {|CONTRACT RecoveryVault [at reduction.abas:1:1]
  TARGET Cardano.PlutusV3
  VALIDATOR Claim SPENDING [at reduction.abas:3:1]
    PARAMETER Beneficiary AS PAYMENTKEYHASH [at reduction.abas:4:1]
    PARAMETER Deadline AS POSIXTIME [at reduction.abas:5:1]
    PARAMETER MinimumPaid AS LOVELACE [at reduction.abas:6:1]
    [statement 0] DIM Paid AS LOVELACE [at reduction.abas:7:1]
    [statement 1] FOR EACH Output IN TRANSACTION OUTPUTS UP TO 8 [at reduction.abas:8:1]
      REM CHECKED OUTPUT Output AS TXOUTPUT [at reduction.abas:8:10]
      REM CHECKED BOUND 8 [at reduction.abas:8:46]
      IF OUTPUT_PAID_TO(Output, Beneficiary) THEN [at reduction.abas:9:6]
        REM CHECKED CONTRIBUTION Output.Lovelace [at reduction.abas:10:9]
        SUM Output.Lovelace INTO Paid [at reduction.abas:10:5]
        REM CHECKED ACCUMULATOR Paid AS LOVELACE [at reduction.abas:7:1]
        REM CHECKED ACCUMULATOR USE Paid [at reduction.abas:10:30]
      END IF
    NEXT Output
    [statement 2] REQUIRE TRANSACTION_SIGNED_BY(Beneficiary) [at reduction.abas:15:1]
    [statement 3] REQUIRE TRANSACTION_VALIDITY_STARTS_AT_OR_AFTER(Deadline) [at reduction.abas:16:1]
    [statement 4] REQUIRE Paid >= MinimumPaid [at reduction.abas:17:1]
    [statement 5] ACCEPT [at reduction.abas:18:1]
  END VALIDATOR
END CONTRACT
|}

let expression_source = {|CONTRACT Expressions
TARGET Cardano.PlutusV3
TYPE Status AS ENUM (Open, Closed)
TYPE Account AS RECORD
Count AS Integer
END TYPE
FUNCTION Read(value AS Account, amount AS Integer) AS Integer
RETURN -(value.Count) + amount
END FUNCTION
VALIDATOR V SPENDING
PARAMETER Value AS Account
PARAMETER StatusValue AS Status
PARAMETER Number AS Integer
LET Chosen = Open
LET Total = ((Number * 2) / 2) + 3 - 1
REQUIRE Total = Number
REQUIRE Total <> 0
REQUIRE Number < Total
REQUIRE Number <= Total
REQUIRE Total > Number
REQUIRE Total >= Number
REQUIRE TRUE AND FALSE
REQUIRE TRUE OR FALSE
LET ReadBack = Read(Value, Number)
IF StatusValue = Open THEN
ACCEPT
ELSE
REJECT "closed"
END IF
END VALIDATOR
END CONTRACT|}

let expression_golden = {|CONTRACT Expressions [at expressions.abas:1:1]
  TARGET Cardano.PlutusV3
  TYPE Status AS ENUM (Open, Closed) [at expressions.abas:3:1]
  TYPE Account AS RECORD [at expressions.abas:4:1]
    Count AS INTEGER [at expressions.abas:5:1]
  END TYPE
  FUNCTION Read(value AS Account, amount AS INTEGER) AS INTEGER [at expressions.abas:7:1]
    RETURN -(value.Count) + amount [at expressions.abas:8:8]
  END FUNCTION
  VALIDATOR V SPENDING [at expressions.abas:10:1]
    PARAMETER Value AS Account [at expressions.abas:11:1]
    PARAMETER StatusValue AS Status [at expressions.abas:12:1]
    PARAMETER Number AS INTEGER [at expressions.abas:13:1]
    [statement 0] LET Chosen AS Status = Open [at expressions.abas:14:1]
    [statement 1] LET Total AS INTEGER = ((Number * 2) / 2) + 3 - 1 [at expressions.abas:15:1]
    [statement 2] REQUIRE Total = Number [at expressions.abas:16:1]
    [statement 3] REQUIRE Total <> 0 [at expressions.abas:17:1]
    [statement 4] REQUIRE Number < Total [at expressions.abas:18:1]
    [statement 5] REQUIRE Number <= Total [at expressions.abas:19:1]
    [statement 6] REQUIRE Total > Number [at expressions.abas:20:1]
    [statement 7] REQUIRE Total >= Number [at expressions.abas:21:1]
    [statement 8] REQUIRE TRUE AND FALSE [at expressions.abas:22:1]
    [statement 9] REQUIRE TRUE OR FALSE [at expressions.abas:23:1]
    [statement 10] LET ReadBack AS INTEGER = Read(Value, Number) [at expressions.abas:24:1]
    [statement 11] IF StatusValue = Open THEN [at expressions.abas:25:1]
      [statement 12] ACCEPT [at expressions.abas:26:1]
    ELSE
      [statement 13] REJECT "closed" [at expressions.abas:28:1]
    END IF
  END VALIDATOR
END CONTRACT
|}

let statement_source = {|CONTRACT Statements
TARGET Cardano.PlutusV3
VALIDATOR V
SPENDING CONTEXT Ctx
DIM X AS Integer
CONST C = 1
LET L = C
X = L
IF X = C THEN
ACCEPT
ELSE
REJECT "no"
END IF
END VALIDATOR
END CONTRACT|}

let statement_golden = {|CONTRACT Statements [at statements.abas:1:1]
  TARGET Cardano.PlutusV3
  VALIDATOR V SPENDING [at statements.abas:3:1]
    CONTEXT Ctx AS SCRIPTCONTEXT [at statements.abas:3:1]
    [statement 0] DIM X AS INTEGER [at statements.abas:5:1]
    [statement 1] CONST C AS INTEGER = 1 [at statements.abas:6:1]
    [statement 2] LET L AS INTEGER = C [at statements.abas:7:1]
    [statement 3] X = L [at statements.abas:8:1]
    [statement 4] IF X = C THEN [at statements.abas:9:1]
      [statement 5] ACCEPT [at statements.abas:10:1]
    ELSE
      [statement 6] REJECT "no" [at statements.abas:12:1]
    END IF
  END VALIDATOR
END CONTRACT
|}

let read_all channel =
  let buffer = Buffer.create 256 in
  (try
     while true do
       Buffer.add_string buffer (input_line channel);
       Buffer.add_char buffer '\n'
     done
   with End_of_file -> ());
  Buffer.contents buffer

let run_cli args =
  let command =
    String.concat " " (List.map Filename.quote (cli_path :: args)) ^ " 2>&1"
  in
  let channel = Unix.open_process_in command in
  let output = read_all channel in
  let status = Unix.close_process_in channel in
  let code = match status with Unix.WEXITED value -> value | _ -> -1 in
  code, output

let write_source source =
  let path = Filename.temp_file "adabasic-a5-" ".abas" in
  let channel = open_out_bin path in
  output_string channel source;
  close_out channel;
  path

let with_source source f =
  let path = write_source source in
  Fun.protect ~finally:(fun () -> try Sys.remove path with Sys_error _ -> ())
    (fun () -> f path)

let checked_explanation ~filename source =
  match A.Basic_core_explain.explain_source ~filename source with
  | Ok output -> output
  | Error error -> assert_failure (A.Syntax.error_to_string error)

let assert_single_newline output =
  assert_bool "explanation is non-empty" (String.length output > 0);
  assert_equal '\n' output.[String.length output - 1];
  assert_bool "explanation has exactly one terminal newline"
    (String.length output < 2
     || output.[String.length output - 2] <> '\n')

let contains text needle =
  let limit = String.length text - String.length needle in
  let rec loop index =
    if index > limit then false
    else if String.sub text index (String.length needle) = needle then true
    else loop (index + 1)
  in
  limit >= 0 && loop 0

let test_fc01_direct_and_cli _ =
  assert_equal fc01_golden
    (checked_explanation ~filename:"fc01.abas" fc01_source);
  with_source fc01_source (fun path ->
      let expected = checked_explanation ~filename:path fc01_source in
      let code, actual = run_cli [ "explain"; path ] in
      assert_equal ~msg:actual 0 code;
      assert_equal expected actual;
      assert_single_newline actual)

let test_case_insensitive_and_identity _ =
  assert_equal mixed_golden
    (checked_explanation ~filename:"mixed.abas" mixed_source);
  let duplicate = {|CONTRACT P
TARGET Cardano.PlutusV3
TYPE Value AS ENUM (A)
TYPE value AS ENUM (B)
VALIDATOR V SPENDING
ACCEPT
END VALIDATOR
END CONTRACT|} in
  with_source duplicate (fun path ->
      let code, output = run_cli [ "explain"; path ] in
      assert_equal ~msg:output 1 code;
      assert_equal
        (path ^ ":4:6: [ABAS-E2213] duplicate or case-folded type name \"value\"\n")
        output)

let test_branch_tree _ =
  assert_equal branch_golden
    (checked_explanation ~filename:"branch.abas" branch_source)

let test_checked_select_for_and_reduction _ =
  assert_equal control_golden
    (checked_explanation ~filename:"control.abas" control_source);
  assert_equal reduction_golden
    (checked_explanation ~filename:"reduction.abas" reduction_source)

let test_expression_forms _ =
  assert_equal expression_golden
    (checked_explanation ~filename:"expressions.abas" expression_source)

let test_statement_forms _ =
  assert_equal statement_golden
    (checked_explanation ~filename:"statements.abas" statement_source)

let test_manual_core_seam _ =
  (* The surface always normalizes a live TRANSACTION OUTPUTS loop to the
     checked Reduce_transaction_outputs node.  This small manually constructed
     checked-Core case covers the renderer's remaining direct Transaction_outputs
     and Positive expression constructors without pretending they are produced
     by the ordinary surface checker. *)
  let position = { A.Syntax.filename = "manual.abas"; line = 1; column = 1 } in
  let span = { A.Syntax.start = position; stop = position } in
  let integer =
    { A.Basic_core.node = A.Basic_core.Int (Z.of_int 1);
      typ = A.Basic_core.Integer; span }
  in
  let positive =
    { A.Basic_core.node = A.Basic_core.Unary (A.Basic_core.Positive, integer);
      typ = A.Basic_core.Integer; span }
  in
  let output_binding =
    { A.Basic_core.declared_name = "Output"; typ = A.Basic_core.TxOutput;
      kind = A.Basic_core.Loop_variable; span }
  in
  let iterable =
    { A.Basic_core.node =
        A.Basic_core.Transaction_outputs
          { max_outputs = Some (Z.of_int 4); bound_span = span };
      typ = A.Basic_core.List
               ({ A.Basic_core.name = "TransactionOutputs"; span },
                A.Basic_core.TxOutput, Z.of_int 4);
      span }
  in
  let validator =
    { A.Basic_core.name = "V"; purpose = Some A.Basic_core.Spending;
      parameters = []; context = None;
      body =
        [ { A.Basic_core.id = 0; span;
            node = A.Basic_core.Bind
              ({ declared_name = "Value"; typ = A.Basic_core.Integer;
                 kind = A.Basic_core.Let; span }, positive) };
          { A.Basic_core.id = 1; span;
            node = A.Basic_core.For_each (output_binding, iterable, []) } ];
      span }
  in
  let contract =
    { A.Basic_core.name = "Manual"; target = A.Basic_core.PlutusV3;
      type_declarations = []; functions = []; validators = [ validator ]; span }
  in
  let output = A.Basic_core_explain.render contract in
  assert_equal
    {|CONTRACT Manual [at manual.abas:1:1]
  TARGET Cardano.PlutusV3
  VALIDATOR V SPENDING [at manual.abas:1:1]
    [statement 0] LET Value AS INTEGER = +1 [at manual.abas:1:1]
    [statement 1] FOR EACH Output IN TRANSACTION OUTPUTS UP TO 4 [at manual.abas:1:1]
    NEXT Output
  END VALIDATOR
END CONTRACT
|}
    output

let test_exact_canonical_diagnostics _ =
  let malformed = {|CONTRACT Broken
TARGET Cardano.PlutusV3
VALIDATOR V SPENDING
ACCEPT|} in
  let nominal = {|CONTRACT Broken
TARGET Cardano.PlutusV3
VALIDATOR V SPENDING
PARAMETER X AS Missing
ACCEPT
END VALIDATOR
END CONTRACT|} in
  let missing_terminal = {|CONTRACT Broken
TARGET Cardano.PlutusV3
VALIDATOR V SPENDING
REQUIRE TRUE
END VALIDATOR
END CONTRACT|} in
  with_source malformed (fun path ->
      let code, output = run_cli [ "explain"; path ] in
      assert_equal ~msg:output 1 code;
      assert_equal
        (path ^ ":4:1: [ABAS-E2101] VALIDATOR requires END VALIDATOR\n") output);
  with_source nominal (fun path ->
      let code, output = run_cli [ "explain"; path ] in
      assert_equal ~msg:output 1 code;
      assert_equal
        (path ^ ":4:16: [ABAS-E2201] unknown type \"Missing\"\n") output);
  with_source missing_terminal (fun path ->
      let code, output = run_cli [ "explain"; path ] in
      assert_equal ~msg:output 1 code;
      assert_equal
        (path ^ ":3:1: [ABAS-E2211] validator \"V\" must terminate on every path\n")
        output;
      assert_bool "canonical diagnostic is not the legacy PROGRAM diagnostic"
        (not (contains output "program must start with PROGRAM")))

let test_determinism _ =
  let direct = checked_explanation ~filename:"fc01.abas" fc01_source in
  assert_equal direct (checked_explanation ~filename:"fc01.abas" fc01_source);
  with_source fc01_source (fun path ->
      let first_code, first = run_cli [ "explain"; path ] in
      let second_code, second = run_cli [ "explain"; path ] in
      assert_equal 0 first_code;
      assert_equal 0 second_code;
      assert_equal first second)

let test_legacy_freeze _ =
  let legacy = "PROGRAM TeachVest\nDIM x AS INT = 5\nREQUIRE x > 0\nACCEPT\n" in
  with_source legacy (fun path ->
      let code, output = run_cli [ "explain"; path ] in
      assert_equal ~msg:output 1 code;
      assert_bool "legacy explain retired"
        (contains output "ABAS-CLI-LEGACY-RETIRE"));
  with_source "PROGRAM\n" (fun path ->
      let code, output = run_cli [ "explain"; path ] in
      assert_equal 1 code;
      assert_bool "legacy explain retired"
        (contains output "ABAS-CLI-LEGACY-RETIRE"))

let suite =
  "a5-checked-explain" >::: [
    "fc01-direct-and-cli" >:: test_fc01_direct_and_cli;
    "case-insensitive-and-identity" >:: test_case_insensitive_and_identity;
    "branch-tree" >:: test_branch_tree;
    "checked-select-for-and-reduction" >:: test_checked_select_for_and_reduction;
    "expression-forms" >:: test_expression_forms;
    "statement-forms" >:: test_statement_forms;
    "manual-core-seam" >:: test_manual_core_seam;
    "exact-canonical-diagnostics" >:: test_exact_canonical_diagnostics;
    "determinism" >:: test_determinism;
    "legacy-freeze" >:: test_legacy_freeze;
  ]

let () = run_test_tt_main suite
