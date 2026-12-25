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

(* C1 multi-entry: standalone disclosed insert (insert-unit), disclosed
   insert followed by a same-key read (insert-present-read) and a bare
   present read on the same single Map<Bytes<32>, Uint<64>> cell. *)
let map_multi_entry = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. MAP-MULTI-ENTRY.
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
    GOBACK.
ENTRY-POINT INSERT-AND-READ USING ACCOUNT-KEY NEW-BALANCE.
    MOVE NEW-BALANCE TO BALANCES(ACCOUNT-KEY) WITH DISCLOSURE.
    GOBACK RETURNING BALANCES(ACCOUNT-KEY).
ENTRY-POINT READ-BALANCE USING ACCOUNT-KEY.
    GOBACK RETURNING BALANCES(ACCOUNT-KEY).
END CONTRACT MAP-MULTI-ENTRY.
|}

let map_insert_twice = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. MAP-INSERT-TWICE.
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
    MOVE NEW-BALANCE TO BALANCES(ACCOUNT-KEY) WITH DISCLOSURE.
    EXIT-CIRCUIT.
END CONTRACT MAP-INSERT-TWICE.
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

let map_read_unused_value = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. MAP-READ-UNUSED-VALUE.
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
ENTRY-POINT READ-BALANCE USING ACCOUNT-KEY NEW-BALANCE.
    GOBACK RETURNING BALANCES(ACCOUNT-KEY).
END CONTRACT MAP-READ-UNUSED-VALUE.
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

let map_raw_data_twice = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. MAP-DATA-TWICE.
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
    MOVE PAYLOAD TO REGISTRY(ACCOUNT-KEY) WITH DISCLOSURE.
    EXIT-CIRCUIT.
END CONTRACT MAP-DATA-TWICE.
|}

let map_field_read_only = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. FIELD-READ-ONLY.
ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.
DATA DIVISION.
LEDGER-STORAGE SECTION.
01  REGISTRY MAP-OF BYTESTRING TO DATA.
LINKAGE SECTION.
01  RUN-INPUTS.
    05  ACCOUNT-KEY OCTET-VECTOR LENGTH 32.
PROCEDURE DIVISION.
ENTRY-POINT READ-REGISTRY USING ACCOUNT-KEY.
    GOBACK RETURNING REGISTRY(ACCOUNT-KEY).
END CONTRACT FIELD-READ-ONLY.
|}

let map_field_insert_read = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. FIELD-INSERT-READ.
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
ENTRY-POINT INSERT-AND-READ USING ACCOUNT-KEY PAYLOAD.
    MOVE PAYLOAD TO REGISTRY(ACCOUNT-KEY) WITH DISCLOSURE.
    GOBACK RETURNING REGISTRY(ACCOUNT-KEY).
END CONTRACT FIELD-INSERT-READ.
|}

let map_field_multi_entry = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. FIELD-MULTI-ENTRY.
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
ENTRY-POINT STORE-REGISTRY USING ACCOUNT-KEY PAYLOAD.
    MOVE PAYLOAD TO REGISTRY(ACCOUNT-KEY) WITH DISCLOSURE.
    GOBACK.
ENTRY-POINT INSERT-AND-READ USING ACCOUNT-KEY PAYLOAD.
    MOVE PAYLOAD TO REGISTRY(ACCOUNT-KEY) WITH DISCLOSURE.
    GOBACK RETURNING REGISTRY(ACCOUNT-KEY).
ENTRY-POINT READ-REGISTRY USING ACCOUNT-KEY.
    GOBACK RETURNING REGISTRY(ACCOUNT-KEY).
END CONTRACT FIELD-MULTI-ENTRY.
|}

(* C3 witness-guarded Map<Bytes<32>, Field> fixtures: one enrolled Bytes<32>
   ownership guard (GET-LOCAL-WITNESS, PERSISTENT-HASH over "bboard:pk:",
   reject on derived-key mismatch) ahead of each checked C1 map shape. *)
let guarded_field_storage = {|
DATA DIVISION.
WORKING-STORAGE SECTION.
01  DOMAIN-SEPARATOR      OCTET-VECTOR LENGTH 10
                           VALUE "bboard:pk:".
LEDGER-STORAGE SECTION.
01  REGISTRY MAP-OF BYTESTRING TO DATA.
WITNESS-STORAGE SECTION.
01  SECRET-KEY             OCTET-VECTOR LENGTH 32.
01  DERIVED-KEY            OCTET-VECTOR LENGTH 32.
LINKAGE SECTION.
01  RUN-INPUTS.
    05  ACCOUNT-KEY        OCTET-VECTOR LENGTH 32.
    05  PAYLOAD USAGE DATA.
|}

let guarded_field_prelude = {|
    CALL "GET-LOCAL-WITNESS"
        RETURNING SECRET-KEY.
    MOVE FUNCTION PERSISTENT-HASH(DOMAIN-SEPARATOR, SECRET-KEY)
        TO DERIVED-KEY.
    IF DERIVED-KEY NOT EQUAL ACCOUNT-KEY
        REJECT-TRANSACTION
            BECAUSE "NOT THE ACCOUNT OWNER"
            CODE "MAP-AUTH-001"
    END-IF.|}

let guarded_field_header contract_id =
  "\nIDENTIFICATION DIVISION.\nCONTRACT-ID. " ^ contract_id ^ ".\n"
  ^ {|
ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.
|}

let guarded_field_insert_read =
  guarded_field_header "GUARDED-FIELD-INSERT-READ" ^ guarded_field_storage ^ {|
PROCEDURE DIVISION.
ENTRY-POINT GUARDED-INSERT-READ USING ACCOUNT-KEY PAYLOAD.
|} ^ guarded_field_prelude ^ {|
    MOVE PAYLOAD TO REGISTRY(ACCOUNT-KEY) WITH DISCLOSURE.
    GOBACK RETURNING REGISTRY(ACCOUNT-KEY).
END CONTRACT GUARDED-FIELD-INSERT-READ.
|}

let guarded_field_insert_only =
  guarded_field_header "GUARDED-FIELD-INSERT-UNIT" ^ guarded_field_storage ^ {|
PROCEDURE DIVISION.
ENTRY-POINT GUARDED-STORE USING ACCOUNT-KEY PAYLOAD.
|} ^ guarded_field_prelude ^ {|
    MOVE PAYLOAD TO REGISTRY(ACCOUNT-KEY) WITH DISCLOSURE.
    EXIT-CIRCUIT.
END CONTRACT GUARDED-FIELD-INSERT-UNIT.
|}

