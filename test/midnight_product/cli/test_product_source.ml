open OUnit2
let source = Sys.getenv "CABOL_BOARD_SOURCE"
let merge_source ~cross ~ledger = Printf.sprintf {|
IDENTIFICATION DIVISION.
CONTRACT-ID. EVALUATE-CROSS-TARGET-WORKING-MERGE.
ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
COMPILER-TARGET. MIDNIGHT-ZKIR-V1.
DATA DIVISION.
WORKING-STORAGE SECTION.
01 RESULT-A PIC 9 VALUE 0.
01 RESULT-B PIC 9 VALUE 0.
%s
LINKAGE SECTION.
01 RUN-INPUTS.
    05 MODE-IN PIC 9.
    05 THEN-VALUE PIC 9.
    05 ELSE-VALUE PIC 9.
PROCEDURE DIVISION.
ENTRY-POINT RUN USING MODE-IN THEN-VALUE ELSE-VALUE.
    EVALUATE MODE-IN
        WHEN 1
            MOVE %s TO RESULT-A
            MOVE THEN-VALUE TO RESULT-B
        WHEN OTHER
            MOVE ELSE-VALUE TO RESULT-A
            MOVE %s TO RESULT-B
    END-EVALUATE.
    %s
END CONTRACT EVALUATE-CROSS-TARGET-WORKING-MERGE.
|} (if ledger then "LEDGER-STORAGE SECTION.\n01 COUNTER PIC 9 VALUE 0." else "")
  (if cross then "RESULT-B" else "THEN-VALUE")
  (if cross then "RESULT-A" else "ELSE-VALUE")
  (if ledger then "MOVE RESULT-A TO COUNTER WITH DISCLOSURE.\n    EXIT-CIRCUIT."
   else "GOBACK RETURNING RESULT-A.")
let check_generated contents =
  let path = Filename.temp_file "cabol source merge " ".cabol" in
  let ch = open_out path in output_string ch contents; close_out ch;
  Fun.protect ~finally:(fun () -> Sys.remove path) (fun () ->
    Midnight_product_commands.check_source ~copy_dirs:[] path)
let checked_class contents = match check_generated contents with
  | Ok report -> Yojson.Safe.Util.(report |> member "circuits" |> to_list |> List.hd |> member "class")
  | Error _ -> assert_failure "supported source rejected"
let tests = "Midnight offline source checks" >::: [
  "board checks without tools or providers" >:: (fun _ ->
    match Midnight_product_commands.check_source ~copy_dirs:[] source with
    | Ok report ->
        let open Yojson.Safe.Util in
        assert_equal (`String "source") (member "kind" report);
        assert_equal (`String "not-requested") (member "proofVerified" report);
        assert_equal (`Bool false) (member "artifactReady" report);
        assert_equal 2 (report |> member "circuits" |> to_list |> List.length)
    | Error _ -> assert_failure "valid board source rejected");
  "missing source is input failure" >:: (fun _ ->
    match Midnight_product_commands.check_source ~copy_dirs:[] "/missing source.cabol" with
    | Error e -> assert_equal 2 e.exit_code | Ok _ -> assert_failure "missing source accepted");
  "blocked native working-state merge is input failure" >:: (fun _ ->
    match check_generated (merge_source ~cross:true ~ledger:true) with
    | Error e -> assert_equal 2 e.exit_code
    | Ok _ -> assert_failure "source accepted without a complete native circuit candidate");
  "independent native working-state assignments are supported" >:: (fun _ ->
    assert_equal (`String "provable") (checked_class (merge_source ~cross:false ~ledger:true)));
  "pure working-state merge needs no native candidate" >:: (fun _ ->
    assert_equal (`String "pure") (checked_class (merge_source ~cross:true ~ledger:false)));
  "unsupported syntax rejected" >:: (fun _ ->
    let path = Filename.temp_file "cabol source " ".cabol" in
    let ch = open_out path in output_string ch "not valid source"; close_out ch;
    Fun.protect ~finally:(fun () -> Sys.remove path) (fun () ->
      match Midnight_product_commands.check_source ~copy_dirs:[] path with
      | Error e -> assert_equal 2 e.exit_code | Ok _ -> assert_failure "bad source accepted"))
]
let () = run_test_tt_main tests
