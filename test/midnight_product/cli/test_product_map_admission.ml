open OUnit2

(* N4 C1 narrow promotion: the enrolled Map<Bytes<32>, Uint<64>> subset
   admits present-read and insert-then-present-read circuits only with
   CABOL_MIDNIGHT_MAP_READS=1, before tooling/network work. Every other
   map shape still refuses with MIDNIGHT-PRODUCT-INPUT (exit 2), including
   with the flag set. Classification matches graph/operand identity, never
   source/circuit/wire names. Mirrors test_product_source.ml conventions. *)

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

(* C1 enrolled shape: one Map<Bytes<32>, Uint<64>> cell, scalar key/value
   inputs; insert_and_read is a disclosed insert then a present read of the
   same key returning the read result, read_balance is one present read. *)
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

(* Same graph, renamed contract/circuits/ledger: admission must follow
   operand identity, never fixture names. *)
let renamed_valid_graph = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. RENAMED-MAP-PROMOTION.
ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.
DATA DIVISION.
LEDGER-STORAGE SECTION.
01  VAULT MAP-OF BYTESTRING TO INTEGER.
LINKAGE SECTION.
01  RUN-INPUTS.
    05  WALLET-KEY OCTET-VECTOR LENGTH 32.
    05  CREDIT-AMOUNT PIC 9.
PROCEDURE DIVISION.
ENTRY-POINT ALPHA-INSERT USING WALLET-KEY CREDIT-AMOUNT.
    MOVE CREDIT-AMOUNT TO VAULT(WALLET-KEY) WITH DISCLOSURE.
    GOBACK RETURNING VAULT(WALLET-KEY).
ENTRY-POINT BETA-READ USING WALLET-KEY.
    GOBACK RETURNING VAULT(WALLET-KEY).
END CONTRACT RENAMED-MAP-PROMOTION.
|}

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
  | Ok _ -> assert_failure "map source admitted without qualification"

let assert_admitted contents =
  match check_contents contents with
  | Error e ->
      assert_failure
        ("narrow C1 source refused with flag=1: " ^ e.code ^ " " ^ e.message)
  | Ok report ->
      let open Yojson.Safe.Util in
      assert_equal (`Bool false) (member "compileSucceeded" report);
      assert_equal (`Bool false) (member "artifactReady" report);
      assert_equal (`String "not-requested") (member "proofVerified" report)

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

let lower_abi_exec source =
  let ir = Cabol_midnight.Midnight_ir.lower_program (parse source) in
  assert_equal ~msg:"C1 fixture must lower cleanly" []
    (List.map
       (fun (d : Cabol_midnight.Midnight_ir.diagnostic) -> d.code)
       (lowering_errors ir));
  let abi =
    Yojson.Safe.from_string (Cabol_midnight.Backend.product_abi ir)
  and exec = Cabol_midnight.Exec_ir_emit.to_yojson ir in
  (ir, abi, exec)

let policy_result abi exec =
  Cabol_midnight.Midnight_map_policy.validate_for_product ~abi ~exec

let assert_policy_admits label abi exec =
  match policy_result abi exec with
  | Ok (_, Some _) -> ()
  | Ok (_, None) -> assert_failure (label ^ ": scalar capability for map graph")
  | Error e -> assert_failure (label ^ ": narrow C1 refused: " ^ e.detail)

let assert_policy_refuses label abi exec =
  match policy_result abi exec with
  | Ok _ -> assert_failure (label ^ ": invalid map graph admitted")
  | Error _ -> ()

let exec_circuits exec =
  match exec with
  | `Assoc fields -> (
      match List.assoc_opt "circuits" fields with
      | Some (`List rows) -> rows
      | _ -> assert_failure "exec circuits is not an array")
  | _ -> assert_failure "exec is not an object"

let set_body circuit body =
  match circuit with
  | `Assoc fields ->
      `Assoc (List.map (fun (k, v) -> if k = "body" then (k, body) else (k, v)) fields)
  | _ -> assert_failure "circuit is not an object"

let set_circuits exec circuits = match exec with
  | `Assoc fields ->
      `Assoc (List.map (fun (k, v) -> if k = "circuits" then (k, `List circuits) else (k, v)) fields)
  | _ -> assert_failure "exec is not an object"