let guarded_field_read_only =
  guarded_field_header "GUARDED-FIELD-PRESENT-READ" ^ {|
DATA DIVISION.
WORKING-STORAGE SECTION.
01  DOMAIN-SEPARATOR      OCTET-VECTOR LENGTH 10
                           VALUE "bboard:pk:".
LEDGER-STORAGE SECTION.
01  REGISTRY MAP-OF BYTESTRING TO DATA.
WITNESS-STORAGE SECTION.
01  SECRET-KEY             OCTET-VECTOR LENGTH 32.
01  DERIVED-KEY            OCTET-VECTOR LENGTH 32.
LINKAGE SECTION.
01  RUN-INPUTS.
    05  ACCOUNT-KEY        OCTET-VECTOR LENGTH 32.
PROCEDURE DIVISION.
ENTRY-POINT GUARDED-READ USING ACCOUNT-KEY.
|} ^ guarded_field_prelude ^ {|
    GOBACK RETURNING REGISTRY(ACCOUNT-KEY).
END CONTRACT GUARDED-FIELD-PRESENT-READ.
|}

let guarded_field_multi_entry =
  guarded_field_header "GUARDED-FIELD-MULTI" ^ guarded_field_storage ^ {|
PROCEDURE DIVISION.
ENTRY-POINT GUARDED-INSERT-READ USING ACCOUNT-KEY PAYLOAD.
|} ^ guarded_field_prelude ^ {|
    MOVE PAYLOAD TO REGISTRY(ACCOUNT-KEY) WITH DISCLOSURE.
    GOBACK RETURNING REGISTRY(ACCOUNT-KEY).
ENTRY-POINT STORE-REGISTRY USING ACCOUNT-KEY PAYLOAD.
    MOVE PAYLOAD TO REGISTRY(ACCOUNT-KEY) WITH DISCLOSURE.
    GOBACK.
ENTRY-POINT READ-REGISTRY USING ACCOUNT-KEY.
    GOBACK RETURNING REGISTRY(ACCOUNT-KEY).
END CONTRACT GUARDED-FIELD-MULTI.
|}

let guarded_field_wrong_domain =
  let before = "VALUE \"bboard:pk:\"." and after = "VALUE \"xboard:pk:\"." in
  let source = guarded_field_insert_read in
  let before_length = String.length before in
  let source_length = String.length source in
  let rec find index =
    if index + before_length > source_length then
      assert_failure "domain literal not found"
    else if String.sub source index before_length = before then index
    else find (index + 1) in
  let index = find 0 in
  String.sub source 0 index ^ after
  ^ String.sub source (index + before_length)
      (source_length - index - before_length)

let guarded_field_reversed_insert =
  guarded_field_header "GUARDED-FIELD-REVERSED" ^ guarded_field_storage ^ {|
PROCEDURE DIVISION.
ENTRY-POINT GUARDED-STORE USING PAYLOAD ACCOUNT-KEY.
|} ^ guarded_field_prelude ^ {|
    MOVE PAYLOAD TO REGISTRY(ACCOUNT-KEY) WITH DISCLOSURE.
    EXIT-CIRCUIT.
END CONTRACT GUARDED-FIELD-REVERSED.
|}

(* Map write placed before the ownership guard: the guard must precede
   every map access. *)
let guarded_field_early_query =
  guarded_field_header "GUARDED-FIELD-EARLY-QUERY" ^ guarded_field_storage ^ {|
PROCEDURE DIVISION.
ENTRY-POINT GUARDED-INSERT-READ USING ACCOUNT-KEY PAYLOAD.
    CALL "GET-LOCAL-WITNESS"
        RETURNING SECRET-KEY.
    MOVE FUNCTION PERSISTENT-HASH(DOMAIN-SEPARATOR, SECRET-KEY)
        TO DERIVED-KEY.
    MOVE PAYLOAD TO REGISTRY(ACCOUNT-KEY) WITH DISCLOSURE.
    IF DERIVED-KEY NOT EQUAL ACCOUNT-KEY
        REJECT-TRANSACTION
            BECAUSE "NOT THE ACCOUNT OWNER"
            CODE "MAP-AUTH-001"
    END-IF.
    GOBACK RETURNING REGISTRY(ACCOUNT-KEY).
END CONTRACT GUARDED-FIELD-EARLY-QUERY.
|}

(* Guarded plain disclosed insert/read on Map<Bytes<32>, Uint<64>>: the C1
   Uint64 shape without an adjustment must keep refusing composition. *)
let uint64_guarded_plain_insert = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. GUARDED-UINT-PLAIN.
ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.
DATA DIVISION.
WORKING-STORAGE SECTION.
01  DOMAIN-SEPARATOR      OCTET-VECTOR LENGTH 10
                           VALUE "bboard:pk:".
LEDGER-STORAGE SECTION.
01  BALANCES MAP-OF BYTESTRING TO INTEGER.
WITNESS-STORAGE SECTION.
01  SECRET-KEY             OCTET-VECTOR LENGTH 32.
01  DERIVED-KEY            OCTET-VECTOR LENGTH 32.
LINKAGE SECTION.
01  RUN-INPUTS.
    05  ACCOUNT-KEY        OCTET-VECTOR LENGTH 32.
    05  AMOUNT              PIC 9.
