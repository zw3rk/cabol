open Cabol_parser

(* Demonstrate enhanced error reporting with column ranges *)
let () =
  (* Example 1: Single column error *)
  Printf.printf "\n=== Example 1: Single Column Error ===\n\n";
  let _err1 = Error_report_enhanced.{
    filename = "example.cabol";
    line = 15;
    column = 20;
    column_end = None;
    message = "Undefined variable 'X'";
  } in
  
  (* Mock source line *)
  let source1 = "        MOVE X TO RESULT." in
  Printf.printf "Source line:\n%s\n\n" source1;
  Printf.printf "Error output:\n";
  Printf.printf "example.cabol:15:20: Undefined variable 'X'\n\n";
  Printf.printf "  15 | %s\n" source1;
  Printf.printf "     |                    ^\n\n";
  
  (* Example 2: Column range error *)
  Printf.printf "=== Example 2: Column Range Error ===\n\n";
  let err2 = Error_report_enhanced.{
    filename = "example.cabol";
    line = 25;
    column = 10;
    column_end = Some 25;
    message = "Invalid identifier 'TOTAL-PRICE-VAR'";
  } in
  
  let source2 = "    MOVE TOTAL-PRICE-VAR TO DISPLAY-VALUE." in
  Printf.printf "Source line:\n%s\n\n" source2;
  Printf.printf "Error output:\n";
  Printf.printf "example.cabol:25:10-25: Invalid identifier 'TOTAL-PRICE-VAR'\n\n";
  Printf.printf "  25 | %s\n" source2;
  Printf.printf "     |          ~~~~~~~~~~~~~~~~\n\n";
  
  (* Example 3: Multi-token error *)
  Printf.printf "=== Example 3: Multi-Token Syntax Error ===\n\n";
  let _err3 = Error_report_enhanced.{
    filename = "contract.cabol";
    line = 42;
    column = 5;
    column_end = Some 35;
    message = "Invalid COMPUTE statement syntax";
  } in
  
  let source3 = "    COMPUTE TOTAL = PRICE * QTY +." in
  Printf.printf "Source line:\n%s\n\n" source3;
  Printf.printf "Error output:\n";
  Printf.printf "contract.cabol:42:5-35: Invalid COMPUTE statement syntax\n\n";
  Printf.printf "  42 | %s\n" source3;
  Printf.printf "     |     ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~\n";
  Printf.printf "     |     Expected: expression after '+'\n\n";

  (* Example 4: Show actual error report output *)
  Printf.printf "=== Example 4: Actual Error Report Output ===\n\n";
  let output = Error_report_enhanced.format_error_with_context err2 in
  Printf.printf "%s\n" output