let set_cells exec cells = match exec with
  | `Assoc fields ->
      `Assoc (List.map (fun (k, v) -> if k = "cells" then (k, `List cells) else (k, v)) fields)
  | _ -> assert_failure "exec is not an object"

let set_descriptors exec descs = match exec with
  | `Assoc fields ->
      `Assoc
        (List.map (fun (k, v) -> if k = "descriptors" then (k, `List descs) else (k, v)) fields)
  | _ -> assert_failure "exec is not an object"

let exec_field name exec = match exec with
  | `Assoc fields -> (
      match List.assoc_opt name fields with
      | Some v -> v
      | None -> assert_failure ("exec missing " ^ name))
  | _ -> assert_failure "exec is not an object"

let circuit_body circuit = match circuit with
  | `Assoc fields -> (
      match List.assoc_opt "body" fields with
      | Some (`List steps) -> steps
      | _ -> assert_failure "circuit body is not an array")
  | _ -> assert_failure "circuit is not an object"

let tests =
  "Midnight map promotion" >::: [
    "scalar control passes with flag off, on and malformed" >:: (fun _ ->
        List.iter
          (fun value -> with_map_flag value assert_scalar_control)
          [ ""; "1"; "0"; "yes" ]);
    "C1 insert-read admits only with exact flag 1" >:: (fun _ ->
        List.iter
          (fun value ->
            with_map_flag value (fun () -> assert_refused map_insert_read))
          [ ""; "0"; "yes"; "2"; "true" ];
        with_map_flag "1" (fun () -> assert_admitted map_insert_read));
    "renamed valid graph admits with flag 1, refuses without" >:: (fun _ ->
        with_map_flag "" (fun () -> assert_refused renamed_valid_graph);
        with_map_flag "0" (fun () -> assert_refused renamed_valid_graph);
        with_map_flag "1" (fun () -> assert_admitted renamed_valid_graph));
    "present-read circuit admits only with exact flag 1" >:: (fun _ ->
        with_map_flag "" (fun () -> assert_refused map_read_only);
        with_map_flag "0" (fun () -> assert_refused map_read_only);
        with_map_flag "1" (fun () -> assert_admitted map_read_only));
    "insert-only still refuses with flag off and on" >:: (fun _ ->
        List.iter
          (fun value -> with_map_flag value (fun () -> assert_refused map_insert_only))
          [ ""; "1"; "0"; "yes" ]);
    "raw-data map still refuses with flag off and on" >:: (fun _ ->
        List.iter
          (fun value -> with_map_flag value (fun () -> assert_refused map_raw_data))
          [ ""; "1"; "0" ]);
    "non-canonical flag values stay fail-closed for C1" >:: (fun _ ->
        List.iter
          (fun value -> with_map_flag value (fun () -> assert_refused map_insert_read))
          [ "0"; "yes"; "2"; "true" ]);
    "internal IR seam admits C1 only with flag 1" >:: (fun _ ->
        let _, abi, exec = lower_abi_exec map_insert_read in
        with_map_flag "" (fun () -> assert_policy_refuses "flag absent" abi exec);
        with_map_flag "0" (fun () -> assert_policy_refuses "flag 0" abi exec);
        with_map_flag "yes" (fun () -> assert_policy_refuses "flag malformed" abi exec);
        with_map_flag "1" (fun () -> assert_policy_admits "flag 1" abi exec);
        (match
           with_map_flag "1" (fun () ->
               Cabol_midnight.Product_service.prepare_legacy
                 (Cabol_midnight.Midnight_ir.lower_program (parse map_insert_read)))
         with
        | Ok prepared ->
            assert_bool "capability derived"
              (Cabol_midnight.Product_service.map_capability prepared <> None)
        | Error _ -> assert_failure "prepare_legacy refused C1 with flag=1");
        with_map_flag "" (fun () ->
            match
              Cabol_midnight.Product_service.prepare_legacy
                (Cabol_midnight.Midnight_ir.lower_program (parse map_insert_read))
            with
            | Ok _ -> assert_failure "prepare_legacy admitted C1 without flag"
            | Error _ -> ()));
    "capability shape is exact and ordered" >:: (fun _ ->
        with_map_flag "1" (fun () ->
            let _, abi, exec = lower_abi_exec map_insert_read in
            let capability =
              match policy_result abi exec with
              | Ok (_, Some cap) -> cap
              | _ -> assert_failure "C1 capability missing"
            in
            let open Yojson.Safe.Util in
            assert_equal (`String "c1-map-bytes32-uint64-v1") (member "id" capability);
            assert_equal (`Int 0) (member "cell" capability);
            assert_equal (`Int 32) (member "keyWidth" capability);
            assert_equal (`Int 8) (member "valueWidth" capability);
            let rows = member "circuits" capability |> to_list in
            let exec_names =
              List.map
                (fun c -> member "compactName" c |> to_string)
                (exec_circuits exec)
            in
            assert_equal exec_names
              (List.map (fun r -> member "compactName" r |> to_string) rows);
            assert_equal [ "insert-present-read"; "present-read" ]
              (List.map (fun r -> member "queryShape" r |> to_string) rows);
            (* Scalar bundles omit the field. *)
            let _, scalar_abi, scalar_exec =
              lower_abi_exec (read_file board_source)
            in
            (match policy_result scalar_abi scalar_exec with
            | Ok (_, None) -> ()
            | _ -> assert_failure "scalar bundle carries a capability");
            (* Fake/stale capabilities never equal the derived value. *)
            let fake =
              `Assoc
                [
                  ("id", `String "c1-map-bytes32-uint64-v1");
                  ("cell", `Int 1);
                  ("keyWidth", `Int 32);
                  ("valueWidth", `Int 8);
                  ("circuits", `List []);
                ]
            in
            assert_bool "stale cell accepted" (fake <> capability)));
    "audit-only insert-only never becomes product-valid" >:: (fun _ ->
        with_map_flag "1" (fun () ->
            let _, abi, exec = lower_abi_exec map_insert_only in
            (match
               Cabol_midnight.Direct_executor_template.validate_map_audit ~abi
                 ~exec
             with
            | Ok _ -> ()
            | Error e -> assert_failure ("audit rejected insert-only: " ^ e.detail));
            assert_policy_refuses "narrow rejects insert-only" abi exec;
            match
              Cabol_midnight.Product_service.prepare_legacy
                (Cabol_midnight.Midnight_ir.lower_program (parse map_insert_only))
            with
            | Ok _ -> assert_failure "insert-only admitted with flag=1"
            | Error _ -> ()));
    "extra repeated read refuses with flag 1" >:: (fun _ ->
        with_map_flag "1" (fun () ->
            let _, abi, exec = lower_abi_exec map_insert_read in
            let circuits = exec_circuits exec in
            let first = List.hd circuits in
            let body = circuit_body first in
            let read =
              List.find
                (fun s ->
                  match s with
                  | `Assoc fields -> (
                      match List.assoc_opt "step" fields with
                      | Some (`String "query-map-read") -> true
                      | _ -> false)
                  | _ -> false)
                body
            in
            let doubled = set_body first (`List (body @ [ read ])) in
            let mutated = set_circuits exec (doubled :: List.tl circuits) in
            assert_policy_refuses "repeated read" abi mutated));
    "mixed scalar query refuses with flag 1" >:: (fun _ ->
        with_map_flag "1" (fun () ->
            let _, abi, exec = lower_abi_exec map_insert_read in
            let circuits = exec_circuits exec in
            let first = List.hd circuits in
            let body = circuit_body first in
            let scalar =
              `Assoc
                [
                  ("step", `String "query-read");
                  ("cell", `Int 0);
                  ("descriptor", `String "d1");
                  ("into", `String "wire-0006");
                ]
            in
            let mutated =
              set_circuits exec (set_body first (`List (body @ [ scalar ])) :: List.tl circuits)
            in
            assert_policy_refuses "mixed scalar query" abi mutated));
    "witness step refuses with flag 1" >:: (fun _ ->
        with_map_flag "1" (fun () ->
            let _, abi, exec = lower_abi_exec map_insert_read in
            let circuits = exec_circuits exec in
            let first = List.hd circuits in
            let body = circuit_body first in
            let witness =
              `Assoc
                [
                  ("step", `String "witness");
                  ("compactTarget", `String "local");
                  ("returnType", `String "Uint<64>");
                  ("returnDescriptor", `String "d1");
                  ("args", `List []);
                  ("into", `String "wire-0006");
                ]
            in
            let mutated =
              set_circuits exec (set_body first (`List (body @ [ witness ])) :: List.tl circuits)
            in
            assert_policy_refuses "witness" abi mutated));
    "branch step refuses with flag 1" >:: (fun _ ->
        with_map_flag "1" (fun () ->
            let _, abi, exec = lower_abi_exec map_insert_read in
            let circuits = exec_circuits exec in
            let first = List.hd circuits in
            let body = circuit_body first in
            let branch =
              `Assoc
                [
                  ("step", `String "if");
                  ("conditionWire", `String "wire-0001");
                  ("then", `List []);
                  ("else", `List []);
                ]
            in
            let mutated =
              set_circuits exec (set_body first (`List (body @ [ branch ])) :: List.tl circuits)
            in
            assert_policy_refuses "branch" abi mutated));
    "computed key refuses with flag 1" >:: (fun _ ->
        with_map_flag "1" (fun () ->
            let _, abi, exec = lower_abi_exec map_insert_read in
            let circuits = exec_circuits exec in
            let first = List.hd circuits in
            let body = circuit_body first in
            let computed =
              List.map
                (fun s ->
                  match s with
                  | `Assoc fields -> (
                      match List.assoc_opt "step" fields with
                      | Some (`String "eval") -> (
                          match List.assoc_opt "into" fields with
                          | Some (`String "wire-0004") ->
                              `Assoc
                                (List.map
                                   (fun (k, v) ->
                                     if k = "expr" then
                                       (k, `Assoc [ ("kind", `String "pad-bytes"); ("width", `Int 32) ])
                                     else (k, v))
                                   fields)
                          | _ -> s)
                      | _ -> s)
                  | _ -> s)
                body
            in
            let mutated =
              set_circuits exec (set_body first (`List computed) :: List.tl circuits)
            in
            assert_policy_refuses "computed key" abi mutated));
    "multiple cells refuse with flag 1" >:: (fun _ ->
        with_map_flag "1" (fun () ->
            let _, abi, exec = lower_abi_exec map_insert_read in
            let cells =
              match exec_field "cells" exec with `List rows -> rows | _ -> assert_failure "cells"
            in
            let second =
              match List.hd cells with
              | `Assoc fields ->
                  `Assoc
                    (List.map (fun (k, v) -> if k = "index" then (k, `Int 1) else (k, v)) fields)
              | _ -> assert_failure "cell"
            in
            assert_policy_refuses "multiple cells" abi (set_cells exec (cells @ [ second ]))));
    "wrong widths refuse with flag 1" >:: (fun _ ->
        with_map_flag "1" (fun () ->
            let _, abi, exec = lower_abi_exec map_insert_read in
            let descs =
              match exec_field "descriptors" exec with
              | `List rows -> rows
              | _ -> assert_failure "descriptors"
            in
            let narrowed =
              List.map
                (fun d ->
                  match d with
                  | `Assoc fields -> (
                      match List.assoc_opt "compactType" fields with
                      | Some (`String "Bytes<32>") ->
                          `Assoc
                            (List.map
                               (fun (k, v) ->
                                 if k = "compactType" then (k, `String "Bytes<16>") else (k, v))
                               fields)
                      | _ -> d)
                  | _ -> d)
                descs
            in
            assert_policy_refuses "wrong key width" abi (set_descriptors exec narrowed)));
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