PROCEDURE DIVISION.
ENTRY-POINT GUARDED-INIT USING ACCOUNT-KEY AMOUNT.
|} ^ guarded_field_prelude ^ {|
    MOVE AMOUNT TO BALANCES(ACCOUNT-KEY) WITH DISCLOSURE.
    GOBACK RETURNING BALANCES(ACCOUNT-KEY).
END CONTRACT GUARDED-UINT-PLAIN.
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

let assert_field_capability label expected_shapes abi exec =
  match policy_result abi exec with
  | Ok (_, Some cap) ->
      let open Yojson.Safe.Util in
      assert_equal ~msg:(label ^ ": capability id") (`String "c1-map-bytes32-field-v1")
        (member "id" cap);
      assert_equal ~msg:(label ^ ": valueWidth") (`Int 32) (member "valueWidth" cap);
      let rows = member "circuits" cap |> to_list in
      assert_equal ~msg:(label ^ ": queryShapes")
        expected_shapes
        (List.map (fun r -> member "queryShape" r |> to_string) rows)
  | Ok (_, None) -> assert_failure (label ^ ": field capability missing")
  | Error e -> assert_failure (label ^ ": field policy refused: " ^ e.detail)

let assert_policy_admits label abi exec =
  match policy_result abi exec with
  | Ok (_, Some _) -> ()
  | Ok (_, None) -> assert_failure (label ^ ": scalar capability for map graph")
  | Error e -> assert_failure (label ^ ": narrow C1 refused: " ^ e.detail)

let assert_policy_refuses label abi exec =
  match policy_result abi exec with
  | Ok _ -> assert_failure (label ^ ": invalid map graph admitted")
  | Error _ -> ()

let assert_guarded_field_capability label expected_shapes abi exec =
  match policy_result abi exec with
  | Ok (_, Some cap) ->
      let open Yojson.Safe.Util in
      assert_equal ~msg:(label ^ ": capability id")
        (`String "c3-map-guarded-bytes32-field-v1") (member "id" cap);
      assert_equal ~msg:(label ^ ": cell") (`Int 0) (member "cell" cap);
      assert_equal ~msg:(label ^ ": keyWidth") (`Int 32) (member "keyWidth" cap);
      assert_equal ~msg:(label ^ ": valueWidth") (`Int 32) (member "valueWidth" cap);
      let rows = member "circuits" cap |> to_list in
      assert_equal ~msg:(label ^ ": queryShapes")
        expected_shapes
        (List.map (fun r -> member "queryShape" r |> to_string) rows)
  | Ok (_, None) -> assert_failure (label ^ ": guarded field capability missing")
  | Error e -> assert_failure (label ^ ": guarded field policy refused: " ^ e.detail)

let assert_field_audit_admits label abi exec =
  match Cabol_midnight.Direct_executor_template.validate_field_map_audit ~abi ~exec with
  | Ok _ -> ()
  | Error e -> assert_failure (label ^ ": field audit refused mutation: " ^ e.detail)

let assert_native_ready label ir_major ir =
  let native =
    Cabol_midnight.Direct_zkir_emit.official_text_json ~ir_minor:0
      ~ir_major ir
  in
  let open Yojson.Safe.Util in
  let circuits = member "circuits" native |> to_list in
  assert_bool (label ^ ": no native circuits") (circuits <> []);
  List.iter
    (fun circuit ->
      let name = member "compactName" circuit |> to_string in
      assert_equal ~msg:(label ^ " circuit " ^ name ^ " blockers") (`List [])
        (member "officialIrSourceJsonCandidateBlockers" circuit))
    circuits;
  assert_equal ~msg:(label ^ ": officialZkir") (`Bool false)
    (member "officialZkir" native)

let rewrite_guard_comparison_right body new_wire =
  List.map
    (fun step ->
      match step with
      | `Assoc fields -> (
          match
            (List.assoc_opt "step" fields, List.assoc_opt "expr" fields)
          with
          | Some (`String "eval"), Some (`Assoc efields) -> (
              match List.assoc_opt "kind" efields with
              | Some (`String "binary-op") -> (
                  match List.assoc_opt "right" efields with
                  | Some (`Assoc rfields) ->
                      let right =
                        `Assoc
                          (List.map
                             (fun (k, v) ->
                               if k = "wire" then (k, `String new_wire) else (k, v))
                             rfields)
                      in
                      let expr =
                        `Assoc
                          (List.map
                             (fun (k, v) ->
                               if k = "right" then (k, right) else (k, v))
                             efields)
                      in
                      `Assoc
                        (List.map
                           (fun (k, v) ->
                             if k = "expr" then (k, expr) else (k, v))
                           fields)
                  | _ -> step)
              | _ -> step)
          | _ -> step)
      | _ -> step)
    body

let rewrite_map_key body ~query_kind new_wire =
  List.map
    (fun step ->
      match step with
      | `Assoc fields -> (
          match List.assoc_opt "step" fields with
          | Some (`String kind) when kind = query_kind ->
              `Assoc
                (List.map
                   (fun (k, v) ->
                     if k = "keyWire" then (k, `String new_wire) else (k, v))
                   fields)
          | _ -> step)
      | _ -> step)
    body

let move_first_query_before_guard body =
  let kind_of = function
    | `Assoc fields -> (
        match List.assoc_opt "step" fields with
        | Some (`String kind) -> kind
        | _ -> "")
    | _ -> ""
  in
  let first_query = ref (-1) and guard = ref (-1) in
  List.iteri
    (fun index step ->
      let kind = kind_of step in
      if !first_query = -1
         && (kind = "query-map-insert" || kind = "query-map-read")
      then first_query := index;
      if !guard = -1 && kind = "if" then guard := index)
    body;
  assert_bool "guarded body has a map query" (!first_query >= 0);
  assert_bool "guarded body has a guard" (!guard >= 0);
  assert_bool "guard precedes query in fixture" (!guard < !first_query);
  let query = List.nth body !first_query in
  let without = List.filteri (fun index _ -> index <> !first_query) body in
  let rec insert_at n x = function
    | [] -> [ x ]
    | row :: rest ->
        if n = 0 then x :: row :: rest else row :: insert_at (n - 1) x rest
  in
  insert_at !guard query without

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

let circuit_wires circuit = match circuit with
  | `Assoc fields -> (
      match List.assoc_opt "wires" fields with
      | Some (`List wires) -> wires
      | _ -> assert_failure "circuit wires is not an array")
  | _ -> assert_failure "circuit is not an object"

let set_wires circuit wires = match circuit with
  | `Assoc fields ->
      `Assoc (List.map (fun (k, v) -> if k = "wires" then (k, `List wires) else (k, v)) fields)
  | _ -> assert_failure "circuit is not an object"

let set_transcript circuit transcript = match circuit with
  | `Assoc fields ->
      `Assoc
        (List.map
           (fun (k, v) -> if k = "transcriptOrder" then (k, transcript) else (k, v))
           fields)
  | _ -> assert_failure "circuit is not an object"

let circuit_inputs circuit =
  match circuit with
  | `Assoc fields -> (
      match List.assoc_opt "publicInputs" fields with
      | Some (`List rows) ->
          List.map
            (fun p ->
              match p with
              | `Assoc kv -> (
                  match (List.assoc_opt "wire" kv, List.assoc_opt "descriptor" kv) with
                  | Some (`String wire), Some (`String desc) -> (wire, desc)
                  | _ -> assert_failure "public input row shape")
              | _ -> assert_failure "public input row shape")
            rows
      | _ -> assert_failure "circuit publicInputs is not an array")
  | _ -> assert_failure "circuit is not an object"

let body_prefix body n = List.filteri (fun i _ -> i < n) body

let body_from body n = List.filteri (fun i _ -> i >= n) body

let replace_step body index step =
  List.mapi (fun i s -> if i = index then step else s) body

let set_step_field step key value = match step with
  | `Assoc fields ->
      `Assoc (List.map (fun (k, v) -> if k = key then (k, value) else (k, v)) fields)
  | _ -> assert_failure "step is not an object"

let set_assoc key value = function
  | `Assoc fields ->
      `Assoc (List.map (fun (k, v) -> if k = key then (k, value) else (k, v)) fields)
  | _ -> assert_failure "object is not an Assoc"

let abi_field name abi = match abi with
  | `Assoc fields -> (
      match List.assoc_opt name fields with
      | Some v -> v
      | None -> assert_failure ("abi missing " ^ name))
  | _ -> assert_failure "abi is not an object"

(* Transcript rows truthful to the edited body: inputs in order, then each
   query at its actual body index, then the final return. The broad audit
   ignores transcriptOrder, so a mutation that keeps it consistent still
   passes the baseline; only the narrow positional/single-assignment rules
   below can refuse it. *)
let transcript ~inputs ~queries ~return_index =
  let rows =
    List.mapi
      (fun seq (wire, desc) ->
        `Assoc
          [
            ("seq", `Int seq);
            ("kind", `String "input");
            ("wire", `String wire);
            ("descriptor", `String desc);
          ])
      inputs
  in
  let rows =
    List.fold_left
      (fun rows (kind, cell, step_index) ->
        let seq = List.length rows in
        rows
        @ [
            `Assoc
              [
                ("seq", `Int seq);
                ("kind", `String kind);
                ("cell", `Int cell);
                ("stepIndex", `String (Printf.sprintf "body[%d]" step_index));
              ];
          ])
      rows queries
  in
  let seq = List.length rows in
  `List
    (rows
    @ [
        `Assoc
          [
            ("seq", `Int seq);
            ("kind", `String "return");
            ("stepIndex", `String (Printf.sprintf "body[%d]" return_index));
          ];
      ])

let const_bytes32_wire id =
  `Assoc
    [
      ("id", `String id);
      ("type", `String "Bytes<32>");
      ("role", `Null);
      ("storage", `Null);
      ("constant", `Assoc [ ("kind", `String "bytes"); ("hex", `String (String.make 64 '0')) ]);
      ("descriptor", `String "d0");
    ]

let const_u64_wire id =
  `Assoc
    [
      ("id", `String id);
      ("type", `String "Uint<64>");
      ("role", `Null);
      ("storage", `Null);
      ("constant", `Assoc [ ("kind", `String "uint"); ("value", `String "7") ]);
      ("descriptor", `String "d1");
    ]

let ref_copy ~into ~src =
  `Assoc
    [
      ("step", `String "eval");
      ("into", `String into);
      ("expr", `Assoc [ ("kind", `String "reference"); ("wire", `String src) ]);
    ]

let assert_audit_admits label abi exec =
  match Cabol_midnight.Direct_executor_template.validate_map_audit ~abi ~exec with
  | Ok _ -> ()
  | Error e -> assert_failure (label ^ ": baseline audit refused mutation: " ^ e.detail)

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
    "present-read refuses an unused value argument" >:: (fun _ ->
        with_map_flag "1" (fun () ->
            let _, abi, exec = lower_abi_exec map_read_unused_value in
            assert_audit_admits "unused read value" abi exec;
            assert_policy_refuses "unused read value" abi exec;
            assert_refused map_read_unused_value));
    "insert-only admits as insert-unit with flag 1" >:: (fun _ ->
        List.iter
          (fun value -> with_map_flag value (fun () -> assert_refused map_insert_only))
          [ ""; "0"; "yes"; "2"; "true" ];
        with_map_flag "1" (fun () ->
            assert_admitted map_insert_only;
            let _, abi, exec = lower_abi_exec map_insert_only in
            (match policy_result abi exec with
            | Ok (_, Some cap) ->
                let open Yojson.Safe.Util in
                assert_equal (`String "c1-map-bytes32-uint64-v1") (member "id" cap);
                let rows = member "circuits" cap |> to_list in
                assert_equal 1 (List.length rows);
                assert_equal (`String "insert-unit")
                  (member "queryShape" (List.hd rows))
            | _ -> assert_failure "insert-unit capability missing");
            let map_rmw_and_insert_unit = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. MAP-RMW-AND-INSERT-UNIT.
ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.
DATA DIVISION.
LEDGER-STORAGE SECTION.
01  BALANCES MAP-OF BYTESTRING TO INTEGER.
LINKAGE SECTION.
01  RUN-INPUTS.
    05  ACCOUNT-KEY OCTET-VECTOR LENGTH 32.
    05  DELTA-AMOUNT PIC 9.
PROCEDURE DIVISION.
ENTRY-POINT CREDIT-AND-READ USING ACCOUNT-KEY DELTA-AMOUNT.
    ADD DELTA-AMOUNT TO BALANCES(ACCOUNT-KEY) WITH DISCLOSURE.
    GOBACK RETURNING BALANCES(ACCOUNT-KEY).
ENTRY-POINT UPDATE-BALANCE USING ACCOUNT-KEY DELTA-AMOUNT.
    MOVE DELTA-AMOUNT TO BALANCES(ACCOUNT-KEY) WITH DISCLOSURE.
    EXIT-CIRCUIT.
END CONTRACT MAP-RMW-AND-INSERT-UNIT.
|} in
            assert_refused map_rmw_and_insert_unit));
    "multi-entry C1 combines insert-unit, insert-present-read, and present-read on one cell" >:: (fun _ ->
        List.iter
          (fun value -> with_map_flag value (fun () -> assert_refused map_multi_entry))
          [ ""; "0"; "yes"; "2"; "true" ];
        with_map_flag "1" (fun () ->
            assert_admitted map_multi_entry;
            let _, abi, exec = lower_abi_exec map_multi_entry in
            (match policy_result abi exec with
            | Ok (_, Some cap) ->
                let open Yojson.Safe.Util in
                assert_equal (`String "c1-map-bytes32-uint64-v1") (member "id" cap);
                let rows = member "circuits" cap |> to_list in
                assert_equal 3 (List.length rows);
                assert_equal [ "insert-unit"; "insert-present-read"; "present-read" ]
                  (List.map (fun r -> member "queryShape" r |> to_string) rows)
            | _ -> assert_failure "multi-entry capability missing")));
    "raw-data field map admits with flag 1 and double-insert refuses" >:: (fun _ ->
        List.iter
          (fun value -> with_map_flag value (fun () -> assert_refused map_raw_data))
          [ ""; "0"; "yes"; "2"; "true" ];
        with_map_flag "1" (fun () ->
            assert_admitted map_raw_data;
            let _, abi, exec = lower_abi_exec map_raw_data in
            (match policy_result abi exec with
            | Ok (_, Some cap) ->
                let open Yojson.Safe.Util in
                assert_equal (`String "c1-map-bytes32-field-v1") (member "id" cap)
            | _ -> assert_failure "Field capability missing"));
        List.iter
          (fun value -> with_map_flag value (fun () -> assert_refused map_raw_data_twice))
          [ ""; "0"; "1" ];
        with_map_flag "1" (fun () ->
            let _, abi, exec = lower_abi_exec map_raw_data in
            let validate_field_map_audit abi exec =
              Cabol_midnight.Direct_executor_template.validate_field_map_audit ~abi ~exec
            in
            (match validate_field_map_audit abi exec with
            | Ok _ -> ()
            | Error e -> assert_failure ("field audit refused enrolled map: " ^ e.detail));
            let stale_exec = match exec with
              | `Assoc fields ->
                  `Assoc (List.map (fun (k, v) ->
                    if k = "contract" then (k, `String "STALE-CONTRACT") else (k, v)) fields)
              | _ -> assert_failure "exec is not an object" in
            (match validate_field_map_audit abi stale_exec with
            | Ok _ -> assert_failure "stale conflicting metadata admitted by field audit"
            | Error _ -> ());
            let circuits = exec_circuits exec in
            let first = List.hd circuits in
            let bad_return = set_assoc "returnType" (`String "Field") first in
            let mutated_exec = set_circuits exec (bad_return :: List.tl circuits) in
            (match validate_field_map_audit abi mutated_exec with
            | Ok _ -> assert_failure "mutated returnType admitted by field audit"
            | Error _ -> ());
            let decl = abi_field "declarationAbi" abi in
            let iface = abi_field "contractInterface" abi in
            let boundary_circuits = match iface with
              | `Assoc fields -> (
                  match List.assoc_opt "circuits" fields with
                  | Some (`List rows) -> rows
                  | _ -> assert_failure "boundary circuits is not an array")
              | _ -> assert_failure "contractInterface is not an object"
            in
            let first_boundary = List.hd boundary_circuits in
            let bad_boundary = set_assoc "compactName" (`String "renamed_circuit") first_boundary in
            let bad_iface = set_assoc "circuits"
              (`List (bad_boundary :: List.tl boundary_circuits)) iface in
            let bad_abi = set_assoc "contractInterface" bad_iface abi in
            (match validate_field_map_audit bad_abi exec with
            | Ok _ -> assert_failure "mutated boundary circuit admitted by field audit"
            | Error _ -> ());
            let storage = match decl with
              | `Assoc fields -> (
                  match List.assoc_opt "storage" fields with
                  | Some (`List rows) -> rows
                  | _ -> assert_failure "storage is not an array")
              | _ -> assert_failure "declarationAbi is not an object"
            in
            let bad_storage = List.map
              (fun row -> match row with
                | `Assoc fields when List.assoc_opt "compactType" fields
                    = Some (`String "Map<Bytes<32>, Field>") -> (
                    match List.assoc_opt "mapBoundary" fields with
                    | Some (`Assoc boundary) -> (
                      match List.assoc_opt "value" boundary with
                      | Some (`Assoc value) ->
                        let bad_value = `Assoc (List.map (fun (k, v) ->
                          if k = "boundaryKind" then (k, `String "uint") else (k, v)) value) in
                        let bad_boundary = `Assoc (List.map (fun (k, v) ->
                          if k = "value" then (k, bad_value) else (k, v)) boundary) in
                        `Assoc (List.map (fun (k, v) ->
                          if k = "mapBoundary" then (k, bad_boundary) else (k, v)) fields)
                      | _ -> assert_failure "mapBoundary value missing")
                    | _ -> assert_failure "mapBoundary missing")
                | _ -> row)
              storage in
            let bad_decl = set_assoc "storage" (`List bad_storage) decl in
            let bad_abi2 = set_assoc "declarationAbi" bad_decl abi in
            (match validate_field_map_audit bad_abi2 exec with
            | Ok _ -> assert_failure "mutated mapBoundary admitted by field audit"
            | Error _ -> ())));
    "field present-read admits with flag 1" >:: (fun _ ->
        List.iter
          (fun value -> with_map_flag value (fun () -> assert_refused map_field_read_only))
          [ ""; "0"; "yes"; "2"; "true" ];
        with_map_flag "1" (fun () ->
            assert_admitted map_field_read_only;
            let _, abi, exec = lower_abi_exec map_field_read_only in
            assert_field_capability "field present-read" [ "present-read" ] abi exec;
            let circuits = exec_circuits exec in
            assert_equal 1 (List.length circuits);
            (match List.hd circuits with
            | `Assoc fields -> (
                match List.assoc_opt "returnType" fields with
                | Some (`String "Field") -> ()
                | _ -> assert_failure "field present-read returnType is not Field")
            | _ -> assert_failure "field circuit is not an object")));
    "field insert-present-read admits with flag 1" >:: (fun _ ->
        List.iter
          (fun value -> with_map_flag value (fun () -> assert_refused map_field_insert_read))
          [ ""; "0"; "yes"; "2"; "true" ];
        with_map_flag "1" (fun () ->
            assert_admitted map_field_insert_read;
            let _, abi, exec = lower_abi_exec map_field_insert_read in
            assert_field_capability "field insert-present-read" [ "insert-present-read" ] abi exec));
    "field multi-entry combines insert-unit, insert-present-read and present-read" >:: (fun _ ->
        List.iter
          (fun value -> with_map_flag value (fun () -> assert_refused map_field_multi_entry))
          [ ""; "0"; "yes"; "2"; "true" ];
        with_map_flag "1" (fun () ->
            assert_admitted map_field_multi_entry;
            let _, abi, exec = lower_abi_exec map_field_multi_entry in
            assert_field_capability "field multi-entry"
              [ "insert-unit"; "insert-present-read"; "present-read" ] abi exec));
    "field tampered returnType refuses with flag 1" >:: (fun _ ->
        with_map_flag "1" (fun () ->
            let _, abi, exec = lower_abi_exec map_field_insert_read in
            let circuits = exec_circuits exec in
            let first = List.hd circuits in
            let bad_return = set_assoc "returnType" (`String "[]") first in
            let mutated_exec = set_circuits exec (bad_return :: List.tl circuits) in
            assert_policy_refuses "tampered Field returnType" abi mutated_exec;
            let _, unit_abi, unit_exec = lower_abi_exec map_raw_data in
            let unit_circuits = exec_circuits unit_exec in
            let unit_first = List.hd unit_circuits in
            let bad_unit = set_assoc "returnType" (`String "Field") unit_first in
            let mutated_unit = set_circuits unit_exec (bad_unit :: List.tl unit_circuits) in
            assert_policy_refuses "tampered Unit returnType" unit_abi mutated_unit));
    "field mismatched insert/read key refuses with flag 1" >:: (fun _ ->
        with_map_flag "1" (fun () ->
            let _, abi, exec = lower_abi_exec map_field_insert_read in
            let circuits = exec_circuits exec in
            let first = List.hd circuits in
            let body = circuit_body first in
            (* Point the read key at constant metadata: the broad audit
               admits the bound constant wire, but the narrow policy
               requires the read to share the disclosed insert key. *)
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
            let rebound = set_step_field read "keyWire" (`String "wire-0008") in
            let mutated_body =
              List.map (fun s -> if s = read then rebound else s) body
            in
            let with_wires =
              set_wires first (circuit_wires first @ [ const_bytes32_wire "wire-0008" ])
            in
            let mutated =
              set_circuits exec (set_body with_wires (`List mutated_body) :: List.tl circuits)
            in
            (match Cabol_midnight.Direct_executor_template.validate_field_map_audit ~abi ~exec:mutated with
            | Ok _ -> ()
            | Error e -> assert_failure ("field audit refused key mutation: " ^ e.detail));
            assert_policy_refuses "mismatched field read key" abi mutated));
    "field readModifyWrite refuses with flag 1" >:: (fun _ ->
        with_map_flag "1" (fun () ->
            let _, abi, exec = lower_abi_exec map_field_insert_read in
            let circuits = exec_circuits exec in
            let first = List.hd circuits in
            let body = circuit_body first in
            let rmw_body =
              List.map
                (fun s ->
                  match s with
                  | `Assoc fields -> (
                      match List.assoc_opt "step" fields with
                      | Some (`String "query-map-insert") -> (
                          match List.assoc_opt "mapWrite" fields with
                          | Some (`Assoc kv) ->
                              let kv =
                                List.map
                                  (fun (k, v) ->
                                    if k = "operation" then (k, `String "add")
                                    else if k = "readModifyWrite" then (k, `Bool true)
                                    else (k, v))
                                  kv
                              in
                              `Assoc
                                (List.map
                                   (fun (k, v) ->
                                     if k = "mapWrite" then (k, `Assoc kv) else (k, v))
                                   fields)
                          | _ -> s)
                      | _ -> s)
                  | _ -> s)
                body
            in
            let mutated = set_circuits exec (set_body first (`List rmw_body) :: List.tl circuits) in
            assert_policy_refuses "field readModifyWrite" abi mutated));
    "guarded field insert-present-read admits with flag 1" >:: (fun _ ->
        List.iter
          (fun value -> with_map_flag value (fun () -> assert_refused guarded_field_insert_read))
          [ ""; "0"; "yes"; "2"; "true" ];
        with_map_flag "1" (fun () ->
            assert_admitted guarded_field_insert_read;
            let _, abi, exec = lower_abi_exec guarded_field_insert_read in
            assert_field_audit_admits "guarded insert-present-read" abi exec;
            assert_guarded_field_capability "guarded insert-present-read"
              [ "guarded-insert-present-read" ] abi exec));
    "guarded field insert-unit admits with flag 1" >:: (fun _ ->
        List.iter
          (fun value -> with_map_flag value (fun () -> assert_refused guarded_field_insert_only))
          [ ""; "0"; "yes"; "2"; "true" ];
        with_map_flag "1" (fun () ->
            assert_admitted guarded_field_insert_only;
            let _, abi, exec = lower_abi_exec guarded_field_insert_only in
            assert_field_audit_admits "guarded insert-unit" abi exec;
            assert_guarded_field_capability "guarded insert-unit"
              [ "guarded-insert-unit" ] abi exec));
    "guarded field present-read admits with flag 1" >:: (fun _ ->
        List.iter
          (fun value -> with_map_flag value (fun () -> assert_refused guarded_field_read_only))
          [ ""; "0"; "yes"; "2"; "true" ];
        with_map_flag "1" (fun () ->
            assert_admitted guarded_field_read_only;
            let _, abi, exec = lower_abi_exec guarded_field_read_only in
            assert_field_audit_admits "guarded present-read" abi exec;
            assert_guarded_field_capability "guarded present-read"
              [ "guarded-present-read" ] abi exec));
    "guarded field multi-entry combines guarded and helper shapes" >:: (fun _ ->
        List.iter
          (fun value -> with_map_flag value (fun () -> assert_refused guarded_field_multi_entry))
          [ ""; "0"; "yes"; "2"; "true" ];
        with_map_flag "1" (fun () ->
            assert_admitted guarded_field_multi_entry;
            let _, abi, exec = lower_abi_exec guarded_field_multi_entry in
            assert_field_audit_admits "guarded multi-entry" abi exec;
            assert_guarded_field_capability "guarded multi-entry"
              [ "guarded-insert-present-read"; "insert-unit"; "present-read" ]
              abi exec));
    "guarded field direct-zkir readiness on ir_major 2 and 3" >:: (fun _ ->
        with_map_flag "1" (fun () ->
            List.iter
              (fun (label, source) ->
                let ir = Cabol_midnight.Midnight_ir.lower_program (parse source) in
                assert_equal ~msg:(label ^ ": lowering errors")
                  []
                  (List.map
                     (fun (d : Cabol_midnight.Midnight_ir.diagnostic) -> d.code)
                     (lowering_errors ir));
                let checked =
                  match Cabol_midnight.Cabol_map_privacy_adapter.of_ir
                      ~target:Cabol_midnight.Map_input.Midnight_zkir_v1 ir
                  with
                  | Cabol_midnight.Cabol_map_privacy_adapter.Checked checked -> checked
                  | Cabol_midnight.Cabol_map_privacy_adapter.Invalid errors ->
                      assert_failure
                        (label ^ ": composition refused: "
                        ^ String.concat "; "
                            (List.map
                               (fun d ->
                                 d.Cabol_midnight.Map_privacy_input.code ^ ":"
                                 ^ d.message)
                               errors))
                  | Cabol_midnight.Cabol_map_privacy_adapter.Outside_subset ->
                      assert_failure (label ^ ": fell outside composition route")
                in
                let prepared =
                  match Cabol_midnight.Product_service.prepare_map_privacy checked with
                  | Ok prepared -> prepared
                  | Error errors ->
                      assert_failure
                        (label ^ ": product refused: "
                        ^ String.concat "; "
                            (List.map
                               (fun d ->
                                 d.Cabol_midnight.Checked_input.code ^ ":"
                                 ^ d.message)
                               errors))
                in
                assert_native_ready label 2
                  (Cabol_midnight.Product_service.ir prepared);
                assert_native_ready label 3
                  (Cabol_midnight.Product_service.ir prepared))
              [
                ("guarded-insert-present-read", guarded_field_insert_read);
                ("guarded-insert-unit", guarded_field_insert_only);
                ("guarded-present-read", guarded_field_read_only);
                ("guarded-multi-entry", guarded_field_multi_entry);
              ]));
    "guarded field wrong domain refuses with flag 1" >:: (fun _ ->
        List.iter
          (fun value -> with_map_flag value (fun () -> assert_refused guarded_field_wrong_domain))
          [ ""; "0"; "1" ];
        with_map_flag "1" (fun () ->
            let _, abi, exec = lower_abi_exec guarded_field_wrong_domain in
            assert_policy_refuses "wrong domain constant" abi exec;
            assert_refused guarded_field_wrong_domain));
    "guarded field comparison against wrong key refuses with flag 1" >:: (fun _ ->
        with_map_flag "1" (fun () ->
            let _, abi, exec = lower_abi_exec guarded_field_insert_read in
            let circuits = exec_circuits exec in
            let first = List.hd circuits in
            let body = circuit_body first in
            let rebound = rewrite_guard_comparison_right body "wire-0098" in
            let with_wires =
              set_wires first (circuit_wires first @ [ const_bytes32_wire "wire-0098" ])
            in
            let mutated =
              set_circuits exec (set_body with_wires (`List rebound) :: List.tl circuits)
            in
            assert_field_audit_admits "wrong-key guard" abi mutated;
            assert_policy_refuses "wrong-key guard" abi mutated));
    "guarded field map key different from publicInputs[0] refuses with flag 1" >:: (fun _ ->
        with_map_flag "1" (fun () ->
            let _, abi, exec = lower_abi_exec guarded_field_insert_read in
            let circuits = exec_circuits exec in
            let first = List.hd circuits in
            let body = circuit_body first in
            let insert_rebound =
              rewrite_map_key body ~query_kind:"query-map-insert" "wire-0098"
            in
            let read_rebound =
              rewrite_map_key body ~query_kind:"query-map-read" "wire-0098"
            in
            let with_wires wires =
              set_wires first (circuit_wires first @ [ const_bytes32_wire wires ])
            in
            let mutated_insert =
              set_circuits exec
                (set_body (with_wires "wire-0098") (`List insert_rebound)
                :: List.tl circuits)
            in
            assert_field_audit_admits "different insert key" abi mutated_insert;
            assert_policy_refuses "different insert key" abi mutated_insert;
            let mutated_read =
              set_circuits exec
                (set_body (with_wires "wire-0098") (`List read_rebound)
                :: List.tl circuits)
            in
            assert_field_audit_admits "different read key" abi mutated_read;
            assert_policy_refuses "different read key" abi mutated_read));
    "guarded field reversed insert-unit arguments refuse with flag 1" >:: (fun _ ->
        List.iter
          (fun value -> with_map_flag value (fun () -> assert_refused guarded_field_reversed_insert))
          [ ""; "0"; "1" ];
        with_map_flag "1" (fun () ->
            let _, abi, exec = lower_abi_exec guarded_field_reversed_insert in
            assert_policy_refuses "reversed insert-unit arguments" abi exec;
            assert_refused guarded_field_reversed_insert));
    "guarded field query before guard refuses with flag 1" >:: (fun _ ->
        with_map_flag "1" (fun () ->
            let _, abi, exec = lower_abi_exec guarded_field_insert_read in
            let circuits = exec_circuits exec in
            let first = List.hd circuits in
            let reordered = move_first_query_before_guard (circuit_body first) in
            let mutated =
              set_circuits exec (set_body first (`List reordered) :: List.tl circuits)
            in
            assert_policy_refuses "query before guard" abi mutated);
        with_map_flag "1" (fun () ->
            let _, abi, exec = lower_abi_exec guarded_field_early_query in
            assert_policy_refuses "early-query source" abi exec;
            assert_refused guarded_field_early_query));
    "map privacy composition names are collision-free and typed (0.9.2 R2)" >:: (fun _ ->
        with_map_flag "1" (fun () ->
            let ir =
              Cabol_midnight.Midnight_ir.lower_program
                (parse guarded_field_insert_read)
            in
            let checked =
              match Cabol_midnight.Cabol_map_privacy_adapter.of_ir
                      ~target:Cabol_midnight.Map_input.Midnight_zkir_v1 ir with
              | Cabol_midnight.Cabol_map_privacy_adapter.Checked checked -> checked
              | _ -> assert_failure "guarded fixture must check"
            in
            (* Composition failures are typed diagnostics, never an
               uncaught Failure from the lowering merge. *)
            let lowered =
              try Cabol_midnight.Map_privacy_input_lower.lower checked with
              | Failure msg ->
                  assert_failure ("map privacy lowering raised Failure: " ^ msg)
            in
            assert_bool "no MIDNIGHT-MAP-PRIVACY composition diagnostics"
              (not
                 (List.exists
                    (fun (d : Cabol_midnight.Midnight_ir.diagnostic) ->
                      String.length d.code >= 20
                      && String.sub d.code 0 20 = "MIDNIGHT-MAP-PRIVACY-")
                    lowered.diagnostics));
            (* Generated __c4_/__c5_ locals can never collide with merged
               privacy declarations: names stay unique after seeding. *)
            let names =
              List.map
                (fun (d : Cabol_midnight.Midnight_ir.declaration) ->
                  d.compact_name)
                lowered.declarations
            in
            assert_equal ~msg:"merged declaration names stay unique"
              (List.length names)
              (List.length (List.sort_uniq String.compare names));
            (* The seeding seam itself: extra used names (the privacy-side
               namespace) are honored by the map lowering. *)
            let seeded =
              Cabol_midnight.Map_input_lower.lower
                ~extra_used_names:
                  (names
                  @ [
                      "__c4_guarded_insert_read_source_old";
                      "__c4_guarded_insert_read_target_old";
                      "__c5_guarded_insert_read_source_old";
                      "__c5_guarded_insert_read_target_old";
                    ])
                (Cabol_midnight.Map_privacy_input.checked_map checked)
            in
            let seeded_names =
              List.map
                (fun (d : Cabol_midnight.Midnight_ir.declaration) ->
                  d.compact_name)
                seeded.declarations
            in
            assert_equal ~msg:"seeded lowering keeps names unique"
              (List.length seeded_names)
              (List.length (List.sort_uniq String.compare seeded_names))));
    "unguarded Uint64 plain insert with witness guard still refuses" >:: (fun _ ->
        List.iter
          (fun value -> with_map_flag value (fun () -> assert_refused uint64_guarded_plain_insert))
          [ ""; "0"; "1" ];
        with_map_flag "1" (fun () ->
            let ir = Cabol_midnight.Midnight_ir.lower_program (parse uint64_guarded_plain_insert) in
            assert_equal ~msg:"Uint64 plain fixture must lower cleanly" []
              (List.map
                 (fun (d : Cabol_midnight.Midnight_ir.diagnostic) -> d.code)
                 (lowering_errors ir));
            (match Cabol_midnight.Cabol_map_privacy_adapter.of_ir
                ~target:Cabol_midnight.Map_input.Midnight_zkir_v1 ir with
            | Cabol_midnight.Cabol_map_privacy_adapter.Invalid errors ->
                assert_bool "plain Uint64 insert kept no MAP-ENTRY rejection"
                  (List.exists
                     (fun d ->
                       d.Cabol_midnight.Map_privacy_input.code
                       = "MIDNIGHT-COMPOSITION-MAP-ENTRY")
                     errors)
            | Cabol_midnight.Cabol_map_privacy_adapter.Checked _ ->
                assert_failure "plain Uint64 insert with guard was admitted"
            | Cabol_midnight.Cabol_map_privacy_adapter.Outside_subset ->
                assert_failure "plain Uint64 insert fell outside instead of failing closed")));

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
            let _, abi, exec = lower_abi_exec map_insert_twice in
            (match
               Cabol_midnight.Direct_executor_template.validate_map_audit ~abi
                 ~exec
             with
            | Ok _ -> ()
            | Error e -> assert_failure ("audit rejected insert-twice: " ^ e.detail));
            assert_policy_refuses "narrow rejects insert-twice" abi exec;
            match
              Cabol_midnight.Product_service.prepare_legacy
                (Cabol_midnight.Midnight_ir.lower_program (parse map_insert_twice))
            with
            | Ok _ -> assert_failure "insert-twice admitted with flag=1"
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
            (* Reference-copy elimination (Exec_ir_emit) makes the
               insert keyWire the public-input wire directly, so the
               computed-key mutation prepends a pad-bytes evaluation
               into a fresh wire and points the insert key at it. *)
            let pad_step =
              `Assoc
                [
                  ("step", `String "eval");
                  ("into", `String "wire-0008");
                  ( "expr",
                    `Assoc
                      [ ("kind", `String "pad-bytes"); ("width", `Int 32) ] );
                ]
            in
            let insert_index =
              let indexed = List.mapi (fun i s -> (i, s)) body in
              fst
                (Option.get
                   (List.find_opt
                      (fun (_, s) ->
                        match s with
                        | `Assoc fields ->
                            List.assoc_opt "step" fields
                            = Some (`String "query-map-insert")
                        | _ -> false)
                      indexed))
            in
            let computed =
              List.mapi
                (fun i s ->
                  if i = insert_index then
                    set_step_field s "keyWire" (`String "wire-0008")
                  else s)
                body
            in
            let computed = pad_step :: computed in
            let with_wires =
              set_wires first (circuit_wires first @ [ const_bytes32_wire "wire-0008" ])
            in
            let mutated_circuit =
              set_transcript
                (set_body with_wires (`List computed))
                (transcript ~inputs:(circuit_inputs first)
                   ~queries:[ ("query-map-insert", 0, 1); ("query-map-read", 0, 3) ]
                   ~return_index:4)
            in
            let mutated =
              set_circuits exec (mutated_circuit :: List.tl circuits)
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
    "key rebinding refuses with flag 1" >:: (fun _ ->
        with_map_flag "1" (fun () ->
            let _, abi, exec = lower_abi_exec map_insert_read in
            let circuits = exec_circuits exec in
            let first = List.hd circuits in
            let body = circuit_body first in
            (* Overwrite the insert key wire with a constant after the
               insert: the broad audit tracks boundness only and admits
               the rebinding, but the narrow policy resolves each query
               at its own position under single assignment. Transcript is
               unchanged and stays truthful to the edited body. *)
            let rebound = ref_copy ~into:"wire-0001" ~src:"wire-0008" in
            let mutated_body = replace_step body 1 rebound in
            let with_wires =
              set_wires first (circuit_wires first @ [ const_bytes32_wire "wire-0008" ])
            in
            let mutated =
              set_circuits exec (set_body with_wires (`List mutated_body) :: List.tl circuits)
            in
            assert_audit_admits "key rebinding" abi mutated;
            assert_policy_refuses "key rebinding" abi mutated));
    "read result overwrite refuses with flag 1" >:: (fun _ ->
        with_map_flag "1" (fun () ->
            let _, abi, exec = lower_abi_exec map_insert_read in
            let circuits = exec_circuits exec in
            let first = List.hd circuits in
            let body = circuit_body first in
            (* Redefine the read destination after the read and return the
               overwritten wire: boundness-only audit admits, narrow
               single assignment refuses. Transcript rows point at the
               actual query and final-return positions. *)
            let overwrite = ref_copy ~into:"wire-0006" ~src:"wire-0002" in
            let mutated_body = body_prefix body 3 @ [ overwrite; List.nth body 3 ] in
            let mutated_circuit =
              set_transcript
                (set_body first (`List mutated_body))
                (transcript ~inputs:(circuit_inputs first)
                   ~queries:[ ("query-map-insert", 0, 0); ("query-map-read", 0, 2) ]
                   ~return_index:4)
            in
            let mutated = set_circuits exec (mutated_circuit :: List.tl circuits) in
            assert_audit_admits "read overwrite" abi mutated;
            assert_policy_refuses "read overwrite" abi mutated));
    "early return with live queries refuses with flag 1" >:: (fun _ ->
        with_map_flag "1" (fun () ->
            let _, abi, exec = lower_abi_exec map_insert_read in
            let circuits = exec_circuits exec in
            let first = List.hd circuits in
            let body = circuit_body first in
            (* Return the bound insert value before the read: the broad
               audit stops at the first return and admits the shape-valid
               tail as dead code, but the narrow policy requires exactly
               one return at the body end. Transcript rows point at the
               actual query and final-return positions. *)
            let early =
              `Assoc
                [
                  ("step", `String "return");
                  ("wire", `String "wire-0002");
                  ("returnType", `String "Uint<64>");
                  ("returnDescriptor", `String "d1");
                ]
            in
            let mutated_body = body_prefix body 1 @ [ early ] @ body_from body 1 in
            let mutated_circuit =
              set_transcript
                (set_body first (`List mutated_body))
                (transcript ~inputs:(circuit_inputs first)
                   ~queries:[ ("query-map-insert", 0, 0); ("query-map-read", 0, 3) ]
                   ~return_index:4)
            in
            let mutated = set_circuits exec (mutated_circuit :: List.tl circuits) in
            assert_audit_admits "early return" abi mutated;
            assert_policy_refuses "early return" abi mutated));
    "constant insert key refuses with flag 1" >:: (fun _ ->
        with_map_flag "1" (fun () ->
            let _, abi, exec = lower_abi_exec map_insert_read in
            let circuits = exec_circuits exec in
            let first = List.hd circuits in
            let body = circuit_body first in
            (* Point the insert key at constant metadata: the broad audit
               admits the bound constant wire, but the narrow policy
               requires each query origin to resolve to a public input.
               Transcript is unchanged and stays truthful. *)
            let insert = set_step_field (List.nth body 0) "keyWire" (`String "wire-0008") in
            let mutated_body = replace_step body 0 insert in
            let with_wires =
              set_wires first (circuit_wires first @ [ const_bytes32_wire "wire-0008" ])
            in
            let mutated =
              set_circuits exec (set_body with_wires (`List mutated_body) :: List.tl circuits)
            in
            assert_audit_admits "constant key" abi mutated;
            assert_policy_refuses "constant key" abi mutated));
    "constant insert value refuses with flag 1" >:: (fun _ ->
        with_map_flag "1" (fun () ->
            let _, abi, exec = lower_abi_exec map_insert_read in
            let circuits = exec_circuits exec in
            let first = List.hd circuits in
            let body = circuit_body first in
            (* Point the insert value at constant metadata: the broad audit
               admits the bound constant wire, but the narrow policy
               requires each query origin to resolve to a public input.
               Transcript is unchanged and stays truthful. *)
            let insert = set_step_field (List.nth body 0) "valueWire" (`String "wire-0009") in
            let mutated_body = replace_step body 0 insert in
            let with_wires =
              set_wires first (circuit_wires first @ [ const_u64_wire "wire-0009" ])
            in
            let mutated =
              set_circuits exec (set_body with_wires (`List mutated_body) :: List.tl circuits)
            in
            assert_audit_admits "constant value" abi mutated;
            assert_policy_refuses "constant value" abi mutated));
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

(* Deterministic defaults: clear ambient CABOL_MIDNIGHT_* admission and
   era/profile overrides so running this exe directly from a shell where
   e.g. CABOL_MIDNIGHT_MAP_READS=1 was exported still passes the
   "default off" tests without needing env -i. with_map_flag restores
   per-test values around each case. *)
let () =
  List.iter
    (fun key -> try Unix.putenv key "" with _ -> ())
    [
      "CABOL_MIDNIGHT_MAP_READS";
      "CABOL_MIDNIGHT_IR_MAJOR";
      "CABOL_MIDNIGHT_IR_MAJOR_VERSION";
      "CABOL_MIDNIGHT_IR_MINOR";
      "CABOL_MIDNIGHT_ZKIR_VERSION";
      "CABOL_MIDNIGHT_ZKIR_VERSION_OVERRIDE";
      "CABOL_MIDNIGHT_LEDGER_VERSION";
      "CABOL_MIDNIGHT_LEDGER_VERSION_OVERRIDE";
    ]

let () = run_test_tt_main tests
