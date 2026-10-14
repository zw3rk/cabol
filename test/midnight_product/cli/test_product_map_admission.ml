open OUnit2

(* M6 admission bypass tests (DESIGN stage, fail-closed).
   Every public map shape must refuse at admission with MIDNIGHT-PRODUCT-INPUT
   (exit 2) before tool/key generation, with CABOL_MIDNIGHT_MAP_READS unset
   AND set: the opt-in enables no public map execution before N2/N3 evidence.
   The scalar board control must keep passing with statuses distinct.
   Dune registration is controller-owned; proposed stanza is in the lane
   report. Mirrors test_product_source.ml conventions. *)

let board_source = Sys.getenv "CABOL_BOARD_SOURCE"
let map_flag = "CABOL_MIDNIGHT_MAP_READS"

let with_map_flag value action =
  let previous = Sys.getenv_opt map_flag in
  Unix.putenv map_flag value;
  Fun.protect
    ~finally:(fun () ->
      match previous with
      | Some v -> Unix.putenv map_flag v
      | None -> Unix.putenv map_flag "")
    action

let write_temp contents =
  let path = Filename.temp_file "cabol map admission " ".cabol" in
  let ch = open_out_bin path in
  Fun.protect
    ~finally:(fun () -> close_out_noerr ch)
    (fun () -> output_string ch contents);
  path

let check_contents contents =
  let path = write_temp contents in
  Fun.protect
    ~finally:(fun () -> Sys.remove path)
    (fun () -> Midnight_product_commands.check_source ~copy_dirs:[] path)

let read_file path =
  let ch = open_in_bin path in
  Fun.protect
    ~finally:(fun () -> close_in_noerr ch)
    (fun () -> really_input_string ch (in_channel_length ch))

(* Shapes mirror test/golden/midnight/map_{insert_abi,read_js,data_insert}. *)
let map_insert_only = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. MAP-INSERT-ABI.
ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.
DATA DIVISION.
LEDGER-STORAGE SECTION.
01  BALANCES MAP-OF BYTESTRING TO INTEGER.
LINKAGE SECTION.
01  RUN-INPUTS.
    05  ACCOUNT-KEY OCTET-VECTOR LENGTH 32.
    05  NEW-BALANCE PIC 9.
PROCEDURE DIVISION.
ENTRY-POINT UPDATE-BALANCE USING ACCOUNT-KEY NEW-BALANCE.
    MOVE NEW-BALANCE TO BALANCES(ACCOUNT-KEY) WITH DISCLOSURE.
    EXIT-CIRCUIT.
END CONTRACT MAP-INSERT-ABI.
|}

let map_insert_read = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. MAP-READ-JS.
ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.
DATA DIVISION.
LEDGER-STORAGE SECTION.
01  BALANCES MAP-OF BYTESTRING TO INTEGER.
LINKAGE SECTION.
01  RUN-INPUTS.
    05  ACCOUNT-KEY OCTET-VECTOR LENGTH 32.
    05  NEW-BALANCE PIC 9.
PROCEDURE DIVISION.
ENTRY-POINT INSERT-AND-READ USING ACCOUNT-KEY NEW-BALANCE.
    MOVE NEW-BALANCE TO BALANCES(ACCOUNT-KEY) WITH DISCLOSURE.
    GOBACK RETURNING BALANCES(ACCOUNT-KEY).
ENTRY-POINT READ-BALANCE USING ACCOUNT-KEY.
    GOBACK RETURNING BALANCES(ACCOUNT-KEY).
END CONTRACT MAP-READ-JS.
|}

let map_read_only = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. MAP-READ-ONLY.
ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.
DATA DIVISION.
LEDGER-STORAGE SECTION.
01  BALANCES MAP-OF BYTESTRING TO INTEGER.
LINKAGE SECTION.
01  RUN-INPUTS.
    05  ACCOUNT-KEY OCTET-VECTOR LENGTH 32.
PROCEDURE DIVISION.
ENTRY-POINT READ-BALANCE USING ACCOUNT-KEY.
    GOBACK RETURNING BALANCES(ACCOUNT-KEY).
END CONTRACT MAP-READ-ONLY.
|}

let map_raw_data = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. MAP-DATA-INSERT.
ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.
DATA DIVISION.
LEDGER-STORAGE SECTION.
01  REGISTRY MAP-OF BYTESTRING TO DATA.
LINKAGE SECTION.
01  RUN-INPUTS.
    05  PAYLOAD USAGE DATA.
    05  ACCOUNT-KEY OCTET-VECTOR LENGTH 32.
PROCEDURE DIVISION.
ENTRY-POINT UPDATE-REGISTRY USING PAYLOAD ACCOUNT-KEY.
    MOVE PAYLOAD TO REGISTRY(ACCOUNT-KEY) WITH DISCLOSURE.
    EXIT-CIRCUIT.
END CONTRACT MAP-DATA-INSERT.
|}

