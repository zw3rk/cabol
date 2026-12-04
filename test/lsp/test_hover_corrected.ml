(* Test that corrected example files work with LSP hover functionality *)

open Cabol_lsp.Lsp_utils
open Lsp.Types

(* Test content with all corrections applied *)
let test_content = {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. TEST-HOVER.
       
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WS-TOTAL PIC 9(10) VALUE 0.
       
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 PAYMENT-TRANSACTION.
          10 TX-INFO.
             15 SIGNATORIES OCCURS 10 TIMES.
                20 SIGNATORY PIC X(56).
       05 PAYMENT-REDEEMER.
          10 PAYMENT PIC 9(10).
       05 SCRIPT-INFO.
       10 PAYMENT-DATUM.
          15 PRICE PIC 9(10).
          15 TAX-RATE PIC 9(5).
       
       PROCEDURE DIVISION.
       VALIDATE.
           COMPUTE WS-TOTAL = PRICE + (PRICE * TAX-RATE / 100).
           
           IF PAYMENT < WS-TOTAL
              REJECT BECAUSE "Insufficient payment"
           END-IF.
           
           VALIDATE SIGNATURE OF SIGNATORY(1).
           
           GO-BACK.
       
       END CONTRACT TEST-HOVER.
|}

let test_corrected_content () =
  Printf.printf "\nTesting corrected CABOL content parsing and symbol extraction:\n";
  match Cabol_parser.Parse.parse_string ~filename:"test.cabol" test_content with
  | Error err ->
      Printf.printf "✗ Parse error: %s\n" (Cabol_parser.Parse.format_error err);
      false
  | Ok prog ->
      let symbols = extract_symbols prog in
      Printf.printf "✓ Successfully parsed corrected content\n";
      Printf.printf "✓ Extracted %d symbols\n" (List.length symbols);
      
      (* Check for expected symbols *)
      let expected_symbols = [
        "TEST-HOVER";
        "WS-TOTAL";
        "PAYMENT-DATUM";
        "PRICE";
        "TAX-RATE";
        "PAYMENT-REDEEMER";
        "PAYMENT";
        "PAYMENT-TRANSACTION";
        "TX-INFO";
        "SIGNATORIES";
        "SIGNATORY";
        "VALIDATE";
      ] in
      
      let found_symbols = List.map (fun sym -> sym.Cabol_lsp.Lsp_types.name) symbols in
      let missing = List.filter (fun expected -> 
        not (List.mem expected found_symbols)
      ) expected_symbols in
      
      if missing = [] then
        (Printf.printf "✓ All expected symbols found\n"; true)
      else
        (Printf.printf "✗ Missing symbols: %s\n" (String.concat ", " missing); false)

let test_corrected_example_files () =
  Printf.printf "\nTesting corrected example files:\n";
  let example_files = [
    ("examples/aiken/hello_world.cabol", ["HELLO-WORLD"; "HELLO-DATUM"; "OWNER"; "HELLO-REDEEMER"; "MESSAGE"; "VALIDATE-HELLO"]);
    ("examples/aiken/vesting.cabol", ["AIKEN-VESTING"; "VESTING-DATUM"; "BENEFICIARY"; "DEADLINE"; "VALIDATE-VESTING"]);
    ("examples/pluts/hello_pluts.cabol", ["HELLO-PLUTS"; "HELLO-DATUM"; "OWNER"; "HELLO-REDEEMER"; "MESSAGE"; "VALIDATE-HELLO"]);
  ] in
  
  let test_file (filename, expected_symbols) =
    if Sys.file_exists filename then
      let ic = open_in filename in
      let content = really_input_string ic (in_channel_length ic) in
      close_in ic;
      
      match Cabol_parser.Parse.parse_string ~filename content with
      | Error err ->
          Printf.printf "✗ %s: Parse error: %s\n" filename (Cabol_parser.Parse.format_error err);
          false
      | Ok prog ->
          let symbols = extract_symbols prog in
          let symbol_names = List.map (fun sym -> sym.Cabol_lsp.Lsp_types.name) symbols in
          
          let missing = List.filter (fun expected -> 
            not (List.exists (fun name -> name = expected) symbol_names)
          ) expected_symbols in
          
          if missing = [] then
            (Printf.printf "✓ %s: All key symbols found (%d total)\n" filename (List.length symbols); true)
          else
            (Printf.printf "✗ %s: Missing symbols: %s\n" filename (String.concat ", " missing); false)
    else
      (Printf.printf "⚠ %s: File not found (skipping)\n" filename; true)
  in
  
  List.for_all test_file example_files

let test_hover_positions () =
  Printf.printf "\nTesting hover position handling:\n";
  match Cabol_parser.Parse.parse_string ~filename:"test.cabol" test_content with
  | Error _ -> false
  | Ok prog ->
      (* Test finding identifiers at various positions *)
      let test_positions = [
        (Position.create ~line:24 ~character:7, "VALIDATE entry point");
        (Position.create ~line:15 ~character:11, "PRICE field");
        (Position.create ~line:25 ~character:20, "WS-TOTAL variable");
      ] in
      
      let results = List.map (fun (pos, desc) ->
        match find_identifier_at_pos prog pos with
        | Some (name, _loc) ->
            Printf.printf "✓ Found identifier '%s' for %s\n" name desc;
            true
        | None ->
            Printf.printf "✗ No identifier found for %s\n" desc;
            false
      ) test_positions in
      
      List.for_all (fun x -> x) results

let () =
  Printf.printf "\nVerifying hover functionality with corrected CABOL files\n";
  Printf.printf "======================================================\n";
  
  let test1 = test_corrected_content () in
  let test2 = test_corrected_example_files () in
  let test3 = test_hover_positions () in
  
  let all_passed = test1 && test2 && test3 in
  
  if all_passed then
    Printf.printf "\n✓ All tests passed! Hover functionality verified with corrected files.\n"
  else
    Printf.printf "\n✗ Some tests failed. Further investigation needed.\n";
    
  exit (if all_passed then 0 else 1)