let assert_refused contents =
  match check_contents contents with
  | Error e ->
      assert_equal ~msg:"map admission must refuse with exit 2" 2 e.exit_code;
      assert_equal ~msg:"map admission code" "MIDNIGHT-PRODUCT-INPUT" e.code
  | Ok _ -> assert_failure "map source admitted before N2/N3 qualification"

let assert_scalar_control () =
  match
    Midnight_product_commands.check_source ~copy_dirs:[] board_source
  with
  | Error _ -> assert_failure "scalar board control rejected"
  | Ok report ->
      let open Yojson.Safe.Util in
      assert_equal (`String "source") (member "kind" report);
      assert_equal (`Bool false) (member "compileSucceeded" report);
      assert_equal (`Bool false) (member "artifactReady" report);
      assert_equal (`Bool false) (member "deploymentReady" report);
      assert_equal (`String "not-requested") (member "proofVerified" report);
      assert_equal (`String "not-requested") (member "chainOutcome" report)

let parse source =
  match Cabol_parser.Parse.parse_string ~filename:"map-admission.cabol" source with
  | Ok program -> program
  | Error error -> assert_failure (Cabol_parser.Parse.format_error error)

let lowering_errors (ir : Cabol_midnight.Midnight_ir.t) =
  List.filter
    (fun (d : Cabol_midnight.Midnight_ir.diagnostic) ->
      d.severity = Cabol_midnight.Midnight_ir.Error)
    ir.Cabol_midnight.Midnight_ir.diagnostics

let tests =
  "Midnight map admission bypass" >::: [
    "scalar control passes with flag off and on" >:: (fun _ ->
        List.iter
          (fun value -> with_map_flag value assert_scalar_control)
          [ ""; "1" ]);
    "insert-only map refuses with flag off and on" >:: (fun _ ->
        List.iter
          (fun value -> with_map_flag value (fun () -> assert_refused map_insert_only))
          [ ""; "1" ]);
    "insert-read map refuses with flag off and on" >:: (fun _ ->
        List.iter
          (fun value -> with_map_flag value (fun () -> assert_refused map_insert_read))
          [ ""; "1" ]);
    "read-only map refuses with flag off and on" >:: (fun _ ->
        List.iter
          (fun value -> with_map_flag value (fun () -> assert_refused map_read_only))
          [ ""; "1" ]);
    "raw-data map refuses with flag off and on" >:: (fun _ ->
        List.iter
          (fun value -> with_map_flag value (fun () -> assert_refused map_raw_data))
          [ ""; "1" ]);
    "non-canonical flag values stay fail-closed" >:: (fun _ ->
        List.iter
          (fun value -> with_map_flag value (fun () -> assert_refused map_insert_only))
          [ "0"; "yes"; "2"; "true" ]);
    "internal IR seam refuses maps with flag on" >:: (fun _ ->
        with_map_flag "1" (fun () ->
            let ir =
              Cabol_midnight.Midnight_ir.lower_program (parse map_insert_only)
            in
            assert_equal ~msg:"map fixture must reach internal admission" []
              (List.map (fun (d : Cabol_midnight.Midnight_ir.diagnostic) -> d.code)
                 (lowering_errors ir));
              match Cabol_midnight.Product_service.prepare_legacy ir with
              | Ok _ -> assert_failure "map IR admitted before N2/N3 qualification"
              | Error diags ->
                  assert_bool "empty refusal" (diags <> []);
                  List.iter
                    (fun (d : Cabol_midnight.Checked_input.diagnostic) ->
                      assert_bool
                        ("unexpected admission code " ^ d.code)
                        (List.mem d.code
                           [ "MIDNIGHT-PRODUCT-INPUT";
                             "MIDNIGHT-SOURCE-UNSUPPORTED" ]))
                    diags));
    "stale conflicting ABI/exec metadata refuses with flag on" >:: (fun _ ->
        with_map_flag "1" (fun () ->
            let program = parse (read_file board_source) in
            let ir = Cabol_midnight.Midnight_ir.lower_program program in
            assert_equal ~msg:"scalar fixture must lower cleanly" []
              (List.map
                 (fun (d : Cabol_midnight.Midnight_ir.diagnostic) -> d.code)
                 (lowering_errors ir));
            let abi =
              Yojson.Safe.from_string (Cabol_midnight.Backend.product_abi ir)
            and exec = Cabol_midnight.Exec_ir_emit.to_yojson ir in
            let stale_exec =
              match exec with
              | `Assoc fields ->
                  `Assoc
                    (List.map
                       (fun (k, v) ->
                         if k = "contract" then (k, `String "STALE-CONTRACT")
                         else (k, v))
                       fields)
              | _ -> assert_failure "scalar exec is not an object"
            in
            (match
               Cabol_midnight.Direct_executor_template.validate ~abi
                 ~exec:stale_exec
             with
            | Ok _ -> assert_failure "conflicting metadata admitted"
            | Error _ -> ())));
  ]

let () = run_test_tt_main tests
