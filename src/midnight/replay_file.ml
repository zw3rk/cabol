type artifact_kind =
  | Generated_invalid_profile
  | Proof_runner_wrapper
  | Proof_runner_raw
  | Direct_comparison_wrapper
  | Direct_comparison_raw
  | Unsupported

type file_result = {
  path : string;
  artifact_kind : artifact_kind;
  format : string option;
  status : string;
  exact_replay : bool;
  machine_diagnostic_count : int option;
  errors : string list;
}

type result = {
  input_path : string;
  files : file_result list;
  supported_count : int;
  valid_count : int;
  invalid_count : int;
  skipped_count : int;
}

let artifact_kind_to_string = function
  | Generated_invalid_profile -> "generated-invalid-profile"
  | Proof_runner_wrapper -> "proof-runner-wrapper"
  | Proof_runner_raw -> "proof-runner-raw"
  | Direct_comparison_wrapper -> "direct-comparison-wrapper"
  | Direct_comparison_raw -> "direct-comparison-raw"
  | Unsupported -> "unsupported"

let field name = function
  | `Assoc fields -> List.assoc_opt name fields
  | _ -> None

let rec json_path json = function
  | [] -> Some json
  | name :: rest -> (
      match field name json with
      | None -> None
      | Some child -> json_path child rest)

let string_path json path =
  match json_path json path with Some (`String value) -> Some value | _ -> None

let int_path json path =
  match json_path json path with Some (`Int value) -> Some value | _ -> None

let bool_path json path =
  match json_path json path with Some (`Bool value) -> Some value | _ -> None

let list_path json path =
  match json_path json path with Some (`List values) -> Some values | _ -> None

let value_path json path = json_path json path

let string_list_path json path =
  match list_path json path with
  | None -> None
  | Some values ->
      let rec collect acc = function
        | [] -> Some (List.rev acc)
        | `String value :: rest -> collect (value :: acc) rest
        | _ :: _ -> None
      in
      collect [] values

let add_error errors message = message :: errors

let require_string json path expected errors =
  match string_path json path with
  | Some actual when String.equal actual expected -> errors
  | Some actual ->
      add_error errors
        (Printf.sprintf "%s expected %S, got %S" (String.concat "." path)
           expected actual)
  | None ->
      add_error errors
        (Printf.sprintf "%s expected string %S" (String.concat "." path)
           expected)

let require_int json path expected errors =
  match int_path json path with
  | Some actual when actual = expected -> errors
  | Some actual ->
      add_error errors
        (Printf.sprintf "%s expected %d, got %d" (String.concat "." path)
           expected actual)
  | None ->
      add_error errors
        (Printf.sprintf "%s expected integer %d" (String.concat "." path)
           expected)

let require_bool json path expected errors =
  match bool_path json path with
  | Some actual when actual = expected -> errors
  | Some actual ->
      add_error errors
        (Printf.sprintf "%s expected %b, got %b" (String.concat "." path)
           expected actual)
  | None ->
      add_error errors
        (Printf.sprintf "%s expected boolean %b" (String.concat "." path)
           expected)

let require_bool_present json path errors =
  match bool_path json path with
  | Some _ -> errors
  | None ->
      add_error errors
        (Printf.sprintf "%s expected boolean" (String.concat "." path))

let require_string_present json path errors =
  match string_path json path with
  | Some _ -> errors
  | None ->
      add_error errors
        (Printf.sprintf "%s expected string" (String.concat "." path))

let require_string_one_of json path expected_values errors =
  match string_path json path with
  | Some actual when List.exists (String.equal actual) expected_values ->
      errors
  | Some actual ->
      add_error errors
        (Printf.sprintf "%s expected one of [%s], got %S"
           (String.concat "." path)
           (String.concat ", " (List.map (Printf.sprintf "%S") expected_values))
           actual)
  | None ->
      add_error errors
        (Printf.sprintf "%s expected one of [%s]"
           (String.concat "." path)
           (String.concat ", " (List.map (Printf.sprintf "%S") expected_values)))

let require_list json path errors =
  match list_path json path with
  | Some values -> (values, errors)
  | None ->
      ( [],
        add_error errors
          (Printf.sprintf "%s expected array" (String.concat "." path)) )

let require_present json path errors =
  match value_path json path with
  | Some `Null | None ->
      add_error errors
        (Printf.sprintf "%s expected value" (String.concat "." path))
  | Some _ -> errors

let require_machine_diagnostic_rows ~layer ~location_kind ~artifact json errors =
  let rows, errors = require_list json [ "machineDiagnostics" ] errors in
  let errors =
    match int_path json [ "machineDiagnosticCount" ] with
    | Some count when count = List.length rows -> errors
    | Some count ->
        add_error errors
          (Printf.sprintf "machineDiagnosticCount expected %d, got %d"
             (List.length rows) count)
    | None -> add_error errors "machineDiagnosticCount expected integer"
  in
  rows
  |> List.fold_left
       (fun errors row ->
         errors
         |> require_string row [ "target" ] "MIDNIGHT-ZKIR-V1"
         |> require_string row [ "backendMode" ] "official-direct-zkir"
         |> require_string row [ "layer" ] layer
         |> require_string row [ "locationKind" ] location_kind
         |> require_string row [ "location"; "kind" ] location_kind
         |> require_string row [ "location"; "artifact" ] artifact)
       errors

let require_bool_paths_equal json left right errors =
  match (bool_path json left, bool_path json right) with
  | Some expected, Some actual when Bool.equal expected actual -> errors
  | Some expected, Some actual ->
      add_error errors
        (Printf.sprintf "%s expected %b from %s, got %b"
           (String.concat "." right) expected (String.concat "." left) actual)
  | Some expected, None ->
      add_error errors
        (Printf.sprintf "%s expected boolean %b from %s"
           (String.concat "." right) expected (String.concat "." left))
  | None, Some _ ->
      add_error errors
        (Printf.sprintf "%s expected source boolean"
           (String.concat "." left))
  | None, None ->
      add_error errors
        (Printf.sprintf "%s and %s expected booleans"
           (String.concat "." left) (String.concat "." right))

let require_string_paths_equal json left right errors =
  match (string_path json left, string_path json right) with
  | Some expected, Some actual when String.equal expected actual -> errors
  | Some expected, Some actual ->
      add_error errors
        (Printf.sprintf "%s expected %S from %s, got %S"
           (String.concat "." right) expected (String.concat "." left) actual)
  | Some expected, None ->
      add_error errors
        (Printf.sprintf "%s expected string %S from %s"
           (String.concat "." right) expected (String.concat "." left))
  | None, Some _ ->
      add_error errors
        (Printf.sprintf "%s expected source string"
           (String.concat "." left))
  | None, None ->
      add_error errors
        (Printf.sprintf "%s and %s expected strings"
           (String.concat "." left) (String.concat "." right))

let require_machine_diagnostic_skeleton_rows rows errors =
  rows
  |> List.fold_left
       (fun errors row ->
         errors
         |> require_string_present row [ "phase" ]
         |> require_string_present row [ "layer" ]
         |> require_string_present row [ "code" ]
         |> require_string_present row [ "locationKind" ]
         |> require_string_present row [ "location"; "kind" ])
       errors

let collapse_source_whitespace text =
  let buffer = Buffer.create (String.length text) in
  let pending_space = ref false in
  String.iter
    (fun ch ->
      match ch with
      | ' ' | '\t' | '\r' | '\n' ->
          if Buffer.length buffer > 0 then pending_space := true
      | _ ->
          if !pending_space then (
            Buffer.add_char buffer ' ';
            pending_space := false);
          Buffer.add_char buffer (Char.uppercase_ascii ch))
    text;
  Buffer.contents buffer |> String.trim

let string_contains haystack needle =
  let haystack_len = String.length haystack in
  let needle_len = String.length needle in
  if needle_len = 0 then true
  else if needle_len > haystack_len then false
  else
    let rec loop index =
      if index + needle_len > haystack_len then false
      else if String.sub haystack index needle_len = needle then true
      else loop (index + 1)
    in
    loop 0

let source_construct_present source construct =
  let normalized_source = collapse_source_whitespace source in
  let normalized_construct = collapse_source_whitespace construct in
  normalized_construct <> ""
  && string_contains normalized_source normalized_construct

let source_span_of_parse_error error =
  `Assoc
    [
      ("kind", `String "parse-error");
      ("filename", `String error.Cabol_parser.Parse.filename);
      ("lineStart", `Int error.line);
      ("lineEnd", `Int error.line);
      ("columnStart", `Int error.column);
      ("columnEnd", `Int (error.column + 1));
      ( "diagnosticCode",
        match error.Cabol_parser.Parse.diagnostic_code with
        | Some code -> `String code
        | None -> `Null );
    ]

let source_span_of_midnight_diagnostic
    (diagnostic : Midnight_ir.diagnostic) =
  let loc = diagnostic.loc in
  `Assoc
    [
      ("kind", `String "midnight-ir-diagnostic");
      ("filename", `String loc.filename);
      ("lineStart", `Int loc.line_start);
      ("lineEnd", `Int loc.line_end);
      ("columnStart", `Int loc.col_start);
      ("columnEnd", `Int loc.col_end);
      ("diagnosticCode", `String diagnostic.code);
    ]

let source_span_of_validation_error
    (error : Cabol_validation.Validator.validation_error) =
  let loc = error.location in
  `Assoc
    [
      ("kind", `String "frontend-validation-diagnostic");
      ("filename", `String loc.filename);
      ("lineStart", `Int loc.line_start);
      ("lineEnd", `Int loc.line_end);
      ("columnStart", `Int loc.col_start);
      ("columnEnd", `Int loc.col_end);
      ("diagnosticCode", `String error.code);
    ]

let source_machine_diagnostic_json ~phase ~layer ~code ~source_span
    ~source_construct ~source_construct_present =
  `Assoc
    [
      ("phase", `String phase);
      ("layer", `String layer);
      ("code", `String code);
      ("locationKind", `String "source-span");
      ("location", source_span);
      ("sourceSpan", source_span);
      ("sourceConstruct", `String source_construct);
      ("sourceConstructPresent", `Bool source_construct_present);
    ]

let source_machine_diagnostic_json_for_parse_error ~phase ~source
    ~source_construct error =
  let code =
    match error.Cabol_parser.Parse.diagnostic_code with
    | Some code -> code
    | None -> "<missing-parser-code>"
  in
  source_machine_diagnostic_json ~phase ~layer:"parser" ~code
    ~source_span:(source_span_of_parse_error error)
    ~source_construct
    ~source_construct_present:(source_construct_present source source_construct)

let source_machine_diagnostic_json_for_midnight_diagnostic ~phase ~source
    ~source_construct (diagnostic : Midnight_ir.diagnostic) =
  source_machine_diagnostic_json ~phase ~layer:"lowerer"
    ~code:diagnostic.code
    ~source_span:(source_span_of_midnight_diagnostic diagnostic)
    ~source_construct
    ~source_construct_present:(source_construct_present source source_construct)

let source_machine_diagnostic_json_for_validation_error ~phase ~source
    ~source_construct (error : Cabol_validation.Validator.validation_error) =
  source_machine_diagnostic_json ~phase ~layer:"validation" ~code:error.code
    ~source_span:(source_span_of_validation_error error)
    ~source_construct
    ~source_construct_present:(source_construct_present source source_construct)

let source_replay_filename payload =
  match string_path payload [ "contractName" ] with
  | Some contract_name -> contract_name ^ ".invalid.generated.cabol"
  | None -> "generated-invalid-source.invalid.generated.cabol"

let missing_required_string path =
  Printf.sprintf "%s expected string for exact source replay"
    (String.concat "." path)

let missing_required_list path =
  Printf.sprintf "%s expected array for exact source replay"
    (String.concat "." path)

let generated_source_replay_diagnostics json payload =
  let missing =
    [
      ( string_path json [ "expectedFailure"; "phase" ],
        [ "expectedFailure"; "phase" ] );
      ( string_path json [ "expectedFailure"; "code" ],
        [ "expectedFailure"; "code" ] );
      ( string_path json [ "expectedFailure"; "sourceConstruct" ],
        [ "expectedFailure"; "sourceConstruct" ] );
      (string_path json [ "replayKind" ], [ "replayKind" ]);
      (string_path payload [ "source" ], [ "payload"; "source" ]);
    ]
    |> List.filter_map (function
         | Some _, _ -> None
         | None, path -> Some (missing_required_string path))
  in
  let persisted =
    match list_path json [ "machineDiagnostics" ] with
    | Some rows -> Ok rows
    | None -> Error (missing_required_list [ "machineDiagnostics" ])
  in
  match
    ( missing,
      persisted,
      string_path json [ "expectedFailure"; "phase" ],
      string_path json [ "expectedFailure"; "code" ],
      string_path json [ "expectedFailure"; "sourceConstruct" ],
      string_path json [ "replayKind" ],
      string_path payload [ "source" ] )
  with
  | [], Ok persisted, Some expected_phase, Some expected_code,
    Some source_construct, Some replay_kind, Some source ->
      let filename = source_replay_filename payload in
      let parse_result = Cabol_parser.Parse.parse_string ~filename source in
      let expected_lowerer_codes =
        match string_list_path payload [ "expectedLowererDiagnosticCodes" ] with
        | Some [] | None -> [ expected_code ]
        | Some values -> values
      in
      let regenerated =
        match (replay_kind, parse_result) with
        | "parser", Cabol_parser.Parse.Error error -> (
            match error.diagnostic_code with
            | Some actual when String.equal actual expected_code ->
                Ok
                  [
                    source_machine_diagnostic_json_for_parse_error
                      ~phase:expected_phase ~source ~source_construct error;
                  ]
            | Some actual ->
                Error
                  [
                    Printf.sprintf
                      "parser exact replay expected diagnostic %S, got %S"
                      expected_code actual;
                  ]
            | None ->
                Error
                  [
                    Printf.sprintf
                      "parser exact replay expected diagnostic %S, got <none>"
                      expected_code;
                  ])
        | "parser", Cabol_parser.Parse.Ok _ ->
            Error [ "source exact replay parsed, expected parser failure" ]
        | "lowerer", Cabol_parser.Parse.Error error ->
            Error
              [
                Printf.sprintf
                  "source exact replay failed in parser with %s, expected lowerer failure"
                  (Option.value error.diagnostic_code ~default:"<none>");
              ]
        | "lowerer", Cabol_parser.Parse.Ok parsed ->
            let ir = Midnight_ir.lower_program parsed in
            let find_diagnostic code =
              match
                List.find_opt
                  (fun (diagnostic : Midnight_ir.diagnostic) ->
                    String.equal diagnostic.code code)
                  ir.diagnostics
              with
              | Some diagnostic -> Ok diagnostic
              | None ->
                  let actual =
                    ir.diagnostics
                    |> List.map (fun (diagnostic : Midnight_ir.diagnostic) ->
                           diagnostic.code)
                    |> String.concat ", "
                  in
                  Error
                    (Printf.sprintf
                       "lowerer exact replay expected diagnostic %S, got [%s]"
                       code actual)
            in
            let rec collect acc = function
              | [] -> Ok (List.rev acc)
              | code :: rest -> (
                  match find_diagnostic code with
                  | Error msg -> Error [ msg ]
                  | Ok diagnostic ->
                      let row =
                        source_machine_diagnostic_json_for_midnight_diagnostic
                          ~phase:expected_phase ~source ~source_construct
                          diagnostic
                      in
                      collect (row :: acc) rest)
            in
            collect [] expected_lowerer_codes
        | "validation", Cabol_parser.Parse.Error error ->
            Error
              [
                Printf.sprintf
                  "source exact replay failed in parser with %s, expected validation failure"
                  (Option.value error.diagnostic_code ~default:"<none>");
              ]
        | "validation", Cabol_parser.Parse.Ok parsed -> (
            match Cabol_validation.Validator.validate_program parsed with
            | Cabol_validation.Validator.Valid ->
                Error [ "source exact replay passed validation" ]
            | Cabol_validation.Validator.Invalid errors -> (
                match
                  List.find_opt
                    (fun
                      (error : Cabol_validation.Validator.validation_error)
                    -> String.equal error.code expected_code)
                    errors
                with
                | Some error ->
                    Ok
                      [
                        source_machine_diagnostic_json_for_validation_error
                          ~phase:expected_phase ~source ~source_construct
                          error;
                      ]
                | None ->
                    let actual =
                      errors
                      |> List.map
                           (fun
                             (error :
                               Cabol_validation.Validator.validation_error)
                           -> error.code)
                      |> String.concat ", "
                    in
                    Error
                      [
                        Printf.sprintf
                          "validation exact replay expected diagnostic %S, got [%s]"
                          expected_code actual;
                      ]))
        | other, _ ->
            Error
              [
                Printf.sprintf
                  "source exact replay expected replayKind parser, validation, or lowerer, got %S"
                  other;
              ]
      in
      (match regenerated with
      | Error errors -> (false, errors)
      | Ok rows when rows = persisted -> (true, [])
      | Ok rows ->
          ( false,
            [
              Printf.sprintf
                "source exact replay machine diagnostics changed: expected %s got %s"
                (Yojson.Safe.to_string (`List persisted))
                (Yojson.Safe.to_string (`List rows));
            ] ))
  | missing, Error err, _, _, _, _, _ -> (false, missing @ [ err ])
  | missing, Ok _, _, _, _, _, _ -> (false, missing)

let non_source_machine_diagnostic_json ~phase ~layer ~code ~location_kind
    ~location ~source_construct =
  `Assoc
    [
      ("phase", `String phase);
      ("layer", `String layer);
      ("code", `String code);
      ("locationKind", `String location_kind);
      ("location", location);
      ("sourceConstruct", `String source_construct);
      ("sourceConstructPresent", `Bool false);
    ]

let sha256_status_json ~name content =
  `Assoc
    [
      ("name", `String name);
      ("byteLength", `Int (String.length content));
      ("nonEmpty", `Bool (String.length content > 0));
      ("contentDigest", `String (Backend.sha256_hex content));
      ("digestAlgorithm", `String "sha256");
    ]

let json_sha256_status_json ~name json =
  sha256_status_json ~name (Yojson.Safe.to_string json)

let map_lookup_selected_key_hex =
  "000102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f"

let map_lookup_missing_selected_key_hex =
  String.concat "" (List.init 32 (fun _ -> "ff"))

let map_lookup_extra_key_hex =
  String.concat "" (List.init 32 (fun _ -> "7f"))

let map_lookup_wrong_selected_entry_material_digest =
  String.concat "" (List.init 32 (fun _ -> "ee"))

let map_lookup_selected_entry_material_mismatch_fields map_name =
  [
    ( "derivedProofInputs",
      `List
        [
          `Assoc
            [
              ( "derivationKind",
                `String "map-lookup-selected-entry-commitment" );
              ("mapName", `String map_name);
              ( "selectedEntryCommitmentMaterialDigest",
                `String map_lookup_wrong_selected_entry_material_digest );
              ( "selectedEntryCommitmentMaterialDigestAlgorithm",
                `String "sha256-adapter-selected-entry-material-v1" );
            ];
        ] );
  ]

let ledger_map_lookup_source =
  {|
IDENTIFICATION DIVISION.
CONTRACT-ID. LEDGER-MAP-LOOKUP.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
LEDGER-STORAGE SECTION.
01 BALANCES MAP-OF BYTESTRING TO INTEGER.

LINKAGE SECTION.
01 LOOKUP-INPUTS.
   05 ACCOUNT-KEY OCTET-VECTOR LENGTH 32.

PROCEDURE DIVISION.
ENTRY-POINT LOOKUP-BALANCE USING ACCOUNT-KEY.
    GOBACK RETURNING BALANCES(ACCOUNT-KEY).

END CONTRACT LEDGER-MAP-LOOKUP.
|}

(* Lane M3/replay (2026-10-05): the map-read-js positive-transcript
   fixture, verbatim from test/golden/midnight/map_read_js/map_read_js.cabol
   (the Lane M2a/M2b read_balance circuit — the transcript-bound
   dup/idx/idx/popeq map read). *)
let map_read_js_source =
  {|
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

let privacy_bulletin_board_source =
  {|
IDENTIFICATION DIVISION.
CONTRACT-ID. PRIVACY-BULLETIN-BOARD.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.

WORKING-STORAGE SECTION.
01  DOMAIN-SEPARATOR      OCTET-VECTOR LENGTH 10
                           VALUE "bboard:pk:".

LEDGER-STORAGE SECTION.
01  BOARD-PUBLIC-STATE.
    05  BOARD-STATUS        PIC 9 VALUE 0.
        88  STATUS-VACANT   VALUE 0.
        88  STATUS-OCCUPIED VALUE 1.
    05  CURRENT-MESSAGE     PIC X(64) VALUE SPACES.
    05  AUTHOR-PUBLIC-KEY   OCTET-VECTOR LENGTH 32 VALUE LOW-VALUES.

WITNESS-STORAGE SECTION.
01  LOCAL-USER-SECRETS.
    05  SECRET-KEY          OCTET-VECTOR LENGTH 32.
    05  DERIVED-KEY         OCTET-VECTOR LENGTH 32.

LINKAGE SECTION.
01  POST-INPUTS.
    05  PASSING-MESSAGE     PIC X(64).

PROCEDURE DIVISION.

ENTRY-POINT POST-MESSAGE USING PASSING-MESSAGE.
    IF NOT STATUS-VACANT
        REJECT-TRANSACTION
            BECAUSE "BOARD IS OCCUPIED"
            CODE "BB-POST-001"
    END-IF.

    CALL "GET-LOCAL-WITNESS"
        RETURNING SECRET-KEY.

    MOVE FUNCTION PERSISTENT-HASH(DOMAIN-SEPARATOR, SECRET-KEY)
        TO DERIVED-KEY.

    MOVE 1 TO BOARD-STATUS WITH DISCLOSURE.
    MOVE PASSING-MESSAGE TO CURRENT-MESSAGE WITH DISCLOSURE.
    MOVE DERIVED-KEY TO AUTHOR-PUBLIC-KEY WITH DISCLOSURE.

    EXIT-CIRCUIT.

ENTRY-POINT CLEAR-MESSAGE.
    IF NOT STATUS-OCCUPIED
        REJECT-TRANSACTION
            BECAUSE "BOARD IS VACANT"
            CODE "BB-CLEAR-001"
    END-IF.

    CALL "GET-LOCAL-WITNESS"
        RETURNING SECRET-KEY.

    MOVE FUNCTION PERSISTENT-HASH(DOMAIN-SEPARATOR, SECRET-KEY)
        TO DERIVED-KEY.

    IF DERIVED-KEY NOT EQUAL AUTHOR-PUBLIC-KEY
        REJECT-TRANSACTION
            BECAUSE "NOT THE AUTHOR"
            CODE "BB-AUTH-001"
    END-IF.

    MOVE 0 TO BOARD-STATUS WITH DISCLOSURE.
    MOVE SPACES TO CURRENT-MESSAGE WITH DISCLOSURE.
    MOVE LOW-VALUES TO AUTHOR-PUBLIC-KEY WITH DISCLOSURE.

    EXIT-CIRCUIT.

END CONTRACT PRIVACY-BULLETIN-BOARD.
|}

let ledger_map_proof_output_source =
  {|
IDENTIFICATION DIVISION.
CONTRACT-ID. LEDGER-MAP-PROOF-OUTPUT.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
LEDGER-STORAGE SECTION.
01 BALANCES MAP-OF BYTESTRING TO INTEGER.

LINKAGE SECTION.
01 SET-BALANCE-INPUTS.
   05 ACCOUNT-KEY-A OCTET-VECTOR LENGTH 32.
   05 ACCOUNT-KEY-B OCTET-VECTOR LENGTH 32.

PROCEDURE DIVISION.
ENTRY-POINT SET-BALANCE USING ACCOUNT-KEY-A ACCOUNT-KEY-B.
    ADD 7 TO BALANCES(ACCOUNT-KEY-A) WITH DISCLOSURE.
    ADD 9 TO BALANCES(ACCOUNT-KEY-B) WITH DISCLOSURE.
    EXIT-CIRCUIT.

END CONTRACT LEDGER-MAP-PROOF-OUTPUT.
|}

let replay_fixture_ir ~fixture_name ~filename source =
  match Cabol_parser.Parse.parse_string ~filename source with
  | Cabol_parser.Parse.Error error ->
      Error
        [
          Printf.sprintf "%s exact replay fixture failed to parse with %s"
            fixture_name
            (Option.value error.diagnostic_code ~default:"<none>");
        ]
  | Cabol_parser.Parse.Ok program -> (
      match Cabol_validation.Validator.validate_program program with
      | Cabol_validation.Validator.Invalid errors ->
          Error
            [
              Printf.sprintf
                "%s exact replay fixture failed validation with [%s]"
                fixture_name
                (errors
                |> List.map
                     (fun
                       (error : Cabol_validation.Validator.validation_error)
                     -> error.code)
                |> String.concat ", ");
            ]
      | Cabol_validation.Validator.Valid ->
          let ir = Midnight_ir.lower_program program in
          if ir.diagnostics = [] then Ok ir
          else
            Error
              [
                Printf.sprintf
                  "%s exact replay fixture lowered with diagnostics [%s]"
                  fixture_name
                  (ir.diagnostics
                  |> List.map (fun (diagnostic : Midnight_ir.diagnostic) ->
                         diagnostic.code)
                  |> String.concat ", ");
              ])

let ledger_map_lookup_ir () =
  replay_fixture_ir ~fixture_name:"ledger-map-lookup"
    ~filename:"ledger_map_lookup.generated.cabol" ledger_map_lookup_source

let privacy_bulletin_board_ir () =
  replay_fixture_ir ~fixture_name:"privacy-bulletin-board"
    ~filename:"privacy_bulletin_board.generated.cabol"
    privacy_bulletin_board_source

let ledger_map_proof_output_ir () =
  replay_fixture_ir ~fixture_name:"ledger-map-proof-output"
    ~filename:"ledger_map_proof_output.generated.cabol"
    ledger_map_proof_output_source

let midnight_abi_of_ir ir =
  Backend.midnight_abi_json ~backend_mode:Backend.Official_direct_zkir ir

let ledger_map_lookup_artifacts () =
  match ledger_map_lookup_ir () with
  | Error errors -> Error errors
  | Ok ir ->
      let midnight_abi = midnight_abi_of_ir ir in
      let official_text = Direct_zkir_emit.render_official_text ir in
      Ok (midnight_abi, official_text)

let map_read_js_ir () =
  replay_fixture_ir ~fixture_name:"map-read-js"
    ~filename:"map_read_js.generated.cabol" map_read_js_source

let map_read_js_artifacts () =
  match map_read_js_ir () with
  | Error errors -> Error errors
  | Ok ir ->
      let midnight_abi = midnight_abi_of_ir ir in
      let official_text = Direct_zkir_emit.render_official_text ir in
      Ok (midnight_abi, official_text)

let privacy_bulletin_board_abi () =
  match privacy_bulletin_board_ir () with
  | Error errors -> Error errors
  | Ok ir -> Ok (midnight_abi_of_ir ir)

let ledger_map_proof_output_artifacts () =
  match ledger_map_proof_output_ir () with
  | Error errors -> Error errors
  | Ok ir ->
      let midnight_abi = midnight_abi_of_ir ir in
      let required_count, ledger_count, map_count, return_count, output_contract =
        Backend.official_proof_runner_output_contract_json midnight_abi
      in
      if required_count = 2 && ledger_count = 0 && map_count = 2
         && return_count = 0
      then Ok (midnight_abi, output_contract)
      else
        Error
          [
            Printf.sprintf
              "ledger-map-proof-output exact replay expected proof-output counts 2/0/2/0, got %d/%d/%d/%d"
              required_count ledger_count map_count return_count;
          ]

let replay_row_normalized_name row =
  match string_path row [ "compactName" ] with
  | Some name -> Some (Input_adapter.normalized_name name)
  | None -> None

let replay_find_circuit_row label abi circuit_name =
  match list_path abi [ "inputAdapterContract"; "circuits" ] with
  | None -> Error [ label ^ " ABI missing inputAdapterContract.circuits" ]
  | Some circuits -> (
      let wanted = Input_adapter.normalized_name circuit_name in
      match
        circuits
        |> List.filter (fun row ->
               match replay_row_normalized_name row with
               | Some name -> String.equal name wanted
               | None -> false)
      with
      | [ row ] -> Ok row
      | [] -> Error [ label ^ " ABI circuit row not found: " ^ circuit_name ]
      | _ :: _ :: _ ->
          Error [ label ^ " ABI circuit row is ambiguous: " ^ circuit_name ])

let replay_find_section_row label section name circuit =
  match list_path circuit [ section ] with
  | None -> Error [ label ^ " ABI circuit missing section " ^ section ]
  | Some rows -> (
      let wanted = Input_adapter.normalized_name name in
      match
        rows
        |> List.filter (fun row ->
               match replay_row_normalized_name row with
               | Some row_name -> String.equal row_name wanted
               | None -> false)
      with
      | [ row ] -> Ok row
      | [] ->
          Error
            [
              Printf.sprintf "%s ABI %s row not found: %s" label section name;
            ]
      | _ :: _ :: _ ->
          Error
            [
              Printf.sprintf "%s ABI %s row is ambiguous: %s" label section
                name;
            ])

let replay_map_lookup_selected_key_name label circuit =
  match list_path circuit [ "mapLookupEvidence" ] with
  | Some [ evidence ] -> (
      match string_path evidence [ "selectedKey"; "compact" ] with
      | Some name -> Ok name
      | None ->
          Error [ label ^ " mapLookupEvidence row missing selectedKey.compact" ]
      )
  | Some [] -> Error [ label ^ " mapLookupEvidence row missing" ]
  | Some _ -> Error [ label ^ " mapLookupEvidence row is ambiguous" ]
  | None -> Error [ label ^ " ABI circuit missing mapLookupEvidence" ]

let replay_boundary_kind_value label boundary =
  match string_path boundary [ "boundaryKind" ] with
  | Some kind -> Ok kind
  | None -> Error [ label ^ " ABI boundary missing boundaryKind" ]

let replay_exact_bytes_for_boundary boundary bytes_hex =
  let exact =
    match int_path boundary [ "exactByteLength" ] with
    | Some width -> width
    | None -> String.length bytes_hex / 2
  in
  if String.length bytes_hex = exact * 2 then bytes_hex
  else
    let fill =
      if String.length bytes_hex >= 2 then String.sub bytes_hex 0 2
      else "00"
    in
    String.concat "" (List.init exact (fun _ -> fill))

let replay_wrong_domain_value_for_abi_boundary label boundary =
  match replay_boundary_kind_value label boundary with
  | Error errors -> Error errors
  | Ok "bytes" -> Ok (`Assoc [ ("integer", `String "10") ])
  | Ok "uint" | Ok "field" ->
      Ok
        (`Assoc
          [
            ( "bytesHex",
              `String (String.concat "" (List.init 32 (fun _ -> "75"))) );
          ])
  | Ok "boolean" -> Ok (`Assoc [ ("integer", `String "1") ])
  | Ok "vector" | Ok "map" -> Ok (`Assoc [ ("integer", `String "10") ])
  | Ok "unit" ->
      Error [ label ^ " unit ABI boundary has no wrong-domain value" ]
  | Ok kind -> Error [ label ^ " unsupported ABI boundary kind " ^ kind ]

let replay_vector_element_values label ?bytes_hex ~integer ~boolean_value count
    element_type =
  let element_boundary kind =
    `Assoc
      ([ ("boundaryKind", `String kind); ("compactType", `String element_type) ]
      @
      match Backend.bytes_length_of_compact_type element_type with
      | Some width -> [ ("exactByteLength", `Int width) ]
      | None -> [])
  in
  let element_result =
    match Backend.boundary_kind element_type with
    | "bytes" ->
        let bytes_hex =
          replay_exact_bytes_for_boundary
            (element_boundary "bytes")
            (Option.value bytes_hex
               ~default:(String.concat "" (List.init 32 (fun _ -> "41"))))
        in
        Ok (`Assoc [ ("bytesHex", `String bytes_hex) ])
    | "uint" | "field" -> Ok (`Assoc [ ("integer", `String integer) ])
    | "boolean" -> Ok (`Assoc [ ("boolean", `Bool boolean_value) ])
    | kind ->
        Error
          [
            label ^ " unsupported ABI vector element kind " ^ kind ^ " ("
            ^ element_type ^ ")";
          ]
  in
  match element_result with
  | Error _ as error -> error
  | Ok element -> Ok (List.init count (fun _ -> element))

let rec replay_value_for_abi_boundary label ?bytes_hex ?(integer = "10")
    ?(boolean_value = true) ?(duplicate_map_key = false)
    ?(selected_map_value_wrong_domain = false)
    ?(omit_selected_map_value = false) boundary =
  match replay_boundary_kind_value label boundary with
  | Error errors -> Error errors
  | Ok "bytes" ->
      let bytes_hex =
        replay_exact_bytes_for_boundary boundary
          (Option.value bytes_hex
             ~default:(String.concat "" (List.init 32 (fun _ -> "41"))))
      in
      Ok (`Assoc [ ("bytesHex", `String bytes_hex) ])
  | Ok "uint" | Ok "field" ->
      Ok (`Assoc [ ("integer", `String integer) ])
  | Ok "boolean" -> Ok (`Assoc [ ("boolean", `Bool boolean_value) ])
  | Ok "vector" -> (
      match
        ( int_path boundary [ "occursCount" ],
          string_path boundary [ "vectorElementType" ] )
      with
      | Some count, Some element_type when count >= 0 -> (
          match
            replay_vector_element_values label ?bytes_hex ~integer
              ~boolean_value count element_type
          with
          | Ok elements -> Ok (`Assoc [ ("vectorElements", `List elements) ])
          | Error _ as error -> error)
      | _ ->
          Error
            [
              label
              ^ " ABI vector boundary missing occursCount/vectorElementType";
            ])
  | Ok "unit" -> Ok (`Assoc [ ("unit", `String "unit") ])
  | Ok "map" -> (
      match json_path boundary [ "mapBoundary" ] with
      | None -> Error [ label ^ " ABI map boundary missing mapBoundary" ]
      | Some map_boundary -> (
          match
            ( json_path map_boundary [ "key" ],
              json_path map_boundary [ "value" ] )
          with
          | None, _ -> Error [ label ^ " ABI map boundary missing key" ]
          | _, None -> Error [ label ^ " ABI map boundary missing value" ]
          | Some key_boundary, Some value_boundary ->
              let bind result f =
                match result with Ok value -> f value | Error _ as error -> error
              in
              let selected_key_hex =
                Option.value bytes_hex ~default:map_lookup_selected_key_hex
              in
              let other_key_hex =
                if duplicate_map_key then String.uppercase_ascii selected_key_hex
                else if String.equal selected_key_hex map_lookup_extra_key_hex then
                  String.concat "" (List.init 32 (fun _ -> "8f"))
                else map_lookup_extra_key_hex
              in
              bind
                (replay_value_for_abi_boundary label ~bytes_hex:selected_key_hex
                   ~integer:"7" key_boundary)
                (fun selected_key ->
                  bind
                    (if selected_map_value_wrong_domain then
                       replay_wrong_domain_value_for_abi_boundary label
                         value_boundary
                     else
                       replay_value_for_abi_boundary label
                         ~bytes_hex:
                           (String.concat "" (List.init 32 (fun _ -> "41")))
                         ~integer value_boundary)
                    (fun selected_value ->
                      bind
                        (replay_value_for_abi_boundary label
                           ~bytes_hex:other_key_hex ~integer:"8" key_boundary)
                        (fun other_key ->
                          bind
                            (replay_value_for_abi_boundary label
                               ~bytes_hex:
                                 (String.concat ""
                                    (List.init 32 (fun _ -> "42")))
                               ~integer:"11" value_boundary)
                            (fun other_value ->
                              let selected_entry =
                                [
                                  Some ("key", selected_key);
                                  (if omit_selected_map_value then None
                                   else Some ("value", selected_value));
                                ]
                                |> List.filter_map Fun.id
                              in
                              Ok
                                (`Assoc
                                  [
                                    ( "mapEntries",
                                      `List
                                        [
                                          `Assoc selected_entry;
                                          `Assoc
                                            [
                                              ("key", other_key);
                                              ("value", other_value);
                                            ];
                                        ] );
                                  ])))))))
  | Ok kind -> Error [ label ^ " unsupported ABI boundary kind " ^ kind ]

let map_lookup_fail_closed_replay_input_for ?(include_ledger_snapshot = true)
    ?(include_selected_key = true) ?(extra_top_level_fields = [])
    ?(selected_key_hex = map_lookup_selected_key_hex) ?map_key_hex
    ?(duplicate_map_key = false) ?(selected_map_value_wrong_domain = false)
    ?(omit_selected_map_value = false)
    ~contract_name ~circuit_name ~map_name abi =
  let label = "map lookup fail-closed replay input " ^ circuit_name in
  match replay_find_circuit_row label abi circuit_name with
  | Error errors -> Error errors
  | Ok circuit -> (
      match replay_map_lookup_selected_key_name label circuit with
      | Error errors -> Error errors
      | Ok selected_key_name -> (
          match
            ( replay_find_section_row label "entryArguments" selected_key_name
                circuit,
              replay_find_section_row label "ledgerSnapshots" map_name circuit )
          with
          | Error errors, _ | _, Error errors -> Error errors
          | Ok selected_key_boundary, Ok map_boundary -> (
              let map_key_hex = Option.value map_key_hex ~default:selected_key_hex in
              match
                ( replay_value_for_abi_boundary label ~bytes_hex:selected_key_hex
                    ~integer:"7" selected_key_boundary,
                  replay_value_for_abi_boundary label ~bytes_hex:map_key_hex
                    ~integer:"10" ~duplicate_map_key
                    ~selected_map_value_wrong_domain ~omit_selected_map_value
                    map_boundary )
              with
              | Error errors, _ | _, Error errors -> Error errors
              | Ok selected_key_value, Ok map_value ->
                  let replay_json =
                    `Assoc
                      ([
                        ("format", `String "cabol-midnight-replay-input");
                        ("version", `Int 1);
                        ("target", `String "MIDNIGHT-ZKIR-V1");
                        ("contract", `String contract_name);
                        ("backendMode", `String "official-direct-zkir");
                        ("circuit", `String circuit_name);
                        ( "entryArguments",
                          if include_selected_key then
                            `List
                              [
                                `Assoc
                                  [
                                    ("compactName", `String selected_key_name);
                                    ("value", selected_key_value);
                                  ];
                              ]
                          else `List [] );
                        ( "ledgerSnapshots",
                          if include_ledger_snapshot then
                            `List
                              [
                                `Assoc
                                  [
                                    ("compactName", `String map_name);
                                    ("value", map_value);
                                  ];
                              ]
                          else `List [] );
                        ("witnessReturns", `List []);
                      ]
                      @ extra_top_level_fields)
                  in
                  Ok (Yojson.Safe.pretty_to_string replay_json ^ "\n"))))

(* ------------------------------------------------------------------ *)
(* Lane M3/replay (2026-10-05): positive transcriptOps builder. The    *)
(* claimed op program is rendered from Transcript_repr.map_read_program*)
(* over the SAME wire data the replay legs carry (the entryArguments   *)
(* selected key and the ledgerSnapshots selected entry built by        *)
(* replay_value_for_abi_boundary), so the claim can never drift from   *)
(* the payload the emitter binds. Validation-side conversion lives in  *)
(* Backend (replay_transcript_aligned_value); the two must stay in     *)
(* sync — the doctored-claim test in test_midnight.ml fails if they    *)
(* drift apart.                                                       *)
(* ------------------------------------------------------------------ *)

let transcript_hex_bytes hex =
  let length = String.length hex in
  if length mod 2 <> 0 then None
  else
    let digit char =
      match char with
      | '0' .. '9' -> Some (Char.code char - Char.code '0')
      | 'a' .. 'f' -> Some (Char.code char - Char.code 'a' + 10)
      | 'A' .. 'F' -> Some (Char.code char - Char.code 'A' + 10)
      | _ -> None
    in
    (* Walk pairs from the end, prepending: the high nibble is the FIRST
       character of each pair (hex.[index - 1]), the low the second
       (hex.[index]); prepending earlier bytes leaves the list in order. *)
    let rec loop index acc =
      if index < 0 then Some acc
      else
        match (digit hex.[index - 1], digit hex.[index]) with
        | Some high, Some low -> loop (index - 2) ((high * 16 + low) :: acc)
        | _ -> None
    in
    if length = 0 then Some [] else loop (length - 1) []

(* Minimal little-endian magnitude leaf (trailing zero bytes stripped, the
   gathered-transcript form: [[]] for zero). *)
let transcript_minimal_leaf bytes =
  let rec strip = function
    | 0 :: rest -> strip rest
    | leaf -> leaf
  in
  List.rev (strip (List.rev bytes))

(* Minimal little-endian byte leaf of a non-negative magnitude — the Z-based
   twin of Backend.replay_transcript_minimal_leaf (M3 review F2: the old
   [ value ] single-byte path was wrong for integers >= 256; the two twins
   must stay byte-identical and the round-trip test pins it). *)
let transcript_minimal_leaf_of_z (magnitude : Z.t) =
  if Z.sign magnitude <= 0 then []
  else
    let rec loop rest acc =
      let q, r = Z.div_rem rest (Z.of_int 256) in
      let acc' = Z.to_int r :: acc in
      if Z.sign q > 0 then loop q acc' else List.rev acc'
    in
    loop magnitude []

let transcript_boundary_atom_width boundary =
  match int_path boundary [ "exactByteLength" ] with
  | Some width when width > 0 -> Some width
  | _ -> (
      match string_path boundary [ "compactType" ] with
      | Some compact_type -> (
          match Backend.bytes_length_of_compact_type compact_type with
          | Some width -> Some width
          | None -> (
              match Backend.uint_bits_of_compact_type compact_type with
              | Some bits when bits mod 8 = 0 -> Some (bits / 8)
              | _ ->
                  if String.equal compact_type "Boolean" then Some 1
                  else if String.equal compact_type "Field" then Some 32
                  else None))
      | None -> None)

let transcript_aligned_value_of_payload label boundary payload =
  match string_path boundary [ "boundaryKind" ] with
  | None -> Error [ label ^ " transcript boundary missing boundaryKind" ]
  | Some "bytes" -> (
      match
        ( string_path payload [ "bytesHex" ],
          transcript_boundary_atom_width boundary )
      with
      | Some hex, Some width -> (
          match transcript_hex_bytes hex with
          | Some bytes when List.length bytes = width ->
              (* Minimal leaf (gathered form); the encoder pads back to the
                 atom width, so encode-level comparison is unchanged. *)
              Ok
                {
                  Transcript_repr.leaves = [ transcript_minimal_leaf bytes ];
                  atoms = [ Transcript_repr.Bytes width ];
                }
          | _ -> Error [ label ^ " transcript bytes payload wrong width" ])
      | _ -> Error [ label ^ " transcript bytes payload malformed" ])
  | Some ("uint" | "field") -> (
      match
        ( string_path payload [ "integer" ],
          transcript_boundary_atom_width boundary )
      with
      | Some integer, Some width -> (
          (* Full-width Z parse + Z-based leaf (M3 review F2): integers
             >= 256 must produce multi-byte leaves, and huge magnitudes
             must not fail the int parse and error out. *)
          match (try Some (Z.of_string integer) with _ -> None) with
          | Some value when Z.sign value >= 0 ->
              Ok
                {
                  Transcript_repr.leaves =
                    [ transcript_minimal_leaf_of_z value ];
                  atoms = [ Transcript_repr.Bytes width ];
                }
          | _ -> Error [ label ^ " transcript integer payload malformed" ])
      | _ -> Error [ label ^ " transcript integer payload malformed" ])
  | Some "boolean" -> (
      match json_path payload [ "boolean" ] with
      | Some (`Bool value) ->
          Ok
            {
              Transcript_repr.leaves = [ if value then [ 1 ] else [] ];
              atoms = [ Transcript_repr.Bytes 1 ];
            }
      | _ -> Error [ label ^ " transcript boolean payload malformed" ])
  | Some kind ->
      Error [ label ^ " transcript boundary kind unsupported: " ^ kind ]

(* Gathered-transcript JSON rendering (the form Transcript_repr.of_json
   parses — the M2 scenario dump shape). *)
let transcript_atom_json (atom : Transcript_repr.shape_atom) =
  match atom with
  | Transcript_repr.Bytes width ->
      `Assoc
        [
          ("tag", `String "atom");
          ("value", `Assoc [ ("tag", `String "bytes"); ("length", `Int width) ]);
        ]

let transcript_aligned_value_json (v : Transcript_repr.aligned_value) =
  `Assoc
    [
      ( "value",
        `List
          (List.map
             (fun leaf -> `List (List.map (fun b -> `Int b) leaf))
             v.Transcript_repr.leaves) );
      ("alignment", `List (List.map transcript_atom_json v.Transcript_repr.atoms));
    ]

let transcript_path_entry_json (entry : Transcript_repr.path_entry) =
  match entry with
  | Transcript_repr.Value v ->
      `Assoc
        [ ("tag", `String "value"); ("value", transcript_aligned_value_json v) ]
  | Transcript_repr.Stack -> `Assoc [ ("tag", `String "stack") ]

let transcript_op_json (op : Transcript_repr.op) =
  match op with
  | Transcript_repr.Dup n -> `Assoc [ ("dup", `Assoc [ ("n", `Int n) ]) ]
  | Transcript_repr.Idx { cached; push_path; path } ->
      `Assoc
        [
          ( "idx",
            `Assoc
              [
                ("cached", `Bool cached);
                ("pushPath", `Bool push_path);
                ( "path",
                  `List (List.map transcript_path_entry_json path) );
              ] );
        ]
  | Transcript_repr.Push { storage; value } ->
      `Assoc
        [
          ( "push",
            `Assoc
              [
                ("storage", `Bool storage);
                ( "value",
                  `Assoc
                    [
                      ("tag", `String "cell");
                      ("content", transcript_aligned_value_json value);
                    ] );
              ] );
        ]
  | Transcript_repr.Popeq { cached; result } ->
      `Assoc
        [
          ( "popeq",
            `Assoc
              [
                ("cached", `Bool cached);
                ("result", transcript_aligned_value_json result);
              ] );
        ]
  | Transcript_repr.Member -> `String "member"
  | Transcript_repr.Noop n -> `Assoc [ ("noop", `Int n) ]
  | Transcript_repr.Ins { cached; n } ->
      `Assoc [ ("ins", `Assoc [ ("cached", `Bool cached); ("n", `Int n) ]) ]
  | Transcript_repr.Size -> `String "size"
  | Transcript_repr.Eq -> `String "eq"

let map_lookup_transcript_replay_input_for
    ?(selected_key_hex = map_lookup_selected_key_hex) ?(claimed_integer = "10")
    ?cell ~contract_name ~circuit_name ~map_name abi =
  let label = "map lookup transcript replay input " ^ circuit_name in
  let cell = match cell with
    | Some index when index >= 0 && index <= 255 -> Ok index
    | Some _ -> Error [ label ^ " ledger cell index is outside 0..255" ]
    | None -> (match Backend.replay_ledger_map_cell_index ~midnight_abi:abi ~map_name with
        | Some index -> Ok index
        | None -> Error [ label ^ " ABI ledger map cell binding is missing or ambiguous" ])
  in
  match cell with
  | Error errors -> Error errors
  | Ok cell ->
  match replay_find_circuit_row label abi circuit_name with
  | Error errors -> Error errors
  | Ok circuit -> (
      match replay_map_lookup_selected_key_name label circuit with
      | Error errors -> Error errors
      | Ok selected_key_name -> (
          match
            ( replay_find_section_row label "entryArguments" selected_key_name
                circuit,
              replay_find_section_row label "ledgerSnapshots" map_name circuit )
          with
          | Error errors, _ | _, Error errors -> Error errors
          | Ok selected_key_boundary, Ok map_boundary -> (
              match json_path map_boundary [ "mapBoundary"; "key" ] with
              | None ->
                  Error [ label ^ " ABI map boundary missing mapBoundary.key" ]
              | Some map_key_boundary -> (
                  match
                    ( replay_value_for_abi_boundary label
                        ~bytes_hex:selected_key_hex ~integer:"7"
                        selected_key_boundary,
                      replay_value_for_abi_boundary label
                        ~bytes_hex:selected_key_hex ~integer:claimed_integer
                        map_boundary )
                  with
                  | Error errors, _ | _, Error errors -> Error errors
                  | Ok selected_key_value, Ok map_value -> (
                      (* The claimed program rides the SAME wire data as
                         the payload: the selected entry's key and value
                         are extracted from the built snapshot json
                         itself, never re-derived. *)
                      let selected_entry_value =
                        match map_value with
                        | `Assoc fields -> (
                            match List.assoc_opt "mapEntries" fields with
                            | Some (`List (`Assoc entry :: _)) ->
                                List.assoc_opt "value" entry
                            | _ -> None)
                        | _ -> None
                      in
                      match json_path map_boundary [ "mapBoundary"; "value" ] with
                      | None ->
                          Error
                            [ label ^ " ABI map boundary missing mapBoundary.value" ]
                      | Some map_value_boundary -> (
                          let key_result =
                            transcript_aligned_value_of_payload label
                              map_key_boundary selected_key_value
                          in
                          let claimed_result =
                            match selected_entry_value with
                            | None ->
                                Error
                                  [
                                    label
                                    ^ " transcript selected entry has no value";
                                  ]
                            | Some value ->
                                transcript_aligned_value_of_payload label
                                  map_value_boundary value
                          in
                          match (key_result, claimed_result) with
                          | Error errors, _ | _, Error errors -> Error errors
                          | Ok key, Ok claimed ->
                          let program =
                            Transcript_repr.map_read_program ~cell ~key ~claimed
                          in
                          let replay_json =
                            `Assoc
                              ([
                                  ("format", `String "cabol-midnight-replay-input");
                                  ("version", `Int 1);
                                  ("target", `String "MIDNIGHT-ZKIR-V1");
                                  ("contract", `String contract_name);
                                  ("backendMode", `String "official-direct-zkir");
                                  ("circuit", `String circuit_name);
                                  ( "entryArguments",
                                    `List
                                      [
                                        `Assoc
                                          [
                                            ("compactName", `String selected_key_name);
                                            ("value", selected_key_value);
                                          ];
                                      ] );
                                  ( "ledgerSnapshots",
                                    `List
                                      [
                                        `Assoc
                                          [
                                            ("compactName", `String map_name);
                                            ("value", map_value);
                                          ];
                                      ] );
                                  ("witnessReturns", `List []);
                                  ( "transcriptOps",
                                    `List
                                      [
                                        `List
                                          (List.map transcript_op_json program);
                                      ] );
                                ]
                                @ [])
                          in
                          Ok
                            (Yojson.Safe.pretty_to_string replay_json ^ "\n")))))))

(* ------------------------------------------------------------------ *)
(* Lane M2/transcript: strict map replay public metadata. This pure   *)
(* helper derives the caller-visible structural side of a              *)
(* prove-map-and-verify request: it consumes the live ABI full ledger  *)
(* order (the same ledger-only layout                                 *)
(* Backend.replay_ledger_map_cell_index binds), the actual read-op     *)
(* program (Transcript_repr.map_read_program over the SAME wire data   *)
(* the positive builder binds, field-encoded here), and the live claim *)
(* widths (transcript_boundary_atom_width). Read-op subset only: the   *)
(* 4-op map-read program (dup/idx/idx/popeq); the 5-op insert leg of a *)
(* full insert_and_read transcript is not represented here — full-op   *)
(* metadata follows once the SDK fixture emits. An optional actual     *)
(* gathered op array binds against the same derivation. It enrolls     *)
(* exactly the C1 shape — Bytes32 key, Uint64 value — and refuses      *)
(* everything else, so requests cannot self-enroll arbitrary cells,    *)
(* circuits or widths. Actual code-owned digest/circuit enrollment     *)
(* lives in the M1 registry: valid metadata alone never enrolls a     *)
(* circuit or promotes a proof. Public-only by construction: no        *)
(* witnessReturns, witnesses, preimages or secrets appear anywhere in  *)
(* the record or its JSON. The SDK binary file stays authoritative for *)
(* private material; no private preimage JSON ABI is designed here.    *)
(* ------------------------------------------------------------------ *)

type map_read_public_metadata = {
  contract_name : string;
  circuit_name : string;
  map_name : string;
  enrollment_key : string;
  cell : int;
  ledger_layout : (string * string * string * string) list;
  key_compact_type : string;
  key_width : int;
  value_compact_type : string;
  value_width : int;
  selected_key_hex : string;
  claim_integer : string;
  op_vocabulary : string list;
  transcript_fields : string list;
}

let map_read_public_metadata_enrollment_key ~contract_name ~circuit_name
    ~map_name =
  contract_name ^ "/" ^ circuit_name ^ "/" ^ map_name

(* The full ordered ledger declaration layout from the live ABI:      *)
(* all-and-only ledger declarations in ABI order as (compactName,      *)
(* storage, boundaryKind, compactType), including unused scalar/map    *)
(* cells. Working/linkage/witness declarations do not occupy ledger    *)
(* cells and are excluded (never filtered to maps alone). This matches *)
(* Backend.replay_ledger_map_cell_index, which indexes the same        *)
(* ledger-only order. Selected snapshots and replay order are not      *)
(* layouts.                                                            *)
let map_read_public_ledger_layout label abi =
  match list_path abi [ "declarationAbi"; "storage" ] with
  | None ->
      Error [ label ^ " ABI missing declarationAbi.storage ledger layout" ]
  | Some declarations ->
      let rec collect acc = function
        | [] -> Ok (List.rev acc)
        | declaration :: rest -> (
            match
              ( string_path declaration [ "compactName" ],
                string_path declaration [ "storage" ],
                string_path declaration [ "boundaryKind" ],
                string_path declaration [ "compactType" ] )
            with
            | Some name, Some storage, Some kind, Some compact
              when String.equal storage "ledger" ->
                collect ((name, storage, kind, compact) :: acc) rest
            | _, Some storage, _, _
              when (match storage with
                   | "working" | "witness" | "linkage" -> true
                   | _ -> false) ->
                collect acc rest
            | _ ->
                Error
                  [
                    label
                    ^ " ABI declarationAbi.storage row is missing \
                       compactName/storage/boundaryKind/compactType or has \
                       unexpected storage";
                  ])
      in
      collect [] declarations

(* Bind an actual gathered op array for this read (the existing public   *)
(* transcriptOps program shape, as emitted by the builder or SDK gather) *)
(* against the live-ABI-derived field encoding. No private ABI is        *)
(* invented: the input is parsed by Transcript_repr.of_json.              *)
let map_read_public_check_gathered_ops label transcript_ops encoded =
  let expected = List.map Z.to_string encoded in
  match Transcript_repr.of_json transcript_ops with
  | Error error ->
      Error [ label ^ " actual gathered transcript ops rejected: " ^ error ]
  | Ok actual_ops -> (
      (* R1-C1: enforce the ledger-v9 total-size backstop arithmetically
         BEFORE encode-first replay materializes anything, so repeated
         in-range noops ([Noop 65536; Noop 1]) are refused cleanly on
         this default path too. [Transcript_repr.encode] repeats the
         same preflight for every other caller. *)
      match
        (try
           Transcript_repr.check_public_inputs_limit actual_ops;
           Ok (Transcript_repr.encode actual_ops)
         with
         | Invalid_argument message -> Error message)
      with
      | Error message ->
          Error
            [
              label
              ^ " actual gathered transcript ops are not field-encodable: "
              ^ message;
            ]
      | Ok actual_encoded ->
          if
            List.equal String.equal expected
              (List.map Z.to_string actual_encoded)
          then Ok ()
          else
            Error
              [
                label
                ^ " actual gathered transcript ops do not match the live ABI \
                   cell/order/key/claim derivation";
              ])

let map_read_public_metadata_for
    ?(selected_key_hex = map_lookup_selected_key_hex)
    ?(claimed_integer = "10") ?cell ?transcript_ops ~contract_name
    ~circuit_name ~map_name abi =
  let label = "map read public metadata " ^ circuit_name in
  match map_read_public_ledger_layout label abi with
  | Error errors -> Error errors
  | Ok ledger_layout -> (
      match Backend.replay_ledger_map_cell_index ~midnight_abi:abi ~map_name with
      | None ->
          Error
            [ label ^ " ABI ledger map cell binding is missing or ambiguous" ]
      | Some layout_cell -> (
          match cell with
          | Some index when index < 0 || index > 255 ->
              Error [ label ^ " ledger cell index is outside 0..255" ]
          | Some index when index <> layout_cell ->
              Error
                [
                  Printf.sprintf
                    "%s explicit ledger cell %d does not match live ABI \
                     layout cell %d"
                    label index layout_cell;
                ]
          | _ -> (
              let cell = layout_cell in
              match replay_find_circuit_row label abi circuit_name with
              | Error errors -> Error errors
              | Ok circuit -> (
                  match replay_map_lookup_selected_key_name label circuit with
                  | Error errors -> Error errors
                  | Ok selected_key_name -> (
                      match
                        ( replay_find_section_row label "entryArguments"
                            selected_key_name circuit,
                          replay_find_section_row label "ledgerSnapshots"
                            map_name circuit )
                      with
                      | Error errors, _ | _, Error errors -> Error errors
                      | Ok selected_key_boundary, Ok map_boundary -> (
                          match
                            ( json_path map_boundary [ "mapBoundary"; "key" ],
                              json_path map_boundary
                                [ "mapBoundary"; "value" ] )
                          with
                          | None, _ ->
                              Error
                                [
                                  label
                                  ^ " ABI map boundary missing mapBoundary.key";
                                ]
                          | _, None ->
                              Error
                                [
                                  label
                                  ^ " ABI map boundary missing \
                                     mapBoundary.value";
                                ]
                          | Some key_boundary, Some value_boundary -> (
                              match
                                replay_boundary_kind_value label key_boundary
                              with
                              | Error errors -> Error errors
                              | Ok key_kind -> (
                                  match
                                    transcript_boundary_atom_width key_boundary
                                  with
                                  | Some 32 when String.equal key_kind "bytes" -> (
                                      match
                                        replay_boundary_kind_value label
                                          value_boundary
                                      with
                                      | Error errors -> Error errors
                                      | Ok value_kind -> (
                                          match
                                            transcript_boundary_atom_width
                                              value_boundary
                                          with
                                          | Some 8
                                            when String.equal value_kind "uint" -> (
                                              let key_compact_type =
                                                Option.value
                                                  (string_path key_boundary
                                                     [ "compactType" ])
                                                  ~default:"<unspecified>";
                                              in
                                              let value_compact_type =
                                                Option.value
                                                  (string_path value_boundary
                                                     [ "compactType" ])
                                                  ~default:"<unspecified>";
                                              in
                                              (* The SAME wire data the positive *)
                                              (* builder binds: the claim rides  *)
                                              (* the snapshot's selected entry, *)
                                              (* never a caller-supplied value.  *)
                                              match
                                                ( replay_value_for_abi_boundary
                                                    label
                                                    ~bytes_hex:selected_key_hex
                                                    ~integer:"7"
                                                    selected_key_boundary,
                                                  replay_value_for_abi_boundary
                                                    label
                                                    ~bytes_hex:selected_key_hex
                                                    ~integer:claimed_integer
                                                    map_boundary )
                                              with
                                              | Error errors, _
                                              | _, Error errors ->
                                                  Error errors
                                              | ( Ok selected_key_value,
                                                  Ok map_value ) -> (
                                                  let selected_entry_value =
                                                    match map_value with
                                                    | `Assoc fields -> (
                                                        match
                                                          List.assoc_opt
                                                            "mapEntries" fields
                                                        with
                                                        | Some
                                                            (`List
                                                              (`Assoc entry
                                                              :: _)) ->
                                                            List.assoc_opt
                                                              "value" entry
                                                        | _ -> None)
                                                    | _ -> None
                                                  in
                                                  let key_result =
                                                    transcript_aligned_value_of_payload
                                                      label key_boundary
                                                      selected_key_value
                                                  in
                                                  let claimed_result =
                                                    match selected_entry_value
                                                    with
                                                    | None ->
                                                        Error
                                                          [
                                                            label
                                                            ^ " transcript \
                                                               selected entry \
                                                               has no value";
                                                          ]
                                                    | Some value ->
                                                        transcript_aligned_value_of_payload
                                                          label value_boundary
                                                          value
                                                  in
                                                  match
                                                    (key_result, claimed_result)
                                                  with
                                                  | Error errors, _
                                                  | _, Error errors ->
                                                      Error errors
                                                  | Ok key, Ok claimed -> (
                                                      let program =
                                                        Transcript_repr
                                                        .map_read_program ~cell
                                                          ~key ~claimed
                                                      in
                                                      match program with
                                                      | [
                                                       Transcript_repr.Dup _;
                                                       Transcript_repr.Idx _;
                                                       Transcript_repr.Idx _;
                                                       Transcript_repr.Popeq _;
                                                      ] -> (
                                                          match
                                                            (try
                                                               Ok
                                                                 (Transcript_repr
                                                                  .encode program)
                                                             with
                                                            | Invalid_argument
                                                              message ->
                                                                Error
                                                                  [
                                                                    label
                                                                    ^ " transcript \
                                                                       program \
                                                                       is not \
                                                                       field-encodable: \
                                                                       "
                                                                    ^ message;
                                                                  ])
                                                          with
                                                          | Error errors ->
                                                              Error errors
                                                          | Ok encoded -> (
                                                              match
                                                                (match
                                                                   transcript_ops
                                                                 with
                                                                | None -> Ok ()
                                                                | Some ops_json ->
                                                                    map_read_public_check_gathered_ops
                                                                      label
                                                                      ops_json
                                                                      encoded)
                                                              with
                                                              | Error errors ->
                                                                  Error errors
                                                              | Ok () ->
                                                                  Ok
                                                                    {
                                                                  contract_name;
                                                                  circuit_name;
                                                                  map_name;
                                                                  enrollment_key =
                                                                    map_read_public_metadata_enrollment_key
                                                                      ~contract_name
                                                                      ~circuit_name
                                                                      ~map_name;
                                                                  cell;
                                                                  ledger_layout;
                                                                  key_compact_type;
                                                                  key_width =
                                                                    32;
                                                                  value_compact_type;
                                                                  value_width =
                                                                    8;
                                                                  selected_key_hex;
                                                                  claim_integer =
                                                                    claimed_integer;
                                                                  op_vocabulary =
                                                                    [
                                                                      "dup";
                                                                      "idx";
                                                                      "idx";
                                                                      "popeq";
                                                                    ];
                                                                  transcript_fields =
                                                                    List.map
                                                                      Z.to_string
                                                                      encoded;
                                                                }))
                                                      | _ ->
                                                          Error
                                                            [
                                                              label
                                                              ^ " transcript \
                                                                 program is \
                                                                 outside the \
                                                                 enrolled \
                                                                 map-read \
                                                                 vocabulary";
                                                            ])))
                                          | _ ->
                                              Error
                                                [
                                                  label
                                                  ^ " C1 enrollment requires \
                                                     a Uint64 (uint, 8-byte) \
                                                     map value boundary";
                                                ]))
                                  | _ ->
                                      Error
                                        [
                                          label
                                          ^ " C1 enrollment requires a \
                                             Bytes32 (bytes, 32-byte) map key \
                                             boundary";
                                        ]))))))))

let map_read_public_metadata_json metadata =
  let layout_json (name, storage, kind, compact) =
    `Assoc
      [
        ("compactName", `String name);
        ("storage", `String storage);
        ("boundaryKind", `String kind);
        ("compactType", `String compact);
      ]
  in
  `Assoc
    [
      ("metadataFormat", `String "cabol-midnight-map-replay-public-metadata");
      ("version", `Int 1);
      ("enrollmentKey", `String metadata.enrollment_key);
      ("contract", `String metadata.contract_name);
      ("circuit", `String metadata.circuit_name);
      ("map", `String metadata.map_name);
      ("cell", `Int metadata.cell);
      ("ledgerLayout", `List (List.map layout_json metadata.ledger_layout));
      ( "key",
        `Assoc
          [
            ("compactType", `String metadata.key_compact_type);
            ("width", `Int metadata.key_width);
          ] );
      ( "value",
        `Assoc
          [
            ("compactType", `String metadata.value_compact_type);
            ("width", `Int metadata.value_width);
          ] );
      ("selectedKeyHex", `String metadata.selected_key_hex);
      ("claimInteger", `String metadata.claim_integer);
      ( "opVocabulary",
        `List (List.map (fun op -> `String op) metadata.op_vocabulary) );
      ( "transcriptFields",
        `List
          (List.map (fun field -> `String field) metadata.transcript_fields)
      );
    ]

let map_abi_contract_machine_diagnostics json payload =
  match
    ( string_path json [ "expectedFailure"; "phase" ],
      string_path json [ "expectedFailure"; "code" ],
      string_path json [ "expectedFailure"; "sourceConstruct" ],
      string_path payload [ "abiFixture" ],
      string_path payload [ "contractName" ],
      string_path payload [ "circuitName" ],
      string_path payload [ "mapName" ],
      string_path payload [ "contractField" ],
      string_path payload [ "nestedField" ],
      string_path payload [ "mutationKind" ] )
  with
  | ( Some phase,
      Some code,
      Some source_construct,
      Some abi_fixture,
      Some contract_name,
      Some circuit_name,
      Some map_name,
      Some contract_field,
      Some nested_field,
      Some mutation_kind ) ->
      Ok
        [
          non_source_machine_diagnostic_json ~phase ~layer:"input-adapter" ~code
            ~location_kind:"map-abi-contract"
            ~location:
              (`Assoc
                [
                  ("kind", `String "map-abi-contract");
                  ("abiFixture", `String abi_fixture);
                  ("contractName", `String contract_name);
                  ("circuitName", `String circuit_name);
                  ("mapName", `String map_name);
                  ("contractField", `String contract_field);
                  ("nestedField", `String nested_field);
                  ("mutationKind", `String mutation_kind);
                ])
            ~source_construct;
        ]
  | _ ->
      Error
        [
          "map ABI contract exact replay requires expected failure and payload metadata";
        ]

let map_proof_spoof_machine_diagnostics json payload =
  match
    ( string_path json [ "expectedFailure"; "phase" ],
      string_path json [ "expectedFailure"; "code" ],
      string_path json [ "expectedFailure"; "sourceConstruct" ],
      string_path payload [ "abiFixture" ],
      string_path payload [ "contractName" ],
      string_path payload [ "circuitName" ],
      string_path payload [ "mapName" ],
      string_path payload [ "expectedSection" ],
      string_path payload [ "expectedField" ],
      string_path payload [ "caseName" ] )
  with
  | ( Some phase,
      Some code,
      Some source_construct,
      Some abi_fixture,
      Some contract_name,
      Some circuit_name,
      Some map_name,
      Some expected_section,
      Some expected_field,
      Some case_name ) ->
      Ok
        [
          non_source_machine_diagnostic_json ~phase ~layer:"input-adapter" ~code
            ~location_kind:"map-proof-spoof"
            ~location:
              (`Assoc
                [
                  ("kind", `String "map-proof-spoof");
                  ("abiFixture", `String abi_fixture);
                  ("contractName", `String contract_name);
                  ("circuitName", `String circuit_name);
                  ("mapName", `String map_name);
                  ("expectedSection", `String expected_section);
                  ("expectedField", `String expected_field);
                  ("caseName", `String case_name);
                ])
            ~source_construct;
        ]
  | _ ->
      Error
        [
          "map proof-spoof exact replay requires expected failure and payload metadata";
        ]

let map_lookup_fail_closed_machine_diagnostics json payload =
  match
    ( string_path json [ "expectedFailure"; "phase" ],
      string_path json [ "expectedFailure"; "code" ],
      string_path json [ "expectedFailure"; "sourceConstruct" ],
      string_path payload [ "abiFixture" ],
      string_path payload [ "contractName" ],
      string_path payload [ "circuitName" ],
      string_path payload [ "mapName" ],
      string_path payload [ "selectedKeyCompactName" ],
      string_path payload [ "caseName" ] )
  with
  | ( Some phase,
      Some code,
      Some source_construct,
      Some abi_fixture,
      Some contract_name,
      Some circuit_name,
      Some map_name,
      Some selected_key_name,
      Some case_name ) ->
      Ok
        [
          non_source_machine_diagnostic_json ~phase ~layer:"input-adapter" ~code
            ~location_kind:"map-lookup-fail-closed"
            ~location:
              (`Assoc
                [
                  ("kind", `String "map-lookup-fail-closed");
                  ("abiFixture", `String abi_fixture);
                  ("contractName", `String contract_name);
                  ("circuitName", `String circuit_name);
                  ("mapName", `String map_name);
                  ("selectedKeyCompactName", `String selected_key_name);
                  ("caseName", `String case_name);
                ])
            ~source_construct;
        ]
  | _ ->
      Error
        [
          "map lookup fail-closed exact replay requires expected failure and payload metadata";
        ]

let map_proof_output_machine_diagnostics json payload =
  match
    ( string_path json [ "expectedFailure"; "phase" ],
      string_path json [ "expectedFailure"; "code" ],
      string_path json [ "expectedFailure"; "sourceConstruct" ],
      string_path payload [ "abiFixture" ],
      string_path payload [ "contractName" ],
      string_path payload [ "circuitName" ],
      string_path payload [ "mapName" ],
      string_path payload [ "caseName" ] )
  with
  | ( Some phase,
      Some code,
      Some source_construct,
      Some abi_fixture,
      Some contract_name,
      Some circuit_name,
      Some map_name,
      Some case_name ) ->
      Ok
        [
          non_source_machine_diagnostic_json ~phase ~layer:"proof-output" ~code
            ~location_kind:"map-proof-output"
            ~location:
              (`Assoc
                [
                  ("kind", `String "map-proof-output");
                  ("abiFixture", `String abi_fixture);
                  ("contractName", `String contract_name);
                  ("circuitName", `String circuit_name);
                  ("mapName", `String map_name);
                  ("caseName", `String case_name);
                ])
            ~source_construct;
        ]
  | _ ->
      Error
        [
          "map proof-output exact replay requires expected failure and payload metadata";
        ]

let direct_emitter_machine_diagnostics json payload =
  match
    ( string_path json [ "expectedFailure"; "phase" ],
      string_path json [ "expectedFailure"; "code" ],
      string_path json [ "expectedFailure"; "sourceConstruct" ],
      string_path payload [ "sourceEncoderInput" ],
      string_path payload [ "contractName" ],
      string_path payload [ "circuitName" ],
      string_path payload [ "caseName" ] )
  with
  | ( Some phase,
      Some code,
      Some source_construct,
      Some source_encoder_input,
      Some contract_name,
      Some circuit_name,
      Some case_name ) ->
      Ok
        [
          non_source_machine_diagnostic_json ~phase ~layer:"direct-emitter"
            ~code ~location_kind:"artifact-json"
            ~location:
              (`Assoc
                [
                  ("kind", `String "artifact-json");
                  ("artifact", `String source_encoder_input);
                  ("contractName", `String contract_name);
                  ("circuitName", `String circuit_name);
                  ("caseName", `String case_name);
                  ( "jsonPointer",
                    `String "/officialEmitterValidation/issueReasons" );
                ])
            ~source_construct;
        ]
  | _ ->
      Error
        [
          "direct-emitter exact replay requires expected failure and payload metadata";
        ]

let write_temp_text_file dir name content =
  let path = Filename.concat dir name in
  Backend.write_file path content;
  path

let with_temp_replay_dir f =
  let path = Filename.temp_file "cabol-replay-map-lookup-" "" in
  Sys.remove path;
  Unix.mkdir path 0o700;
  Fun.protect
    ~finally:(fun () ->
      (try
         Sys.readdir path
         |> Array.iter (fun name -> Sys.remove (Filename.concat path name))
       with _ -> ());
      try Unix.rmdir path with _ -> ())
    (fun () -> f path)

let json_text_contains json text =
  string_contains (Yojson.Safe.to_string json) text

let require_json_contains label text json errors =
  if json_text_contains json text then errors
  else (label ^ " expected validation JSON to contain " ^ text) :: errors

let require_json_not_contains label text json errors =
  if json_text_contains json text then
    (label ^ " validation JSON unexpectedly contained " ^ text) :: errors
  else errors

let map_abi_nested_replacement label field nested_field =
  match (field, nested_field) with
  | "selectedKey", "boundaryKind" -> Ok (`String "opaque-selected-key")
  | "mapSnapshotCommitment", "digestAlgorithm" ->
      Ok (`String "wrong-map-digest")
  | "selectedEntryCommitment", "fieldByteWidths" -> Ok (`List [ `Int 32 ])
  | "selectedValueBoundary", "compactType" -> Ok (`String "Uint<32>")
  | "membershipProof", "bindingKind" ->
      Ok (`String "wrong-membership-binding-kind")
  | "selectedValueMembershipBinding", "status" -> Ok (`String "pretend-promoted")
  | _ ->
      Error
        [
          Printf.sprintf "%s unsupported map ABI nested mutation %s.%s" label
            field nested_field;
        ]

let mutate_map_lookup_evidence_contract_field label field nested_field
    mutation_kind abi =
  let bind result f = match result with Ok value -> f value | Error _ as e -> e in
  let replacement =
    match mutation_kind with
    | "missing" -> Ok None
    | "malformed-non-object" ->
        Ok (Some (`String ("malformed-map-proof-abi-contract:" ^ field)))
    | "malformed-nested-field" -> Ok None
    | other -> Error [ label ^ " unsupported map ABI mutation " ^ other ]
  in
  bind replacement (fun replacement ->
      let mutated = ref false in
      let rewrite_nested_contract value =
        match value with
        | `Assoc contract_fields ->
            let nested_seen = ref false in
            let rec rewrite acc = function
              | [] ->
                  if !nested_seen then Ok (`Assoc (List.rev acc))
                  else
                    Error
                      [
                        Printf.sprintf "%s map ABI nested field not found: %s.%s"
                          label field nested_field;
                      ]
              | (name, value) :: rest ->
                  if String.equal name nested_field then (
                    nested_seen := true;
                    mutated := true;
                    bind
                      (map_abi_nested_replacement label field nested_field)
                      (fun replacement ->
                        rewrite ((name, replacement) :: acc) rest))
                  else rewrite ((name, value) :: acc) rest
            in
            rewrite [] contract_fields
        | _ ->
            Error
              [
                Printf.sprintf "%s map ABI contract field is not an object: %s"
                  label field;
              ]
      in
      let rewrite_evidence_row = function
        | `Assoc fields -> (
            match mutation_kind with
            | "malformed-nested-field" ->
                let rec rewrite acc = function
                  | [] -> Ok (`Assoc (List.rev acc))
                  | (name, value) :: rest ->
                      if String.equal name field then
                        bind (rewrite_nested_contract value) (fun rewritten ->
                            rewrite ((name, rewritten) :: acc) rest)
                      else rewrite ((name, value) :: acc) rest
                in
                rewrite [] fields
            | _ ->
                let fields =
                  fields
                  |> List.filter_map (fun (name, value) ->
                         if String.equal name field then (
                           mutated := true;
                           match replacement with
                           | None -> None
                           | Some replacement -> Some (name, replacement))
                         else Some (name, value))
                in
                Ok (`Assoc fields))
        | row -> Ok row
      in
      let rewrite_circuit = function
        | `Assoc fields ->
            let rec rewrite acc = function
              | [] -> Ok (`Assoc (List.rev acc))
              | (name, value) :: rest ->
                  if String.equal name "mapLookupEvidence" then
                    match value with
                    | `List rows ->
                        let rec rewrite_rows rows_acc = function
                          | [] ->
                              rewrite
                                ((name, `List (List.rev rows_acc)) :: acc)
                                rest
                          | row :: rows ->
                              bind (rewrite_evidence_row row) (fun row ->
                                  rewrite_rows (row :: rows_acc) rows)
                        in
                        rewrite_rows [] rows
                    | _ -> rewrite ((name, value) :: acc) rest
                  else rewrite ((name, value) :: acc) rest
            in
            rewrite [] fields
        | row -> Ok row
      in
      let rewrite_input_adapter = function
        | `Assoc fields ->
            let rec rewrite acc = function
              | [] -> Ok (`Assoc (List.rev acc))
              | (name, value) :: rest ->
                  if String.equal name "circuits" then
                    match value with
                    | `List rows ->
                        let rec rewrite_rows rows_acc = function
                          | [] ->
                              rewrite
                                ((name, `List (List.rev rows_acc)) :: acc)
                                rest
                          | row :: rows ->
                              bind (rewrite_circuit row) (fun row ->
                                  rewrite_rows (row :: rows_acc) rows)
                        in
                        rewrite_rows [] rows
                    | _ -> rewrite ((name, value) :: acc) rest
                  else rewrite ((name, value) :: acc) rest
            in
            rewrite [] fields
        | row -> Ok row
      in
      let rewritten =
        match abi with
        | `Assoc fields ->
            let rec rewrite acc = function
              | [] -> Ok (`Assoc (List.rev acc))
              | (name, value) :: rest ->
                  if String.equal name "inputAdapterContract" then
                    bind (rewrite_input_adapter value) (fun rewritten ->
                        rewrite ((name, rewritten) :: acc) rest)
                  else rewrite ((name, value) :: acc) rest
            in
            rewrite [] fields
        | _ -> Error [ label ^ " Midnight ABI JSON is not an object" ]
      in
      bind rewritten (fun rewritten ->
          if !mutated then Ok rewritten
          else
            Error
              [
                label ^ " mapLookupEvidence contract field not found: " ^ field;
              ]))

let mutate_ledger_snapshot_map_boundary label map_name mutation_kind abi =
  let bind result f = match result with Ok value -> f value | Error _ as e -> e in
  let mutation =
    match mutation_kind with
    | "missing" -> Ok ()
    | other -> Error [ label ^ " unsupported map boundary mutation " ^ other ]
  in
  bind mutation (fun () ->
      let mutated = ref false in
      let row_matches fields =
        match List.assoc_opt "compactName" fields with
        | Some (`String compact_name) -> String.equal compact_name map_name
        | _ -> false
      in
      let rewrite_ledger_row = function
        | `Assoc fields when row_matches fields ->
            mutated := true;
            Ok None
        | row -> Ok (Some row)
      in
      let rewrite_circuit = function
        | `Assoc fields ->
            let rec rewrite acc = function
              | [] -> Ok (`Assoc (List.rev acc))
              | (name, value) :: rest ->
                  if String.equal name "ledgerSnapshots" then
                    match value with
                    | `List rows ->
                        let rec rewrite_rows rows_acc = function
                          | [] ->
                              rewrite
                                ((name, `List (List.rev rows_acc)) :: acc)
                                rest
                          | row :: rows ->
                              bind (rewrite_ledger_row row) (function
                                | Some row -> rewrite_rows (row :: rows_acc) rows
                                | None -> rewrite_rows rows_acc rows)
                        in
                        rewrite_rows [] rows
                    | _ -> rewrite ((name, value) :: acc) rest
                  else rewrite ((name, value) :: acc) rest
            in
            rewrite [] fields
        | row -> Ok row
      in
      let rewrite_input_adapter = function
        | `Assoc fields ->
            let rec rewrite acc = function
              | [] -> Ok (`Assoc (List.rev acc))
              | (name, value) :: rest ->
                  if String.equal name "circuits" then
                    match value with
                    | `List rows ->
                        let rec rewrite_rows rows_acc = function
                          | [] ->
                              rewrite
                                ((name, `List (List.rev rows_acc)) :: acc)
                                rest
                          | row :: rows ->
                              bind (rewrite_circuit row) (fun row ->
                                  rewrite_rows (row :: rows_acc) rows)
                        in
                        rewrite_rows [] rows
                    | _ -> rewrite ((name, value) :: acc) rest
                  else rewrite ((name, value) :: acc) rest
            in
            rewrite [] fields
        | row -> Ok row
      in
      let rewritten =
        match abi with
        | `Assoc fields ->
            let rec rewrite acc = function
              | [] -> Ok (`Assoc (List.rev acc))
              | (name, value) :: rest ->
                  if String.equal name "inputAdapterContract" then
                    bind (rewrite_input_adapter value) (fun rewritten ->
                        rewrite ((name, rewritten) :: acc) rest)
                  else rewrite ((name, value) :: acc) rest
            in
            rewrite [] fields
        | _ -> Error [ label ^ " Midnight ABI JSON is not an object" ]
      in
      bind rewritten (fun rewritten ->
          if !mutated then Ok rewritten
          else
            Error
              [
                label ^ " ledgerSnapshots mapBoundary not found: " ^ map_name;
              ]))

let map_proof_spoof_extra_top_level_fields label map_name case_name =
  match case_name with
  | "derived-proof-inputs-section" ->
      Ok
        [
          ( "derivedProofInputs",
            `List
              [
                `Assoc
                  [
                    ( "derivationKind",
                      `String "map-lookup-snapshot-commitment" );
                    ("mapName", `String map_name);
                    ( "value",
                      `Assoc
                        [
                          ( "bytesHex",
                            `String
                              (String.concat "" (List.init 32 (fun _ -> "00")))
                          );
                        ] );
                  ];
              ] );
        ]
  | "map-lookup-evidence-section" ->
      Ok
        [
          ( "mapLookupEvidence",
            `List
              [
                `Assoc
                  [
                    ("mapName", `String map_name);
                    ( "membershipProof",
                      `Assoc
                        [
                          ( "value",
                            `Assoc [ ("bytesHex", `String "ffff") ] );
                        ] );
                  ];
              ] );
        ]
  | "membership-proof-field" ->
      Ok
        [
          ( "membershipProof",
            `Assoc
              [
                ("mapName", `String map_name);
                ("value", `Assoc [ ("bytesHex", `String "ffff") ]);
              ] );
        ]
  | "selected-value-membership-binding-field" ->
      Ok
        [
          ( "selectedValueMembershipBinding",
            `Assoc
              [
                ("mapName", `String map_name);
                ("value", `Assoc [ ("integer", `String "10") ]);
              ] );
        ]
  | _ -> Error [ label ^ " unsupported map proof spoof case " ^ case_name ]

let compare_json label expected actual =
  if expected = actual then []
  else
    [
      Printf.sprintf "%s changed: expected %s got %s" label
        (Yojson.Safe.to_string expected)
        (Yojson.Safe.to_string actual);
    ]

let ledger_map_lookup_artifact_digest_errors midnight_abi official_text json =
  compare_json "artifactDigests.midnightAbi"
    (json_sha256_status_json ~name:"ledger-map-lookup.midnight-abi.json"
       midnight_abi)
    (Option.value
       (json_path json [ "artifactDigests"; "midnightAbi" ])
       ~default:`Null)
  @ compare_json "artifactDigests.officialDirectMapLookupEvidence"
      (sha256_status_json
         ~name:"ledger-map-lookup.official-direct-map-evidence.json"
         official_text)
      (Option.value
         (json_path json
            [ "artifactDigests"; "officialDirectMapLookupEvidence" ])
         ~default:`Null)

let generated_map_abi_contract_replay json payload =
  let persisted =
    match list_path json [ "machineDiagnostics" ] with
    | Some rows -> Ok rows
    | None -> Error (missing_required_list [ "machineDiagnostics" ])
  in
  let exact_metadata =
    match
      ( string_path payload [ "abiFixture" ],
        string_path payload [ "contractName" ],
        string_path payload [ "circuitName" ],
        string_path payload [ "mapName" ],
        string_path payload [ "contractField" ],
        string_path payload [ "nestedField" ],
        string_path payload [ "mutationKind" ],
        string_path payload [ "expectedRedactedStatusField" ],
        string_path payload [ "expectedRedactedStatus" ],
        string_path json [ "expectedFailure"; "phase" ],
        string_path json [ "expectedFailure"; "code" ] )
    with
    | ( Some "ledger-map-lookup",
        Some contract_name,
        Some circuit_name,
        Some map_name,
        Some contract_field,
        Some nested_field,
        Some mutation_kind,
        Some expected_status_field,
        Some expected_status,
        Some "input-adapter",
        Some expected_code ) ->
        Ok
          ( contract_name,
            circuit_name,
            map_name,
            contract_field,
            nested_field,
            mutation_kind,
            expected_status_field,
            expected_status,
            expected_code )
    | _ ->
        Error
          [
            "map ABI contract exact replay supports ledger-map-lookup input-adapter fixtures only";
          ]
  in
  match (persisted, exact_metadata, ledger_map_lookup_artifacts ()) with
  | Error err, _, _ -> (false, [ err ])
  | _, Error errors, _ | _, _, Error errors -> (false, errors)
  | ( Ok persisted,
      Ok
        ( contract_name,
          circuit_name,
          map_name,
          contract_field,
          nested_field,
          mutation_kind,
          expected_status_field,
          expected_status,
          expected_code ),
      Ok (midnight_abi, official_text) ) -> (
      match
        ( map_lookup_fail_closed_replay_input_for ~contract_name ~circuit_name
            ~map_name midnight_abi,
          mutate_map_lookup_evidence_contract_field "map ABI contract"
            contract_field nested_field mutation_kind midnight_abi )
      with
      | Error errors, _ | _, Error errors -> (false, errors)
      | Ok replay_input, Ok mutated_abi ->
          let digest_errors =
            compare_json "payload.validReplayInputArtifact"
              (sha256_status_json
                 ~name:"map-proof-abi-valid-replay-input-template"
                 replay_input)
              (Option.value
                 (json_path payload [ "validReplayInputArtifact" ])
                 ~default:`Null)
            @ ledger_map_lookup_artifact_digest_errors midnight_abi
                official_text json
          in
          let machine_errors =
            match map_abi_contract_machine_diagnostics json payload with
            | Error errors -> errors
            | Ok rows ->
                compare_json "map ABI contract machine diagnostics"
                  (`List persisted) (`List rows)
          in
          let adapter_errors =
            with_temp_replay_dir (fun dir ->
                let proof_artifacts_file =
                  write_temp_text_file dir "contract.proof-artifacts.json" "{}\n"
                in
                let replay_input_path =
                  write_temp_text_file dir
                    "contract.midnight-map-abi-contract-input.json" replay_input
                in
                let validation =
                  Backend.official_replay_input_validation_json
                    ~requested_official:true ~output_dir:dir
                    ~midnight_abi:mutated_abi ~proof_artifacts_file
                    ~replay_input_path:(Some replay_input_path)
                ()
                in
                if validation.Backend.replay_input_valid then
                  [ "map ABI contract exact replay unexpectedly validated" ]
                else
                  let failures =
                    String.concat "\n"
                      validation.Backend.replay_input_failures
                  in
                  let expected_fragment =
                    expected_code ^ ":input-adapter:mapLookupEvidence:"
                    ^ map_name
                  in
                  let failure_errors =
                    if string_contains failures expected_fragment then []
                    else
                      [
                        Printf.sprintf
                          "map ABI contract exact replay expected failure fragment %S, got [%s]"
                          expected_fragment failures;
                      ]
                  in
                  let validation_json = validation.Backend.replay_input_json in
                  let redaction_errors =
                    []
                    |> require_json_contains "map ABI contract"
                         {|"payloadRedacted":true|} validation_json
                    |> require_json_contains "map ABI contract"
                         (Printf.sprintf {|"%s":"%s"|} expected_status_field
                            expected_status)
                         validation_json
                    |> require_json_not_contains "map ABI contract"
                         map_lookup_selected_key_hex validation_json
                    |> require_json_not_contains "map ABI contract"
                         ("malformed-map-proof-abi-contract:" ^ contract_field)
                         validation_json
                  in
                  let nested_redaction_errors =
                    if String.equal mutation_kind "malformed-nested-field" then
                      match (contract_field, nested_field) with
                      | "mapSnapshotCommitment", "digestAlgorithm" ->
                          []
                          |> require_json_not_contains "map ABI contract"
                               "wrong-map-digest" validation_json
                      | "membershipProof", "bindingKind" ->
                          []
                          |> require_json_not_contains "map ABI contract"
                               "wrong-membership-binding-kind" validation_json
                      | "selectedValueMembershipBinding", "status" ->
                          []
                          |> require_json_not_contains "map ABI contract"
                               "pretend-promoted" validation_json
                      | _ -> []
                    else []
                  in
                  failure_errors @ redaction_errors @ nested_redaction_errors)
          in
          let errors = digest_errors @ machine_errors @ adapter_errors in
          (errors = [], errors))

let generated_map_proof_spoof_replay json payload =
  let persisted =
    match list_path json [ "machineDiagnostics" ] with
    | Some rows -> Ok rows
    | None -> Error (missing_required_list [ "machineDiagnostics" ])
  in
  let exact_metadata =
    match
      ( string_path payload [ "abiFixture" ],
        string_path payload [ "contractName" ],
        string_path payload [ "circuitName" ],
        string_path payload [ "mapName" ],
        string_path payload [ "caseName" ],
        string_path payload [ "expectedSection" ],
        string_path payload [ "expectedField" ],
        string_path json [ "expectedFailure"; "phase" ],
        string_path json [ "expectedFailure"; "code" ] )
    with
    | ( Some "ledger-map-lookup",
        Some contract_name,
        Some circuit_name,
        Some map_name,
        Some case_name,
        Some expected_section,
        Some expected_field,
        Some "input-adapter",
        Some expected_code ) ->
        Ok
          ( contract_name,
            circuit_name,
            map_name,
            case_name,
            expected_section,
            expected_field,
            expected_code )
    | _ ->
        Error
          [
            "map proof-spoof exact replay supports ledger-map-lookup input-adapter fixtures only";
          ]
  in
  match (persisted, exact_metadata, ledger_map_lookup_artifacts ()) with
  | Error err, _, _ -> (false, [ err ])
  | _, Error errors, _ | _, _, Error errors -> (false, errors)
  | ( Ok persisted,
      Ok
        ( contract_name,
          circuit_name,
          map_name,
          case_name,
          expected_section,
          expected_field,
          expected_code ),
      Ok (midnight_abi, official_text) ) -> (
      match
        ( map_lookup_fail_closed_replay_input_for ~contract_name ~circuit_name
            ~map_name midnight_abi,
          map_proof_spoof_extra_top_level_fields "map proof-spoof" map_name
            case_name )
      with
      | Error errors, _ | _, Error errors -> (false, errors)
      | Ok valid_replay_input, Ok extra_top_level_fields -> (
          match
            map_lookup_fail_closed_replay_input_for ~extra_top_level_fields
              ~contract_name ~circuit_name ~map_name midnight_abi
          with
          | Error errors -> (false, errors)
          | Ok spoof_replay_input ->
              let digest_errors =
                compare_json "payload.validReplayInputArtifact"
                  (sha256_status_json
                     ~name:"map-proof-spoof-valid-replay-input-template"
                     valid_replay_input)
                  (Option.value
                     (json_path payload [ "validReplayInputArtifact" ])
                     ~default:`Null)
                @ ledger_map_lookup_artifact_digest_errors midnight_abi
                    official_text json
              in
              let machine_errors =
                match map_proof_spoof_machine_diagnostics json payload with
                | Error errors -> errors
                | Ok rows ->
                    compare_json "map proof-spoof machine diagnostics"
                      (`List persisted) (`List rows)
              in
              let adapter_errors =
                with_temp_replay_dir (fun dir ->
                    let proof_artifacts_file =
                      write_temp_text_file dir "contract.proof-artifacts.json"
                        "{}\n"
                    in
                    let replay_input_path =
                      write_temp_text_file dir
                        "contract.midnight-map-proof-spoof-input.json"
                        spoof_replay_input
                    in
                    let validation =
                      Backend.official_replay_input_validation_json
                        ~requested_official:true ~output_dir:dir
                        ~midnight_abi ~proof_artifacts_file
                        ~replay_input_path:(Some replay_input_path)
                    ()
                    in
                    if validation.Backend.replay_input_valid then
                      [ "map proof-spoof exact replay unexpectedly validated" ]
                    else
                      let failures =
                        String.concat "\n"
                          validation.Backend.replay_input_failures
                      in
                      let expected_fragment =
                        if String.equal expected_field "" then
                          expected_code ^ ":input-adapter:" ^ expected_section
                        else
                          expected_code
                          ^ ":input-adapter:mapLookupEvidence:"
                          ^ expected_field
                      in
                      let failure_errors =
                        if string_contains failures expected_fragment then []
                        else
                          [
                            Printf.sprintf
                              "map proof-spoof exact replay expected failure fragment %S, got [%s]"
                              expected_fragment failures;
                          ]
                      in
                      let validation_json =
                        validation.Backend.replay_input_json
                      in
                      failure_errors
                      |> require_json_contains "map proof-spoof"
                           {|"payloadRedacted":true|} validation_json
                      |> require_json_contains "map proof-spoof"
                           {|"replayPayloadAccepted":false|} validation_json
                      |> require_json_contains "map proof-spoof"
                           {|"adapterDerived":false|} validation_json
                      |> require_json_contains "map proof-spoof"
                           {|"spoofRejected":true|} validation_json
                      |> require_json_not_contains "map proof-spoof"
                           {|"replaySupplied":true|} validation_json
                      |> require_json_not_contains "map proof-spoof"
                           map_lookup_selected_key_hex validation_json
                      |> require_json_not_contains "map proof-spoof" "ffff"
                           validation_json)
              in
              let errors = digest_errors @ machine_errors @ adapter_errors in
              (errors = [], errors)))

let generated_map_lookup_fail_closed_replay json payload =
  let persisted =
    match list_path json [ "machineDiagnostics" ] with
    | Some rows -> Ok rows
    | None -> Error (missing_required_list [ "machineDiagnostics" ])
  in
  let exact_metadata =
    match
      ( string_path payload [ "abiFixture" ],
        string_path payload [ "contractName" ],
        string_path payload [ "circuitName" ],
        string_path payload [ "mapName" ],
        string_path payload [ "caseName" ],
        string_path json [ "expectedFailure"; "phase" ],
        string_path json [ "expectedFailure"; "code" ] )
    with
    | ( Some "ledger-map-lookup",
        Some contract_name,
        Some circuit_name,
        Some map_name,
        Some case_name,
        Some "input-adapter",
        Some expected_code ) ->
        Ok (contract_name, circuit_name, map_name, case_name, expected_code)
    | _ ->
        Error
          [
            "map lookup fail-closed exact replay supports ledger-map-lookup input-adapter fixtures only";
          ]
  in
  match (persisted, exact_metadata, ledger_map_lookup_artifacts ()) with
  | Error err, _, _ -> (false, [ err ])
  | _, Error errors, _ | _, _, Error errors -> (false, errors)
  | Ok persisted, Ok (contract_name, circuit_name, map_name, case_name, expected_code),
    Ok (midnight_abi, official_text) -> (
      let include_ledger_snapshot, map_key_hex =
        match case_name with
        | "missing-selected-key" ->
            (true, Some map_lookup_missing_selected_key_hex)
        | "missing-selected-key-row" -> (true, None)
        | "missing-selected-key-boundary" -> (true, None)
        | "missing-map-boundary" -> (true, None)
        | "missing-snapshot" -> (false, None)
        | "duplicate-normalized-key" -> (true, None)
        | _ -> (true, None)
      in
      let duplicate_map_key =
        String.equal case_name "duplicate-normalized-key"
      in
      let selected_key_unfingerprintable_case =
        String.equal case_name "selected-key-unfingerprintable"
      in
      let selected_value_boundary_case =
        String.equal case_name "missing-selected-value-boundary"
        || String.equal case_name "selected-value-boundary-mismatch"
      in
      let selected_value_wrong_domain_case =
        String.equal case_name "selected-value-wrong-domain"
      in
      let missing_map_value_case = String.equal case_name "missing-map-value" in
      let selected_entry_material_mismatch_case =
        String.equal case_name "selected-entry-material-mismatch"
      in
      let membership_proof_contract_case =
        String.equal case_name "malformed-membership-proof-contract"
      in
      let selected_value_membership_contract_case =
        String.equal case_name
          "malformed-selected-value-membership-binding-contract"
      in
      let selected_key_boundary_case =
        String.equal case_name "missing-selected-key-boundary"
      in
      let include_selected_key =
        not (String.equal case_name "missing-selected-key-row")
      in
      let extra_top_level_fields =
        if selected_entry_material_mismatch_case then
          map_lookup_selected_entry_material_mismatch_fields map_name
        else []
      in
      match
        map_lookup_fail_closed_replay_input_for ~include_ledger_snapshot
          ~include_selected_key ~extra_top_level_fields ?map_key_hex
          ~duplicate_map_key
          ~selected_map_value_wrong_domain:selected_value_wrong_domain_case
          ~omit_selected_map_value:missing_map_value_case
          ~contract_name ~circuit_name ~map_name midnight_abi
      with
      | Error errors -> (false, errors)
      | Ok replay_input -> (
          let expected_replay_input_status =
            sha256_status_json
              ~name:("map-lookup-" ^ case_name ^ "-replay-input")
              replay_input
          in
          let digest_errors =
            compare_json "payload.failClosedReplayInputArtifact"
              expected_replay_input_status
              (Option.value
                 (json_path payload [ "failClosedReplayInputArtifact" ])
                 ~default:`Null)
            @ ledger_map_lookup_artifact_digest_errors midnight_abi
                official_text json
          in
          let machine_errors =
            match map_lookup_fail_closed_machine_diagnostics json payload with
            | Error errors -> errors
            | Ok rows -> compare_json "map lookup fail-closed machine diagnostics"
                           (`List persisted) (`List rows)
          in
          let adapter_errors =
            with_temp_replay_dir (fun dir ->
                let proof_artifacts_file =
                  write_temp_text_file dir "contract.proof-artifacts.json" "{}\n"
                in
                let replay_input_path =
                  write_temp_text_file dir
                    "contract.midnight-map-lookup-fail-closed-input.json"
                    replay_input
                in
                let validation =
                  let midnight_abi_for_validation =
                    if selected_key_boundary_case then
                      match
                        mutate_map_lookup_evidence_contract_field
                          "map lookup fail-closed" "selectedKey" "" "missing"
                          midnight_abi
                      with
                      | Ok abi -> abi
                      | Error errors ->
                          `Assoc
                            [
                              ( "cabolReplayInternalMutationErrors",
                                `List
                                  (List.map
                                     (fun error -> `String error)
                                     errors) );
                            ]
                    else if String.equal case_name "missing-map-boundary" then
                      match
                        mutate_ledger_snapshot_map_boundary
                          "map lookup fail-closed" map_name "missing"
                          midnight_abi
                      with
                      | Ok abi -> abi
                      | Error errors ->
                          `Assoc
                            [
                              ( "cabolReplayInternalMutationErrors",
                                `List
                                  (List.map
                                     (fun error -> `String error)
                                     errors) );
                            ]
                    else if selected_key_unfingerprintable_case then
                      match
                        mutate_map_lookup_evidence_contract_field
                          "map lookup fail-closed" "selectedKey"
                          "boundaryKind" "malformed-nested-field"
                          midnight_abi
                      with
                      | Ok abi -> abi
                      | Error errors ->
                          `Assoc
                            [
                              ( "cabolReplayInternalMutationErrors",
                                `List
                                  (List.map
                                     (fun error -> `String error)
                                     errors) );
                            ]
                    else if selected_value_boundary_case then
                      match
                        mutate_map_lookup_evidence_contract_field
                          "map lookup fail-closed" "selectedValueBoundary"
                          (if
                             String.equal case_name
                               "selected-value-boundary-mismatch"
                           then "compactType"
                           else "")
                          (if
                             String.equal case_name
                               "selected-value-boundary-mismatch"
                           then "malformed-nested-field"
                           else "missing")
                          midnight_abi
                      with
                      | Ok abi -> abi
                      | Error errors ->
                          `Assoc
                            [
                              ( "cabolReplayInternalMutationErrors",
                                `List
                                  (List.map
                                     (fun error -> `String error)
                                     errors) );
                            ]
                    else if membership_proof_contract_case then
                      match
                        mutate_map_lookup_evidence_contract_field
                          "map lookup fail-closed" "membershipProof"
                          "bindingKind" "malformed-nested-field"
                          midnight_abi
                      with
                      | Ok abi -> abi
                      | Error errors ->
                          `Assoc
                            [
                              ( "cabolReplayInternalMutationErrors",
                                `List
                                  (List.map
                                     (fun error -> `String error)
                                     errors) );
                            ]
                    else if selected_value_membership_contract_case then
                      match
                        mutate_map_lookup_evidence_contract_field
                          "map lookup fail-closed"
                          "selectedValueMembershipBinding" "status"
                          "malformed-nested-field" midnight_abi
                      with
                      | Ok abi -> abi
                      | Error errors ->
                          `Assoc
                            [
                              ( "cabolReplayInternalMutationErrors",
                                `List
                                  (List.map
                                     (fun error -> `String error)
                                     errors) );
                            ]
                    else midnight_abi
                  in
                  Backend.official_replay_input_validation_json
                    ~requested_official:true ~output_dir:dir
                    ~midnight_abi:midnight_abi_for_validation
                    ~proof_artifacts_file
                    ~replay_input_path:(Some replay_input_path)
                ()
                in
                if validation.Backend.replay_input_valid then
                  [
                    "map lookup fail-closed exact replay unexpectedly validated";
                  ]
                else
                  let failures =
                    String.concat "\n"
                      validation.Backend.replay_input_failures
                  in
                  let duplicate_key_case =
                    String.equal case_name "duplicate-normalized-key"
                  in
                  let expected_fragment =
                    if duplicate_key_case then
                      expected_code ^ ":input-adapter:ledgerSnapshots:" ^ map_name
                    else if missing_map_value_case then
                      expected_code ^ ":input-adapter:ledgerSnapshots:"
                      ^ map_name ^ ".entry1"
                    else if selected_value_wrong_domain_case then
                      expected_code ^ ":input-adapter:ledgerSnapshots:"
                      ^ map_name ^ ".value1"
                    else if selected_value_boundary_case then
                      expected_code ^ ":input-adapter:mapLookupEvidence:"
                      ^ map_name ^ ".selectedValue"
                    else if selected_entry_material_mismatch_case then
                      expected_code ^ ":input-adapter:derivedProofInputs:"
                      ^ map_name ^ ".selectedEntryCommitment"
                    else
                      expected_code ^ ":input-adapter:mapLookupEvidence:"
                      ^ map_name
                  in
                  let failure_errors =
                    if string_contains failures expected_fragment then []
                    else
                      [
                        Printf.sprintf
                          "map lookup fail-closed exact replay expected failure fragment %S, got [%s]"
                          expected_fragment failures;
                      ]
                  in
                  let validation_json = validation.Backend.replay_input_json in
                  let common_errors =
                    let base =
                      []
                      |> require_json_contains "map lookup fail-closed"
                           {|"payloadRedacted":true|} validation_json
                      |> require_json_not_contains "map lookup fail-closed"
                           map_lookup_selected_key_hex validation_json
                      |> require_json_not_contains "map lookup fail-closed"
                           {|"readOnlyLookupEvidenceComplete":true|}
                           validation_json
                      |> require_json_not_contains "map lookup fail-closed"
                           "adapter-read-only-map-lookup-evidence-complete"
                           validation_json
                    in
                    if duplicate_key_case then base
                    else
                      let expected_membership_status =
                        match case_name with
                        | "missing-map-boundary" | "missing-snapshot"
                        | "missing-map-value"
                        | "selected-value-wrong-domain" ->
                            "blocked-map-membership-proof-root-unavailable"
                        | "selected-entry-material-mismatch" ->
                            "adapter-membership-proof-witness-input-materialized"
                        | "malformed-membership-proof-contract" ->
                            "blocked-map-membership-proof-contract-missing"
                        | "malformed-selected-value-membership-binding-contract"
                          ->
                            "adapter-membership-proof-witness-input-materialized"
                        | _ ->
                            "blocked-map-membership-proof-selected-entry-unavailable"
                      in
                      let base =
                        base
                        |> require_json_contains "map lookup fail-closed"
                             {|"section":"mapLookupEvidence"|} validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"readOnlyLookupEvidenceComplete":false|}
                             validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"readOnlyLookupEvidenceStatus":"adapter-read-only-map-lookup-evidence-incomplete"|}
                             validation_json
                        |> require_json_contains "map lookup fail-closed"
                             (if membership_proof_contract_case then
                                {|"membershipProofRequired":false|}
                              else {|"membershipProofRequired":true|})
                             validation_json
                        |> require_json_contains "map lookup fail-closed"
                             (Printf.sprintf
                                {|"membershipProofStatus":"%s"|}
                                expected_membership_status)
                             validation_json
                        |> require_json_contains "map lookup fail-closed"
                             (if selected_entry_material_mismatch_case then
                                {|"selectedValueMembershipBindingStatus":"adapter-selected-value-membership-binding-witness-input-materialized"|}
                              else if
                                selected_value_membership_contract_case
                              then
                                {|"selectedValueMembershipBindingStatus":"blocked-map-selected-value-membership-contract-missing"|}
                              else
                                {|"selectedValueMembershipBindingStatus":"blocked-map-membership-proof-not-lowered"|}
                             )
                             validation_json
                      in
                      if
                        selected_value_boundary_case
                        || selected_entry_material_mismatch_case
                        || membership_proof_contract_case
                        || selected_value_membership_contract_case
                      then
                        base
                        |> require_json_contains "map lookup fail-closed"
                             {|"membershipMatched":true|} validation_json
                      else
                        base
                        |> require_json_contains "map lookup fail-closed"
                             {|"membershipMatched":false|} validation_json
                  in
                  let case_errors =
                    match case_name with
                    | "missing-selected-key" ->
                        []
                        |> require_json_contains "map lookup fail-closed"
                             {|"mapSnapshotPresent":true|} validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"selectedKeyValuePresent":true|} validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"blockedBySelectedKeyValidation":false|}
                             validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"mapSnapshotCommitmentPresent":true|}
                             validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"mapSnapshotCommitmentStatus":"adapter-snapshot-commitment-computed"|}
                             validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"selectedEntryCommitmentMaterialPresent":false|}
                             validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"selectedEntryCommitmentStatus":"blocked-selected-entry-membership-not-matched"|}
                             validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"derivationKind":"map-lookup-snapshot-commitment"|}
                             validation_json
                        |> require_json_not_contains "map lookup fail-closed"
                             {|"derivationKind":"map-lookup-selected-entry-commitment"|}
                             validation_json
                        |> require_json_not_contains "map lookup fail-closed"
                             map_lookup_missing_selected_key_hex validation_json
                    | "missing-selected-key-row" ->
                        let materialization_failure =
                          "official-proof-runner-replay-map-lookup-selected-key-not-materialized:input-adapter:mapLookupEvidence:account_key"
                        in
                        let materialization_errors =
                          if string_contains failures materialization_failure then
                            []
                          else
                            [
                              "map lookup fail-closed expected companion failure "
                              ^ materialization_failure;
                            ]
                        in
                        materialization_errors
                        |> require_json_contains "map lookup fail-closed"
                             {|"mapSnapshotPresent":true|} validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"selectedKeyValuePresent":false|} validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"blockedBySelectedKeyValidation":true|}
                             validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"mapSnapshotCommitmentPresent":true|}
                             validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"mapSnapshotCommitmentStatus":"adapter-snapshot-commitment-computed"|}
                             validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"selectedEntryCommitmentMaterialPresent":false|}
                             validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"selectedEntryCommitmentStatus":"blocked-selected-entry-membership-not-matched"|}
                             validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"derivationKind":"map-lookup-snapshot-commitment"|}
                             validation_json
                        |> require_json_not_contains "map lookup fail-closed"
                             {|"derivationKind":"map-lookup-selected-entry-commitment"|}
                             validation_json
                    | "missing-selected-key-boundary" ->
                        []
                        |> require_json_contains "map lookup fail-closed"
                             {|"mapSnapshotPresent":true|} validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"selectedKeyCompact":null|} validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"selectedKeyValuePresent":false|} validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"blockedBySelectedKeyValidation":true|}
                             validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"mapSnapshotCommitmentPresent":true|}
                             validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"mapSnapshotCommitmentStatus":"adapter-snapshot-commitment-computed"|}
                             validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"selectedEntryCommitmentMaterialPresent":false|}
                             validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"selectedEntryCommitmentStatus":"blocked-selected-entry-membership-not-matched"|}
                             validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"derivationKind":"map-lookup-snapshot-commitment"|}
                             validation_json
                        |> require_json_not_contains "map lookup fail-closed"
                             {|"derivationKind":"map-lookup-selected-entry-commitment"|}
                             validation_json
                        |> require_json_not_contains "map lookup fail-closed"
                             {|"derivationKind":"map-lookup-selected-value"|}
                             validation_json
                    | "missing-map-boundary" ->
                        let secondary_failure =
                          "official-proof-runner-replay-map-lookup-selected-value-boundary-mismatch:input-adapter:mapLookupEvidence:"
                          ^ map_name ^ ".selectedValue"
                        in
                        let secondary_failure_errors =
                          if string_contains failures secondary_failure then []
                          else
                            [
                              Printf.sprintf
                                "map lookup fail-closed exact replay expected secondary failure fragment %S, got [%s]"
                                secondary_failure failures;
                            ]
                        in
                        secondary_failure_errors
                        |> require_json_contains "map lookup fail-closed"
                             {|"mapSnapshotPresent":true|} validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"selectedKeyValuePresent":true|}
                             validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"membershipMatched":false|} validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"selectedValuePresent":false|} validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"blockedBySelectedKeyValidation":false|}
                             validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"blockedByMapValidation":false|}
                             validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"mapSnapshotCommitmentPresent":false|}
                             validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"mapSnapshotCommitmentStatus":"blocked-map-snapshot-commitment-unavailable"|}
                             validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"selectedEntryCommitmentMaterialPresent":false|}
                             validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"selectedEntryCommitmentStatus":"blocked-selected-entry-membership-not-matched"|}
                             validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"selectedValueBoundaryStatus":"blocked-map-value-boundary-unavailable"|}
                             validation_json
                        |> require_json_not_contains "map lookup fail-closed"
                             {|"derivationKind":"map-lookup-snapshot-commitment"|}
                             validation_json
                        |> require_json_not_contains "map lookup fail-closed"
                             {|"derivationKind":"map-lookup-selected-entry-commitment"|}
                             validation_json
                        |> require_json_not_contains "map lookup fail-closed"
                             {|"derivationKind":"map-lookup-selected-value"|}
                             validation_json
                    | "missing-snapshot" ->
                        []
                        |> require_json_contains "map lookup fail-closed"
                             {|"mapSnapshotPresent":false|} validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"selectedKeyValuePresent":true|} validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"blockedBySelectedKeyValidation":false|}
                             validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"mapSnapshotCommitmentPresent":false|}
                             validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"mapSnapshotCommitmentStatus":"blocked-map-snapshot-commitment-unavailable"|}
                             validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"selectedEntryCommitmentMaterialPresent":false|}
                             validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"selectedEntryCommitmentStatus":"blocked-selected-entry-membership-not-matched"|}
                             validation_json
                        |> require_json_not_contains "map lookup fail-closed"
                             {|"derivationKind":"map-lookup-snapshot-commitment"|}
                             validation_json
                        |> require_json_not_contains "map lookup fail-closed"
                             {|"derivationKind":"map-lookup-selected-entry-commitment"|}
                             validation_json
                    | "duplicate-normalized-key" ->
                        []
                        |> require_json_contains "map lookup fail-closed"
                             {|"section":"ledgerSnapshots"|} validation_json
                        |> require_json_not_contains "map lookup fail-closed"
                             {|"derivationKind":"map-lookup-snapshot-commitment"|}
                             validation_json
                        |> require_json_not_contains "map lookup fail-closed"
                             {|"derivationKind":"map-lookup-selected-entry-commitment"|}
                             validation_json
                        |> require_json_not_contains "map lookup fail-closed"
                             {|"derivationKind":"map-lookup-selected-value"|}
                             validation_json
                    | "selected-key-unfingerprintable" ->
                        []
                        |> require_json_contains "map lookup fail-closed"
                             {|"mapSnapshotPresent":true|} validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"selectedKeyValuePresent":true|}
                             validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"membershipMatched":false|} validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"selectedValuePresent":false|} validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"blockedBySelectedKeyValidation":false|}
                             validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"blockedByMapValidation":false|}
                             validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"mapSnapshotCommitmentPresent":true|}
                             validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"mapSnapshotCommitmentStatus":"adapter-snapshot-commitment-computed"|}
                             validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"selectedEntryCommitmentMaterialPresent":false|}
                             validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"selectedEntryCommitmentStatus":"blocked-selected-entry-membership-not-matched"|}
                             validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"selectedValueBoundaryStatus":"selected-value-boundary-matches-map-value"|}
                             validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"derivationKind":"map-lookup-snapshot-commitment"|}
                             validation_json
                        |> require_json_not_contains "map lookup fail-closed"
                             {|"derivationKind":"map-lookup-selected-entry-commitment"|}
                             validation_json
                        |> require_json_not_contains "map lookup fail-closed"
                             {|"derivationKind":"map-lookup-selected-value"|}
                             validation_json
                    | "missing-map-value" ->
                        []
                        |> require_json_contains "map lookup fail-closed"
                             {|"mapSnapshotPresent":true|} validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"selectedKeyValuePresent":true|}
                             validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"membershipMatched":false|} validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"selectedValuePresent":false|} validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"blockedBySelectedKeyValidation":false|}
                             validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"blockedByMapValidation":true|}
                             validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"mapSnapshotCommitmentPresent":false|}
                             validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"mapSnapshotCommitmentStatus":"blocked-map-snapshot-commitment-unavailable"|}
                             validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"selectedEntryCommitmentMaterialPresent":false|}
                             validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"selectedEntryCommitmentStatus":"blocked-selected-entry-membership-not-matched"|}
                             validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"selectedValueBoundaryStatus":"selected-value-boundary-matches-map-value"|}
                             validation_json
                        |> require_json_not_contains "map lookup fail-closed"
                             {|"derivationKind":"map-lookup-snapshot-commitment"|}
                             validation_json
                        |> require_json_not_contains "map lookup fail-closed"
                             {|"derivationKind":"map-lookup-selected-entry-commitment"|}
                             validation_json
                        |> require_json_not_contains "map lookup fail-closed"
                             {|"derivationKind":"map-lookup-selected-value"|}
                             validation_json
                    | "missing-selected-value-boundary" ->
                        []
                        |> require_json_contains "map lookup fail-closed"
                             {|"mapSnapshotPresent":true|} validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"selectedKeyValuePresent":true|} validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"selectedValuePresent":true|} validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"blockedBySelectedKeyValidation":false|}
                             validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"blockedByMapValidation":false|}
                             validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"mapSnapshotCommitmentPresent":true|}
                             validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"mapSnapshotCommitmentStatus":"adapter-snapshot-commitment-computed"|}
                             validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"selectedEntryCommitmentMaterialPresent":false|}
                             validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"selectedEntryCommitmentStatus":"blocked-selected-entry-commitment-material-unavailable"|}
                             validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"selectedValueBoundaryStatus":"blocked-selected-value-boundary-missing"|}
                             validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"derivationKind":"map-lookup-snapshot-commitment"|}
                             validation_json
                        |> require_json_not_contains "map lookup fail-closed"
                             {|"derivationKind":"map-lookup-selected-entry-commitment"|}
                             validation_json
                        |> require_json_not_contains "map lookup fail-closed"
                             {|"derivationKind":"map-lookup-selected-value"|}
                             validation_json
                    | "selected-value-boundary-mismatch" ->
                        []
                        |> require_json_contains "map lookup fail-closed"
                             {|"mapSnapshotPresent":true|} validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"selectedKeyValuePresent":true|} validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"selectedValuePresent":true|} validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"blockedBySelectedKeyValidation":false|}
                             validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"blockedByMapValidation":false|}
                             validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"mapSnapshotCommitmentPresent":true|}
                             validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"mapSnapshotCommitmentStatus":"adapter-snapshot-commitment-computed"|}
                             validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"selectedEntryCommitmentMaterialPresent":false|}
                             validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"selectedEntryCommitmentStatus":"blocked-selected-entry-commitment-material-unavailable"|}
                             validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"selectedValueBoundaryStatus":"blocked-selected-value-boundary-mismatch"|}
                             validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"derivationKind":"map-lookup-snapshot-commitment"|}
                             validation_json
                        |> require_json_not_contains "map lookup fail-closed"
                             {|"derivationKind":"map-lookup-selected-entry-commitment"|}
                             validation_json
                        |> require_json_not_contains "map lookup fail-closed"
                             {|"derivationKind":"map-lookup-selected-value"|}
                             validation_json
                    | "selected-value-wrong-domain" ->
                        []
                        |> require_json_contains "map lookup fail-closed"
                             {|"mapSnapshotPresent":true|} validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"selectedKeyValuePresent":true|} validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"membershipMatched":false|} validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"selectedValuePresent":false|} validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"blockedBySelectedKeyValidation":false|}
                             validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"blockedByMapValidation":true|} validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"mapSnapshotCommitmentPresent":false|}
                             validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"mapSnapshotCommitmentStatus":"blocked-map-snapshot-commitment-unavailable"|}
                             validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"selectedEntryCommitmentMaterialPresent":false|}
                             validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"selectedEntryCommitmentStatus":"blocked-selected-entry-membership-not-matched"|}
                             validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"selectedValueBoundaryStatus":"selected-value-boundary-matches-map-value"|}
                             validation_json
                        |> require_json_not_contains "map lookup fail-closed"
                             {|"derivationKind":"map-lookup-snapshot-commitment"|}
                             validation_json
                        |> require_json_not_contains "map lookup fail-closed"
                             {|"derivationKind":"map-lookup-selected-entry-commitment"|}
                             validation_json
                        |> require_json_not_contains "map lookup fail-closed"
                             {|"derivationKind":"map-lookup-selected-value"|}
                             validation_json
                    | "selected-entry-material-mismatch" ->
                        let spoof_failure =
                          "official-proof-runner-replay-map-lookup-proof-semantic-section-not-allowed:input-adapter:derivedProofInputs"
                        in
                        let spoof_failure_errors =
                          if string_contains failures spoof_failure then []
                          else
                            [
                              Printf.sprintf
                                "map lookup fail-closed exact replay expected proof-semantic spoof failure %S, got [%s]"
                                spoof_failure failures;
                            ]
                        in
                        spoof_failure_errors
                        |> require_json_contains "map lookup fail-closed"
                             {|"mapSnapshotPresent":true|} validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"selectedKeyValuePresent":true|} validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"membershipMatched":true|} validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"selectedValuePresent":true|} validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"blockedBySelectedKeyValidation":false|}
                             validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"blockedByMapValidation":false|} validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"proofSemanticSpoofed":true|} validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"mapSnapshotCommitmentPresent":true|}
                             validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"mapSnapshotCommitmentStatus":"adapter-snapshot-commitment-computed"|}
                             validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"selectedEntryCommitmentContractPresent":true|}
                             validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"selectedEntryCommitmentMaterialPresent":true|}
                             validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"selectedEntryCommitmentStatus":"adapter-selected-entry-material-bound-as-redacted-proof-input"|}
                             validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"selectedValueBoundaryStatus":"selected-value-boundary-matches-map-value"|}
                             validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"derivationKind":"map-lookup-snapshot-commitment"|}
                             validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"derivationKind":"map-lookup-selected-entry-commitment"|}
                             validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"derivationKind":"map-lookup-selected-value"|}
                             validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"derivationKind":"map-lookup-membership-proof"|}
                             validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"derivationKind":"map-lookup-selected-value-membership-binding"|}
                             validation_json
                        |> require_json_not_contains "map lookup fail-closed"
                             map_lookup_wrong_selected_entry_material_digest
                             validation_json
                    | "malformed-membership-proof-contract" ->
                        []
                        |> require_json_contains "map lookup fail-closed"
                             {|"mapSnapshotPresent":true|} validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"selectedKeyValuePresent":true|}
                             validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"membershipMatched":true|} validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"selectedValuePresent":true|} validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"blockedBySelectedKeyValidation":false|}
                             validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"blockedByMapValidation":false|}
                             validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"mapSnapshotCommitmentPresent":true|}
                             validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"mapSnapshotCommitmentStatus":"adapter-snapshot-commitment-computed"|}
                             validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"selectedEntryCommitmentContractPresent":true|}
                             validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"selectedEntryCommitmentMaterialPresent":true|}
                             validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"selectedEntryCommitmentStatus":"adapter-selected-entry-material-bound-as-redacted-proof-input"|}
                             validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"membershipProofRequired":false|}
                             validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"membershipProofMaterialized":false|}
                             validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"membershipProofStatus":"blocked-map-membership-proof-contract-missing"|}
                             validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"selectedValueBoundaryStatus":"selected-value-boundary-matches-map-value"|}
                             validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"derivationKind":"map-lookup-snapshot-commitment"|}
                             validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"derivationKind":"map-lookup-selected-entry-commitment"|}
                             validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"derivationKind":"map-lookup-selected-value"|}
                             validation_json
                        |> require_json_not_contains "map lookup fail-closed"
                             {|"derivationKind":"map-lookup-membership-proof"|}
                             validation_json
                        |> require_json_not_contains "map lookup fail-closed"
                             {|"derivationKind":"map-lookup-selected-value-membership-binding"|}
                             validation_json
                    | "malformed-selected-value-membership-binding-contract" ->
                        []
                        |> require_json_contains "map lookup fail-closed"
                             {|"mapSnapshotPresent":true|} validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"selectedKeyValuePresent":true|}
                             validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"membershipMatched":true|} validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"selectedValuePresent":true|} validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"blockedBySelectedKeyValidation":false|}
                             validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"blockedByMapValidation":false|}
                             validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"mapSnapshotCommitmentPresent":true|}
                             validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"mapSnapshotCommitmentStatus":"adapter-snapshot-commitment-computed"|}
                             validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"selectedEntryCommitmentContractPresent":true|}
                             validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"selectedEntryCommitmentMaterialPresent":true|}
                             validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"selectedEntryCommitmentStatus":"adapter-selected-entry-material-bound-as-redacted-proof-input"|}
                             validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"membershipProofRequired":true|} validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"membershipProofMaterialized":true|}
                             validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"membershipProofStatus":"adapter-membership-proof-witness-input-materialized"|}
                             validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"selectedValueMembershipBindingRequired":false|}
                             validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"selectedValueMembershipBindingMaterialized":false|}
                             validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"selectedValueMembershipBindingStatus":"blocked-map-selected-value-membership-contract-missing"|}
                             validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"selectedValueBoundaryStatus":"selected-value-boundary-matches-map-value"|}
                             validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"derivationKind":"map-lookup-snapshot-commitment"|}
                             validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"derivationKind":"map-lookup-selected-entry-commitment"|}
                             validation_json
                        |> require_json_contains "map lookup fail-closed"
                             {|"derivationKind":"map-lookup-membership-proof"|}
                             validation_json
                        |> require_json_not_contains "map lookup fail-closed"
                             {|"derivationKind":"map-lookup-selected-value"|}
                             validation_json
                        |> require_json_not_contains "map lookup fail-closed"
                             {|"derivationKind":"map-lookup-selected-value-membership-binding"|}
                             validation_json
                        |> require_json_not_contains "map lookup fail-closed"
                             "pretend-promoted" validation_json
                    | _ ->
                        [
                          "map lookup fail-closed exact replay unsupported case "
                          ^ case_name;
                        ]
                  in
                  failure_errors @ common_errors @ case_errors)
          in
          let errors = digest_errors @ machine_errors @ adapter_errors in
          (errors = [], errors)))

let map_proof_output_duplicate_key_hex = map_lookup_selected_key_hex

let map_proof_output_duplicate_key_variant_hex =
  "0x" ^ String.uppercase_ascii map_proof_output_duplicate_key_hex

let map_proof_output_distinct_key_hex =
  "000102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e20"

let map_proof_output_text proof_output =
  Yojson.Safe.to_string proof_output ^ "\n"

let proof_output_replay_value_bytes_hex bytes_hex =
  `Assoc [ ("bytesHex", `String bytes_hex) ]

let proof_output_replay_value_integer integer =
  `Assoc [ ("integer", `String integer) ]

let proof_output_replay_value_integer_number integer =
  `Assoc [ ("integer", `Int integer) ]

let proof_output_replay_value_boolean value =
  `Assoc [ ("boolean", `Bool value) ]

let proof_output_replay_value_vector_elements elements =
  `Assoc [ ("vectorElements", `List elements) ]

let replay_find_proof_output_contract_circuit label output_contract
    circuit_name =
  match list_path output_contract [ "circuits" ] with
  | None -> Error [ label ^ " proof-output contract missing circuits" ]
  | Some rows -> (
      let wanted = Input_adapter.normalized_name circuit_name in
      match
        rows
        |> List.filter (fun row ->
               match string_path row [ "compactName" ] with
               | Some name ->
                   String.equal (Input_adapter.normalized_name name) wanted
               | None -> false)
      with
      | [ row ] -> Ok row
      | [] ->
          Error
            [ label ^ " proof-output contract circuit not found: " ^ circuit_name ]
      | _ :: _ :: _ ->
          Error
            [
              label ^ " proof-output contract circuit is ambiguous: "
              ^ circuit_name;
            ])

let replay_map_output_row_name row =
  match string_path row [ "mapName" ] with
  | Some name -> Some name
  | None -> string_path row [ "compactName" ]

let replay_proof_output_contract_map_rows label output_contract ~circuit_name
    ~map_name =
  match replay_find_proof_output_contract_circuit label output_contract circuit_name with
  | Error errors -> Error errors
  | Ok circuit -> (
      match list_path circuit [ "mapLedgerWrites" ] with
      | None ->
          Error
            [
              label ^ " proof-output contract circuit missing mapLedgerWrites";
            ]
      | Some rows -> (
          let wanted = Input_adapter.normalized_name map_name in
          let rows =
            rows
            |> List.filter (fun row ->
                   match replay_map_output_row_name row with
                   | Some name ->
                       String.equal (Input_adapter.normalized_name name) wanted
                   | None -> false)
          in
          match rows with
          | [ _; _ ] -> Ok rows
          | rows ->
              Error
                [
                  Printf.sprintf
                    "%s expected two mapLedgerWrites for %s, got %d" label
                    map_name (List.length rows);
                ]))

let map_proof_output_row_json label ?write_event_id ?(include_key = true)
    ?(include_value = true) ?(numeric_value = false) ?key_hex ?value row
    ~map_name =
  match
    match write_event_id with
    | Some value -> Ok value
    | None -> (
        match string_path row [ "writeEventId" ] with
        | Some value -> Ok (Some value)
        | None ->
            Error
              [
                label
                ^ " proof-output contract mapLedgerWrites row missing writeEventId";
              ])
  with
  | Error errors -> Error errors
  | Ok write_event_id ->
      let compact_name =
        Option.value (string_path row [ "compactName" ]) ~default:map_name
      in
      let row_map_name =
        Option.value (string_path row [ "mapName" ]) ~default:compact_name
      in
      let key_hex =
        Option.value key_hex ~default:map_proof_output_duplicate_key_hex
      in
      let value = Option.value value ~default:"7" in
      let value_json =
        if numeric_value then
          proof_output_replay_value_integer_number (int_of_string value)
        else proof_output_replay_value_integer value
      in
      let fields =
        [
          Some ("compactName", `String compact_name);
          Some ("mapName", `String row_map_name);
          (match write_event_id with
          | Some value -> Some ("writeEventId", `String value)
          | None -> None);
          (if include_key then
             Some ("key", proof_output_replay_value_bytes_hex key_hex)
           else None);
          (if include_value then Some ("value", value_json) else None);
        ]
        |> List.filter_map (fun field -> field)
      in
      Ok (`Assoc fields)

let map_proof_output_case_json label output_contract ~circuit_name ~map_name
    ~case_name =
  match
    replay_proof_output_contract_map_rows label output_contract ~circuit_name
      ~map_name
  with
  | Error errors -> Error errors
  | Ok [ first; second ] ->
      let bind result f = match result with Ok value -> f value | Error _ as e -> e in
      let valid_first () =
        map_proof_output_row_json label
          ~key_hex:map_proof_output_duplicate_key_hex ~value:"7" first
          ~map_name
      in
      let valid_second () =
        map_proof_output_row_json label
          ~key_hex:map_proof_output_distinct_key_hex ~value:"9" second
          ~map_name
      in
      let rows =
        match case_name with
        | "missing-map-ledger-writes" -> Ok None
        | "missing-map-ledger-write" ->
            bind (valid_first ()) (fun first -> Ok (Some [ first ]))
        | "missing-write-event-id" ->
            bind
              (map_proof_output_row_json label ~write_event_id:None
                 ~key_hex:map_proof_output_duplicate_key_hex ~value:"7" first
                 ~map_name)
              (fun first ->
                bind (valid_second ()) (fun second -> Ok (Some [ first; second ])))
        | "duplicate-write-event-id" -> (
            match string_path first [ "writeEventId" ] with
            | None ->
                Error
                  [
                    label
                    ^ " proof-output contract first mapLedgerWrites row missing writeEventId";
                  ]
            | Some event_id ->
                bind (valid_first ()) (fun first ->
                    bind
                      (map_proof_output_row_json label
                         ~write_event_id:(Some event_id)
                         ~key_hex:map_proof_output_distinct_key_hex ~value:"9"
                         second ~map_name)
                      (fun second -> Ok (Some [ first; second ]))))
        | "missing-key" ->
            bind
              (map_proof_output_row_json label ~include_key:false ~value:"7"
                 first ~map_name)
              (fun first ->
                bind (valid_second ()) (fun second -> Ok (Some [ first; second ])))
        | "missing-value" ->
            bind
              (map_proof_output_row_json label
                 ~key_hex:map_proof_output_duplicate_key_hex
                 ~include_value:false first ~map_name)
              (fun first ->
                bind (valid_second ()) (fun second -> Ok (Some [ first; second ])))
        | "numeric-value" ->
            bind
              (map_proof_output_row_json label ~numeric_value:true
                 ~key_hex:map_proof_output_duplicate_key_hex ~value:"7" first
                 ~map_name)
              (fun first ->
                bind (valid_second ()) (fun second -> Ok (Some [ first; second ])))
        | "duplicate-normalized-key" ->
            bind (valid_first ()) (fun first ->
                bind
                  (map_proof_output_row_json label
                     ~key_hex:map_proof_output_duplicate_key_variant_hex
                     ~value:"9" second ~map_name)
                  (fun second -> Ok (Some [ first; second ])))
        | other ->
            Error [ label ^ " unsupported map proof-output case " ^ other ]
      in
      bind rows (fun rows ->
          let fields =
            [
              Some ("circuit", `String circuit_name);
              Some ("proof", `String "fake-proof");
              (match rows with
              | Some rows -> Some ("mapLedgerWrites", `List rows)
              | None -> None);
            ]
            |> List.filter_map (fun field -> field)
          in
          Ok (`Assoc fields))
  | Ok _ -> Error [ label ^ " expected exactly two mapLedgerWrites rows" ]

let map_proof_output_expected_code = function
  | "missing-map-ledger-writes" ->
      Some "official-proof-runner-output-map-ledger-writes-missing"
  | "missing-map-ledger-write" ->
      Some "official-proof-runner-output-missing-map-ledger-write"
  | "missing-write-event-id" ->
      Some "official-proof-runner-output-row-missing-write-event-id"
  | "duplicate-write-event-id" ->
      Some "official-proof-runner-output-duplicate-map-ledger-write"
  | "missing-key" -> Some "official-proof-runner-output-missing-map-key"
  | "missing-value" -> Some "official-proof-runner-output-missing-map-value"
  | "numeric-value" -> Some "official-proof-runner-output-integer-not-string"
  | "duplicate-normalized-key" ->
      Some "official-proof-runner-output-duplicate-map-key"
  | _ -> None

let map_proof_output_expected_source_construct = function
  | "missing-map-ledger-writes" -> Some "proofOutput.mapLedgerWrites"
  | "missing-map-ledger-write" ->
      Some "proofOutput.mapLedgerWrites.ledger-write-event:balances:2"
  | "missing-write-event-id" ->
      Some "proofOutput.mapLedgerWrites.writeEventId"
  | "duplicate-write-event-id" ->
      Some "proofOutput.mapLedgerWrites.writeEventId"
  | "missing-key" ->
      Some "proofOutput.mapLedgerWrites.ledger-write-event:balances:1.key"
  | "missing-value" ->
      Some "proofOutput.mapLedgerWrites.ledger-write-event:balances:1.value"
  | "numeric-value" ->
      Some "proofOutput.mapLedgerWrites.ledger-write-event:balances:1.value"
  | "duplicate-normalized-key" ->
      Some "proofOutput.mapLedgerWrites.balances"
  | _ -> None

(* Lane M3/replay: digest binding of the map-read-js artifacts — the same
   law as ledger_map_lookup_artifact_digest_errors, scoped to the
   map-read-js fixture artifacts. *)
let map_read_js_artifact_digest_errors midnight_abi official_text json =
  compare_json "artifactDigests.midnightAbi"
    (json_sha256_status_json ~name:"map-read-js.midnight-abi.json" midnight_abi)
    (Option.value
       (json_path json [ "artifactDigests"; "midnightAbi" ])
       ~default:`Null)
  @ compare_json "artifactDigests.officialDirectMapLookupEvidence"
      (sha256_status_json
         ~name:"map-read-js.official-direct-map-evidence.json"
         official_text)
      (Option.value
         (json_path json
            [ "artifactDigests"; "officialDirectMapLookupEvidence" ])
         ~default:`Null)

(* Lane M3/replay: positive exact-replay leg. The claimed transcriptOps
   program is built from the live map-read-js ABI wire data, digest-bound
   to the caller's golden (validTranscriptReplayInputArtifact — the sha256
   status of test/golden/midnight/map_read_js/replay.valid.json), then
   validated through the official replay-input validation against the
   intact ABI. A doctored claim can only pass here if builder, golden and
   validator all agree by construction. *)
let generated_map_read_transcript_replay json payload =
  let persisted =
    match list_path json [ "machineDiagnostics" ] with
    | Some rows -> Ok rows
    | None -> Error (missing_required_list [ "machineDiagnostics" ])
  in
  let exact_metadata =
    match
      ( string_path payload [ "abiFixture" ],
        string_path payload [ "contractName" ],
        string_path payload [ "circuitName" ],
        string_path payload [ "mapName" ],
        string_path json [ "expectedFailure"; "phase" ],
        string_path json [ "expectedFailure"; "code" ] )
    with
    | ( Some "map-read-js",
        Some contract_name,
        Some circuit_name,
        Some map_name,
        Some "input-adapter",
        Some "none" ) ->
        Ok (contract_name, circuit_name, map_name)
    | _ ->
        Error
          [
            "map read transcript exact replay supports map-read-js input-adapter fixtures only";
          ]
  in
  match (persisted, exact_metadata, map_read_js_artifacts ()) with
  | Error err, _, _ -> (false, [ err ])
  | _, Error errors, _ | _, _, Error errors -> (false, errors)
  | ( Ok persisted,
      Ok (contract_name, circuit_name, map_name),
      Ok (midnight_abi, official_text) ) -> (
      match
        map_lookup_transcript_replay_input_for ~contract_name ~circuit_name
          ~map_name midnight_abi
      with
      | Error errors -> (false, errors)
      | Ok replay_input -> (
          let digest_errors =
            (match json_path payload [ "validTranscriptReplayInputArtifact" ] with
             | Some golden_digest ->
                 compare_json "payload.validTranscriptReplayInputArtifact"
                   (sha256_status_json
                      ~name:"map-read-transcript-replay-input" replay_input)
                   golden_digest
             | None ->
                 (* Optional pin, the backend digest-binding pattern: bind
                    the golden only when the caller supplies its digest. *)
                 [])
            @ map_read_js_artifact_digest_errors midnight_abi official_text
                json
          in
          let machine_errors =
            match persisted with
            | [] -> []
            | rows ->
                [
                  Printf.sprintf
                    "map read transcript exact replay expects no machine \
                     diagnostics for the positive case, got %d rows"
                    (List.length rows);
                ]
          in
          let adapter_errors =
            with_temp_replay_dir (fun dir ->
                let proof_artifacts_file =
                  write_temp_text_file dir "contract.proof-artifacts.json" "{}\n"
                in
                let replay_input_path =
                  write_temp_text_file dir
                    "contract.midnight-map-read-transcript-input.json"
                    replay_input
                in
                let validation =
                  Backend.official_replay_input_validation_json
                    ~requested_official:true ~output_dir:dir ~midnight_abi
                    ~proof_artifacts_file
                    ~replay_input_path:(Some replay_input_path)
                ()
                in
                if not validation.Backend.replay_input_valid then
                  [
                    Printf.sprintf
                      "map read transcript exact replay unexpectedly failed: %s"
                      (String.concat "\n"
                         validation.Backend.replay_input_failures);
                  ]
                else
                  let validation_json = validation.Backend.replay_input_json in
                  []
                  |> require_json_contains "map read transcript"
                       {|"status":"replay-input-valid"|} validation_json
                  |> require_json_contains "map read transcript"
                       {|"transcriptOpsStatus":"validated-map-read"|}
                       validation_json
                  |> require_json_contains "map read transcript"
                       {|"payloadRedacted":true|} validation_json
                  |> require_json_contains "map read transcript"
                       {|"section":"mapLookupEvidence"|} validation_json
                  |> require_json_not_contains "map read transcript"
                       map_lookup_selected_key_hex validation_json)
          in
          let errors = digest_errors @ machine_errors @ adapter_errors in
          (errors = [], errors)))

let generated_map_proof_output_replay json payload =
  let persisted =
    match list_path json [ "machineDiagnostics" ] with
    | Some rows -> Ok rows
    | None -> Error (missing_required_list [ "machineDiagnostics" ])
  in
  let exact_metadata =
    match
      ( string_path payload [ "abiFixture" ],
        string_path payload [ "contractName" ],
        string_path payload [ "circuitName" ],
        string_path payload [ "mapName" ],
        string_path payload [ "caseName" ],
        string_path payload [ "duplicateKeyDigestAlgorithm" ],
        string_path payload [ "fixtureId" ],
        bool_path payload [ "proofOutputPayloadRedacted" ],
        string_path json [ "expectedFailure"; "phase" ],
        string_path json [ "expectedFailure"; "code" ],
        string_path json [ "expectedFailure"; "sourceConstruct" ] )
    with
    | ( Some "ledger-map-proof-output",
        Some "LEDGER-MAP-PROOF-OUTPUT",
        Some "set_balance",
        Some "balances",
        Some case_name,
        Some "sha256-normalized-proof-output-value-fingerprint-v1",
        Some fixture_id,
        Some true,
        Some "proof-output",
        Some expected_code,
        Some source_construct )
        when String.equal fixture_id
               ("model:artifact:midnight:map-proof-output:" ^ case_name)
             && Option.equal String.equal
                  (map_proof_output_expected_code case_name)
                  (Some expected_code)
             && Option.equal String.equal
                  (map_proof_output_expected_source_construct case_name)
                  (Some source_construct) ->
        Ok ("set_balance", "balances", case_name, expected_code, source_construct)
    | _ ->
        Error
          [
            "map proof-output exact replay supports canonical ledger-map-proof-output redacted proof-output fixtures only";
          ]
  in
  match (persisted, exact_metadata, ledger_map_proof_output_artifacts ()) with
  | Error err, _, _ -> (false, [ err ])
  | _, Error errors, _ | _, _, Error errors -> (false, errors)
  | Ok persisted, Ok (circuit_name, map_name, case_name, expected_code, _source_construct),
    Ok (midnight_abi, output_contract) -> (
      match
        map_proof_output_case_json "map proof-output" output_contract
          ~circuit_name ~map_name ~case_name
      with
      | Error errors -> (false, errors)
      | Ok proof_output ->
          let proof_output_text = map_proof_output_text proof_output in
          let proof_output_artifact_name =
            "map-proof-output-" ^ case_name ^ ".proof.json"
          in
          let digest_errors =
            compare_json "payload.proofOutputArtifact"
              (sha256_status_json ~name:proof_output_artifact_name
                 proof_output_text)
              (Option.value
                 (json_path payload [ "proofOutputArtifact" ])
                 ~default:`Null)
            @ compare_json "payload.proofRunnerOutputContractArtifact"
                (json_sha256_status_json
                   ~name:
                     "map-proof-output.proof-runner-output-contract.json"
                   output_contract)
                (Option.value
                   (json_path payload [ "proofRunnerOutputContractArtifact" ])
                   ~default:`Null)
            @ compare_json "payload.duplicateKeyDigest"
                (`String
                  (Backend.sha256_hex map_proof_output_duplicate_key_hex))
                (Option.value
                   (json_path payload [ "duplicateKeyDigest" ])
                   ~default:`Null)
            @ compare_json "artifactDigests.midnightAbi"
                (json_sha256_status_json
                   ~name:"map-proof-output.midnight-abi.json" midnight_abi)
                (Option.value
                   (json_path json [ "artifactDigests"; "midnightAbi" ])
                   ~default:`Null)
            @ compare_json "artifactDigests.proofRunnerOutputContract"
                (json_sha256_status_json
                   ~name:
                     "map-proof-output.proof-runner-output-contract.json"
                   output_contract)
                (Option.value
                   (json_path json
                      [ "artifactDigests"; "proofRunnerOutputContract" ])
                   ~default:`Null)
            @ compare_json "artifactDigests.proofOutput"
                (sha256_status_json ~name:proof_output_artifact_name
                   proof_output_text)
                (Option.value
                   (json_path json [ "artifactDigests"; "proofOutput" ])
                   ~default:`Null)
          in
          let machine_errors =
            match map_proof_output_machine_diagnostics json payload with
            | Error errors -> errors
            | Ok rows ->
                compare_json "map proof-output machine diagnostics"
                  (`List persisted) (`List rows)
          in
          let raw_key_errors =
            let wrapper_text = Yojson.Safe.to_string json in
            let lower_unprefixed = map_proof_output_duplicate_key_hex in
            let upper_unprefixed = String.uppercase_ascii lower_unprefixed in
            let lower_prefixed = "0x" ^ lower_unprefixed in
            let upper_prefixed = "0x" ^ upper_unprefixed in
            let distinct_unprefixed = map_proof_output_distinct_key_hex in
            let distinct_upper_unprefixed =
              String.uppercase_ascii distinct_unprefixed
            in
            let distinct_prefixed = "0x" ^ distinct_unprefixed in
            let distinct_upper_prefixed = "0x" ^ distinct_upper_unprefixed in
            [
              ("lower-case prefixed", lower_prefixed);
              ("upper-case prefixed", upper_prefixed);
              ("lower-case unprefixed", lower_unprefixed);
              ("upper-case unprefixed", upper_unprefixed);
              ("distinct lower-case prefixed", distinct_prefixed);
              ("distinct upper-case prefixed", distinct_upper_prefixed);
              ("distinct lower-case unprefixed", distinct_unprefixed);
              ("distinct upper-case unprefixed", distinct_upper_unprefixed);
            ]
            |> List.fold_left
                 (fun errors (label, needle) ->
                   if string_contains wrapper_text needle then
                     ( "map proof-output exact replay leaked raw duplicate \
                        key "
                       ^ label )
                     :: errors
                   else errors)
                 []
          in
          let validation_errors =
            with_temp_replay_dir (fun dir ->
                let proof_output_path =
                  write_temp_text_file dir proof_output_artifact_name
                    proof_output_text
                in
                let validation, failures =
                  Backend.proof_output_validation_json
                    ~expected_circuit:circuit_name ~output_contract
                    ~proof_output:proof_output_path
                    ~proof_output_file_failures:[]
                in
                if failures = [] then
                  [ "map proof-output exact replay unexpectedly validated" ]
                else
                  let failure_text = String.concat "\n" failures in
                  let expected_fragment =
                    let suffix =
                      match case_name with
                      | "missing-map-ledger-writes" -> "mapLedgerWrites"
                      | "missing-map-ledger-write" ->
                          "mapLedgerWrites:ledger-write-event:balances:2"
                      | "missing-write-event-id" -> "mapLedgerWrites:balances"
                      | "duplicate-write-event-id" ->
                          "mapLedgerWrites:ledger_write_event:balances:1"
                      | "missing-key" ->
                          "mapLedgerWrites:ledger-write-event:balances:1.key"
                      | "missing-value" | "numeric-value" ->
                          "mapLedgerWrites:ledger-write-event:balances:1.value"
                      | "duplicate-normalized-key" ->
                          "mapLedgerWrites:" ^ map_name
                      | _ -> "mapLedgerWrites"
                    in
                    expected_code ^ ":proof-output:" ^ suffix
                  in
                  let observed_count =
                    match case_name with
                    | "missing-map-ledger-writes" -> 0
                    | "missing-map-ledger-write" -> 1
                    | _ -> 2
                  in
                  let duplicate_key_count =
                    if String.equal case_name "duplicate-normalized-key" then 1
                    else 0
                  in
                  let failure_errors =
                    if string_contains failure_text expected_fragment then []
                    else
                      [
                        Printf.sprintf
                          "map proof-output exact replay expected failure fragment %S, got [%s]"
                          expected_fragment failure_text;
                      ]
                  in
                  failure_errors
                  |> require_json_contains "map proof-output"
                       {|"status":"proof-output-schema-invalid"|} validation
                  |> require_json_contains "map proof-output"
                       {|"structuredMapLedgerWriteOutputsRequired":true|}
                       validation
                  |> require_json_contains "map proof-output"
                       {|"expectedMapLedgerWriteOutputCount":2|} validation
                  |> require_json_contains "map proof-output"
                       (Printf.sprintf
                          {|"observedMapLedgerWriteOutputCount":%d|}
                          observed_count)
                       validation
                  |> require_json_contains "map proof-output"
                       (Printf.sprintf
                          {|"duplicateMapLedgerWriteKeyMapCount":%d|}
                          duplicate_key_count)
                       validation
                  |> require_json_contains "map proof-output"
                       {|"mapLedgerWriteDuplicateKeyPolicy":"reject-duplicate-normalized-map-output-keys-v1"|}
                       validation
                  |> require_json_contains "map proof-output"
                       {|"mapLedgerWriteDuplicateKeyPolicyPhase":"proof-output"|}
                       validation
                  |> require_json_contains "map proof-output"
                       {|"mapLedgerWriteDuplicateKeyFailureCode":"official-proof-runner-output-duplicate-map-key"|}
                       validation
                  |> require_json_contains "map proof-output"
                       {|"payloadRedacted":true|} validation
                  |> require_json_not_contains "map proof-output"
                       map_proof_output_duplicate_key_hex validation
                  |> require_json_not_contains "map proof-output"
                       map_proof_output_duplicate_key_variant_hex validation
                  |> require_json_not_contains "map proof-output"
                       map_proof_output_distinct_key_hex validation)
          in
          let errors =
            digest_errors @ machine_errors @ raw_key_errors @ validation_errors
          in
          (errors = [], errors))

let string_list_json values =
  `List (List.map (fun value -> `String value) values)

let option_string_json = function Some value -> `String value | None -> `Null

let generated_direct_emitter_replay json payload =
  let persisted =
    match list_path json [ "machineDiagnostics" ] with
    | Some rows -> Ok rows
    | None -> Error (missing_required_list [ "machineDiagnostics" ])
  in
  let exact_metadata =
    match
      ( string_path payload [ "sourceEncoderInput" ],
        value_path payload [ "encoderInput" ],
        string_path payload [ "expectedStatus" ],
        string_path payload [ "expectedValidationStatus" ],
        string_list_path payload [ "expectedIssueReasons" ],
        string_path json [ "expectedFailure"; "code" ] )
    with
    | ( Some source_encoder_input,
        Some encoder_input,
        Some expected_status,
        Some expected_validation_status,
        Some expected_issue_reasons,
        Some expected_code ) ->
        Ok
          ( source_encoder_input,
            encoder_input,
            expected_status,
            expected_validation_status,
            expected_issue_reasons,
            expected_code )
    | _ ->
        Error
          [
            "direct-emitter exact replay requires source encoder input, encoderInput, expected status, expected validation status, expected issue reasons, and expected failure code";
          ]
  in
  match (persisted, exact_metadata) with
  | Error err, _ -> (false, [ err ])
  | _, Error errors -> (false, errors)
  | ( Ok persisted,
      Ok
        ( source_encoder_input,
          encoder_input,
          expected_status,
          expected_validation_status,
          expected_issue_reasons,
          expected_code ) ) ->
      let emitter =
        Direct_zkir_emit.to_yojson_from_encoder_input ~source_encoder_input
          encoder_input
      in
      let digest_errors =
        compare_json "artifactDigests.directEmitterEncoderInput"
          (json_sha256_status_json ~name:source_encoder_input encoder_input)
          (Option.value
             (json_path json [ "artifactDigests"; "directEmitterEncoderInput" ])
             ~default:`Null)
      in
      let machine_errors =
        match direct_emitter_machine_diagnostics json payload with
        | Error errors -> errors
        | Ok rows ->
            compare_json "direct-emitter machine diagnostics" (`List persisted)
              (`List rows)
      in
      let status_errors =
        compare_json "direct-emitter status" (`String expected_status)
          (Option.value (json_path emitter [ "status" ]) ~default:`Null)
        @ compare_json "direct-emitter validation status"
            (`String expected_validation_status)
            (Option.value
               (json_path emitter [ "officialEmitterValidation"; "status" ])
               ~default:`Null)
        @ compare_json "direct-emitter issue reasons"
            (string_list_json expected_issue_reasons)
            (Option.value
               (json_path emitter
                  [ "officialEmitterValidation"; "issueReasons" ])
               ~default:`Null)
      in
      let expected_code_errors =
        if List.exists (String.equal expected_code) expected_issue_reasons then []
        else
          [
            Printf.sprintf
              "direct-emitter expectedIssueReasons did not include expected failure code %S"
              expected_code;
          ]
      in
      let shape_errors =
        []
        |> require_json_contains "direct-emitter"
             {|"status":"blocked-by-malformed-typed-model"|} emitter
        |> require_json_contains "direct-emitter"
             {|"officialEmitterValidationStatus":"blocked-by-malformed-typed-model"|}
             emitter
        |> require_json_contains "direct-emitter"
             {|"officialZkir":false|} emitter
        |> require_json_contains "direct-emitter" {|"rawZkirEmitted":false|}
             emitter
      in
      let errors =
        digest_errors @ machine_errors @ status_errors @ expected_code_errors
        @ shape_errors
      in
      (errors = [], errors)

type generated_map_boundary_replay_fixture = {
  replay_case_id : string;
  replay_contract_id : string;
  replay_map_declaration : string;
  replay_linkage_declarations : string;
  replay_entry_name : string;
  replay_entry_arguments : string;
  replay_return_expression : string;
}

let generated_map_boundary_replay_prefix = "generated-map-boundary-replay:"

let generated_map_boundary_replay_fixtures =
  [
    {
      replay_case_id = "lookup-bytes-uint";
      replay_contract_id = "LEDGER-MAP-LOOKUP-BYTES-UINT";
      replay_map_declaration = "01 BALANCES MAP-OF BYTESTRING TO INTEGER.";
      replay_linkage_declarations =
        "   05 ACCOUNT-KEY OCTET-VECTOR LENGTH 32.";
      replay_entry_name = "LOOKUP-BALANCE";
      replay_entry_arguments = "ACCOUNT-KEY";
      replay_return_expression = "BALANCES(ACCOUNT-KEY)";
    };
    {
      replay_case_id = "lookup-uint-bytes";
      replay_contract_id = "LEDGER-MAP-LOOKUP-UINT-BYTES";
      replay_map_declaration = "01 MESSAGES MAP-OF INTEGER TO BYTESTRING.";
      replay_linkage_declarations = "   05 ACCOUNT-ID PIC 9.";
      replay_entry_name = "LOOKUP-MESSAGE";
      replay_entry_arguments = "ACCOUNT-ID";
      replay_return_expression = "MESSAGES(ACCOUNT-ID)";
    };
    {
      replay_case_id = "lookup-field-key-uint";
      replay_contract_id = "LEDGER-MAP-LOOKUP-FIELD-KEY";
      replay_map_declaration = "01 FIELD-BALANCES MAP-OF DATA TO INTEGER.";
      replay_linkage_declarations =
        "   05 ACCOUNT-FIELD PIC 9(78) USAGE IS COMPUTATIONAL-X.";
      replay_entry_name = "LOOKUP-FIELD-BALANCE";
      replay_entry_arguments = "ACCOUNT-FIELD";
      replay_return_expression = "FIELD-BALANCES(ACCOUNT-FIELD)";
    };
    {
      replay_case_id = "lookup-bytes-field-value";
      replay_contract_id = "LEDGER-MAP-LOOKUP-FIELD-VALUE";
      replay_map_declaration = "01 FIELD-BY-KEY MAP-OF BYTESTRING TO DATA.";
      replay_linkage_declarations =
        "   05 ACCOUNT-KEY OCTET-VECTOR LENGTH 32.";
      replay_entry_name = "LOOKUP-FIELD";
      replay_entry_arguments = "ACCOUNT-KEY";
      replay_return_expression = "FIELD-BY-KEY(ACCOUNT-KEY)";
    };
  ]

let generated_map_boundary_fixture_name fixture =
  generated_map_boundary_replay_prefix ^ fixture.replay_case_id

let generated_map_boundary_fixture_of_abi_fixture abi_fixture =
  if
    not
      (String.starts_with ~prefix:generated_map_boundary_replay_prefix
         abi_fixture)
  then Ok None
  else
    match
      generated_map_boundary_replay_fixtures
      |> List.find_opt (fun fixture ->
             String.equal (generated_map_boundary_fixture_name fixture)
               abi_fixture)
    with
    | Some fixture -> Ok (Some fixture)
    | None ->
        Error
          [
            "scenario exact replay unknown generated map-boundary ABI fixture: "
            ^ abi_fixture;
          ]

let generated_map_boundary_replay_source fixture =
  Printf.sprintf
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. %s.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
LEDGER-STORAGE SECTION.
%s

LINKAGE SECTION.
01 LOOKUP-INPUTS.
%s

PROCEDURE DIVISION.
ENTRY-POINT %s USING %s.
    GOBACK RETURNING %s.

END CONTRACT %s.
|}
    fixture.replay_contract_id fixture.replay_map_declaration
    fixture.replay_linkage_declarations fixture.replay_entry_name
    fixture.replay_entry_arguments fixture.replay_return_expression
    fixture.replay_contract_id

let generated_map_boundary_replay_abi fixture =
  let fixture_name = generated_map_boundary_fixture_name fixture in
  let filename = fixture.replay_contract_id ^ ".generated.cabol" in
  match
    replay_fixture_ir ~fixture_name ~filename
      (generated_map_boundary_replay_source fixture)
  with
  | Error errors -> Error errors
  | Ok ir ->
      Ok (Backend.midnight_abi_json ~backend_mode:Backend.Official_direct_zkir ir)

let scenario_abi_for_fixture abi_fixture =
  match generated_map_boundary_fixture_of_abi_fixture abi_fixture with
  | Error errors -> Error errors
  | Ok (Some fixture) -> (
      match generated_map_boundary_replay_abi fixture with
      | Error errors -> Error errors
      | Ok abi -> Ok (Some abi))
  | Ok None -> (
      match abi_fixture with
      | "ledger-map-lookup" -> (
          match ledger_map_lookup_artifacts () with
          | Error errors -> Error errors
          | Ok (abi, _official_text) -> Ok (Some abi))
      | "privacy-bulletin-board" -> (
          match privacy_bulletin_board_abi () with
          | Error errors -> Error errors
          | Ok abi -> Ok (Some abi))
      | _ -> Ok None)

let scenario_replay_error label path expected =
  Printf.sprintf "%s expected %s at %s" label expected (String.concat "." path)

let string_path_or_error label path json =
  match string_path json path with
  | Some value -> Ok value
  | None -> Error [ scenario_replay_error label path "string" ]

let int_path_or_error label path json =
  match json_path json path with
  | Some (`Int value) -> Ok value
  | Some (`Intlit value) -> (
      match int_of_string_opt value with
      | Some value -> Ok value
      | None ->
          Error
            [
              Printf.sprintf "%s integer literal is outside host range at %s"
                label (String.concat "." path);
            ])
  | _ -> Error [ scenario_replay_error label path "integer" ]

let bool_path_or_error label path json =
  match bool_path json path with
  | Some value -> Ok value
  | None -> Error [ scenario_replay_error label path "boolean" ]

let list_path_or_error label path json =
  match list_path json path with
  | Some values -> Ok values
  | None -> Error [ scenario_replay_error label path "array" ]

let value_path_or_error label path json =
  match value_path json path with
  | Some value -> Ok value
  | None -> Error [ scenario_replay_error label path "value" ]

let replay_hex_nibble label ch =
  match ch with
  | '0' .. '9' -> Ok (Char.code ch - Char.code '0')
  | 'a' .. 'f' -> Ok (10 + Char.code ch - Char.code 'a')
  | 'A' .. 'F' -> Ok (10 + Char.code ch - Char.code 'A')
  | _ ->
      Error
        [
          Printf.sprintf "%s invalid hex character %C in scenario replay value"
            label ch;
        ]

let replay_bytes_of_hex label hex =
  if String.length hex mod 2 <> 0 then
    Error [ label ^ " scenario replay bytesHex has odd length" ]
  else
    let bytes = Bytes.create (String.length hex / 2) in
    let rec loop index =
      if index >= String.length hex then Ok (Bytes.to_string bytes)
      else
        match
          ( replay_hex_nibble label hex.[index],
            replay_hex_nibble label hex.[index + 1] )
        with
        | Ok high, Ok low ->
            Bytes.set bytes (index / 2) (Char.chr ((high lsl 4) + low));
            loop (index + 2)
        | Error errors, _ | _, Error errors -> Error errors
    in
    loop 0

let replay_zero_hex byte_length =
  String.concat "" (List.init byte_length (fun _ -> "00"))

let rec scenario_boundary_value_of_json label json =
  let bind result f = match result with Ok value -> f value | Error _ as e -> e in
  bind (string_path_or_error label [ "kind" ] json) (function
    | "integer" ->
        bind (int_path_or_error label [ "value" ] json) (fun value ->
            Ok (Input_adapter.Integer value))
    | "boolean" ->
        bind (bool_path_or_error label [ "value" ] json) (fun value ->
            Ok (Input_adapter.Bool value))
    | "fieldInteger" ->
        bind (string_path_or_error label [ "valueText" ] json) (fun value ->
            Ok (Input_adapter.Field (String.trim value)))
    | "bytesHex" ->
        let semantic_domain =
          Option.value (string_path json [ "semanticDomain" ]) ~default:"bytes"
        in
        let byte_length = Option.value (int_path json [ "byteLength" ]) ~default:0 in
        let bytes_hex =
          Option.value (string_path json [ "bytesHex" ])
            ~default:(replay_zero_hex byte_length)
        in
        if
          String.equal semantic_domain "field"
          || String.equal semantic_domain "data"
        then Ok (Input_adapter.Field bytes_hex)
        else
          bind (replay_bytes_of_hex label bytes_hex) (fun bytes ->
              Ok (Input_adapter.Bytes bytes))
    | "mapEntries" ->
        bind (list_path_or_error label [ "entries" ] json) (fun entries ->
            let rec collect acc = function
              | [] -> Ok (Input_adapter.MapEntries (List.rev acc))
              | entry :: rest ->
                  bind (value_path_or_error label [ "key" ] entry) (fun key_json ->
                      bind
                        (value_path_or_error label [ "value" ] entry)
                        (fun value_json ->
                          bind
                            (scenario_boundary_value_of_json label key_json)
                            (fun key ->
                              bind
                                (scenario_boundary_value_of_json label value_json)
                                (fun value -> collect ((key, value) :: acc) rest))))
            in
            collect [] entries)
    | "vectorElements" ->
        bind (list_path_or_error label [ "elements" ] json) (fun elements ->
            let rec collect acc = function
              | [] -> Ok (Input_adapter.Vector (List.rev acc))
              | element :: rest ->
                  bind
                    (scenario_boundary_value_of_json label element)
                    (fun value -> collect (value :: acc) rest)
            in
            collect [] elements)
    | kind -> Error [ label ^ " unsupported scenario replay value kind " ^ kind ])

let scenario_supplied_values label payload =
  let bind result f = match result with Ok value -> f value | Error _ as e -> e in
  bind (list_path_or_error label [ "inputs" ] payload) (fun rows ->
      let rec collect acc = function
        | [] -> Ok (List.rev acc)
        | row :: rest ->
            bind (string_path_or_error label [ "compactName" ] row) (fun name ->
                bind (value_path_or_error label [ "value" ] row) (fun value_json ->
                    bind
                      (scenario_boundary_value_of_json label value_json)
                      (fun value -> collect ((name, value) :: acc) rest)))
      in
      collect [] rows)

let generated_scenario_machine_diagnostics json payload =
  match
    ( string_path json [ "expectedFailure"; "phase" ],
      string_path json [ "expectedFailure"; "code" ],
      string_path json [ "expectedFailure"; "sourceConstruct" ],
      string_path payload [ "scenarioId" ],
      string_path payload [ "adapter"; "adapterKind" ],
      string_path payload [ "adapter"; "abiFixture" ],
      value_path payload [ "adapter" ],
      list_path payload [ "inputs" ] )
  with
  | ( Some phase,
      Some code,
      Some source_construct,
      Some scenario_id,
      Some adapter_kind,
      Some abi_fixture,
      Some adapter,
      Some inputs ) ->
      let input_names =
        inputs |> List.filter_map (fun input -> string_path input [ "compactName" ])
      in
      Ok
        [
          non_source_machine_diagnostic_json ~phase ~layer:phase ~code
            ~location_kind:"abi-boundary"
            ~location:
              (`Assoc
                [
                  ("kind", `String "abi-boundary");
                  ("scenarioId", `String scenario_id);
                  ("adapterKind", `String adapter_kind);
                  ("abiFixture", `String abi_fixture);
                  ("entryName", option_string_json (string_path adapter [ "entryName" ]));
                  ( "callbackName",
                    option_string_json (string_path adapter [ "callbackName" ]) );
                  ("inputCompactNames", string_list_json input_names);
                ])
            ~source_construct;
        ]
  | _ ->
      Error
        [
          "scenario exact replay requires expected failure, adapter, and input metadata";
        ]

let scenario_exact_adapter_diagnostics label abi payload supplied =
  match
    ( string_path payload [ "adapter"; "adapterKind" ],
      string_path payload [ "adapter"; "entryName" ],
      string_path payload [ "adapter"; "callbackName" ] )
  with
  | Some "entry-arguments", Some entry_name, _ ->
      Ok
        (Input_adapter.validate_entry_arguments_from_abi_with_phase abi
           ~entry_name supplied)
  | Some "ledger-snapshots", Some entry_name, _ ->
      Ok
        (Input_adapter.validate_ledger_snapshots_from_abi_with_phase abi
           ~entry_name supplied)
  | Some "witness-return", _, Some callback_name -> (
      match supplied with
      | [ (_name, value) ] ->
          Ok
            (Input_adapter.validate_witness_return_from_abi_with_phase abi
               ~callback_name value)
      | _ ->
          Error
            [
              Printf.sprintf
                "%s scenario exact replay witness-return expected one supplied value, got %d"
                label (List.length supplied);
            ])
  | Some adapter_kind, _, _ ->
      Error
        [
          Printf.sprintf
            "%s scenario exact replay unsupported adapterKind %S" label
            adapter_kind;
        ]
  | None, _, _ -> Error [ label ^ " scenario exact replay missing adapterKind" ]

let scenario_exact_adapter_errors label abi payload expected_phase expected_code
    supplied =
  match scenario_exact_adapter_diagnostics label abi payload supplied with
  | Error errors -> errors
  | Ok diagnostics ->
      if
        List.exists
          (fun (diagnostic : Input_adapter.phased_diagnostic) ->
            String.equal
              (Input_adapter.string_of_failure_phase diagnostic.phase)
              expected_phase
            && String.equal diagnostic.diagnostic.code expected_code)
          diagnostics
      then []
      else
        [
          Printf.sprintf
            "%s scenario exact replay expected %s/%s, got [%s]" label
            expected_phase expected_code
            (diagnostics
            |> List.map (fun (diagnostic : Input_adapter.phased_diagnostic) ->
                   Input_adapter.string_of_failure_phase diagnostic.phase
                   ^ "/" ^ diagnostic.diagnostic.code)
            |> String.concat ", ");
        ]

let generated_scenario_replay json payload =
  let label =
    Option.value (string_path payload [ "scenarioName" ])
      ~default:"generated scenario"
  in
  match string_path payload [ "adapter"; "abiFixture" ] with
  | None -> (false, [])
  | Some abi_fixture -> (
      match scenario_abi_for_fixture abi_fixture with
      | Error errors -> (false, errors)
      | Ok None -> (false, [])
      | Ok (Some abi) ->
          let persisted =
            match list_path json [ "machineDiagnostics" ] with
            | Some rows -> Ok rows
            | None -> Error (missing_required_list [ "machineDiagnostics" ])
          in
          let exact_metadata =
            match
              ( string_path json [ "expectedFailure"; "phase" ],
                string_path json [ "expectedFailure"; "code" ],
                string_path payload [ "adapter"; "adapterKind" ] )
            with
            | Some expected_phase, Some expected_code, Some _adapter_kind ->
                Ok (expected_phase, expected_code)
            | _ ->
                Error
                  [ "scenario exact replay requires expected failure and adapter kind" ]
          in
          match
            ( persisted,
              exact_metadata,
              scenario_supplied_values label payload,
              generated_scenario_machine_diagnostics json payload )
          with
          | Error err, _, _, _ -> (false, [ err ])
          | _, Error errors, _, _
          | _, _, Error errors, _
          | _, _, _, Error errors ->
              (false, errors)
          | Ok persisted, Ok (expected_phase, expected_code), Ok supplied, Ok rows ->
              let digest_errors =
                compare_json "artifactDigests.scenarioPayload"
                  (json_sha256_status_json ~name:"scenario" payload)
                  (Option.value
                     (json_path json [ "artifactDigests"; "scenarioPayload" ])
                     ~default:`Null)
              in
              let machine_errors =
                compare_json "scenario machine diagnostics" (`List persisted)
                  (`List rows)
              in
              let adapter_errors =
                scenario_exact_adapter_errors label abi payload expected_phase
                  expected_code supplied
              in
              let boundary_errors =
                match list_path json [ "boundaryPayloads" ] with
                | Some (_ :: _) -> []
                | Some [] ->
                    [ label ^ " scenario exact replay expected boundaryPayloads" ]
                | None ->
                    [ label ^ " scenario exact replay missing boundaryPayloads" ]
              in
              let errors =
                digest_errors @ machine_errors @ adapter_errors @ boundary_errors
              in
              (errors = [], errors))

let rec private_values_redacted = function
  | `Assoc fields ->
      let private_payload =
        match List.assoc_opt "privatePayload" fields with
        | Some (`Bool value) -> value
        | _ -> false
      in
      let local_ok =
        if private_payload then
          match List.assoc_opt "bytesHex" fields with
          | Some `Null | None -> true
          | Some _ -> false
        else true
      in
      local_ok
      && List.for_all (fun (_name, value) -> private_values_redacted value) fields
  | `List values | `Tuple values -> List.for_all private_values_redacted values
  | `Variant (_tag, None) -> true
  | `Variant (_tag, Some value) -> private_values_redacted value
  | `Null | `Bool _ | `Int _ | `Intlit _ | `Float _ | `String _ -> true

let validate_generated_invalid json =
  let errors =
    []
    |> require_string json [ "format" ] "cabol-generated-invalid-profile-replay"
    |> require_int json [ "version" ] 1
    |> require_bool json [ "requiresRandomGenerator" ] false
    |> require_bool json [ "redaction"; "privatePayloadsRedacted" ] true
    |> require_present json [ "expectedFailure" ]
    |> require_present json [ "payload" ]
    |> require_present json [ "artifactDigests" ]
  in
  let rows, errors = require_list json [ "machineDiagnostics" ] errors in
  let errors =
    match
      int_path json
        [ "diagnosticRoundtrip"; "observedDiagnosticCount" ]
    with
    | Some count when count = List.length rows -> errors
    | Some count ->
        add_error errors
          (Printf.sprintf
             "diagnosticRoundtrip.observedDiagnosticCount expected %d, got %d"
             (List.length rows) count)
    | None ->
        add_error errors
          "diagnosticRoundtrip.observedDiagnosticCount expected integer"
  in
  let errors = require_machine_diagnostic_skeleton_rows rows errors in
  let errors =
    if private_values_redacted json then errors
    else add_error errors "private payload bytesHex was not redacted"
  in
  let errors =
    match
      ( value_path json [ "payload" ],
        string_path json [ "artifactDigests"; "replayPayload"; "digestAlgorithm" ],
        string_path json [ "artifactDigests"; "replayPayload"; "contentDigest" ] )
    with
    | Some payload, Some "sha256", Some expected_digest ->
        let actual_digest =
          Backend.sha256_hex (Yojson.Safe.to_string payload)
        in
        if String.equal actual_digest expected_digest then errors
        else
          add_error errors
            (Printf.sprintf
               "artifactDigests.replayPayload.contentDigest mismatch: persisted %s, actual %s"
               expected_digest actual_digest)
    | Some _, Some algorithm, Some _ ->
        add_error errors
          (Printf.sprintf
             "artifactDigests.replayPayload.digestAlgorithm expected \"sha256\", got %S"
             algorithm)
    | Some _, None, _ ->
        add_error errors
          "artifactDigests.replayPayload.digestAlgorithm expected string \"sha256\""
    | Some _, _, None ->
        add_error errors
          "artifactDigests.replayPayload.contentDigest expected string"
    | None, _, _ -> errors
  in
  match (string_path json [ "payloadKind" ], value_path json [ "payload" ]) with
  | Some "source", Some payload ->
      let exact_replay, exact_errors =
        generated_source_replay_diagnostics json payload
      in
      let errors = errors @ exact_errors in
      (exact_replay && errors = [], errors)
  | Some "source", None ->
      (false, add_error errors "payload expected value for exact source replay")
  | Some "map-abi-contract", Some payload ->
      let exact_replay, exact_errors =
        generated_map_abi_contract_replay json payload
      in
      let errors = errors @ exact_errors in
      (exact_replay && errors = [], errors)
  | Some "map-abi-contract", None ->
      ( false,
        add_error errors
          "payload expected value for exact map ABI contract replay" )
  | Some "map-proof-spoof", Some payload ->
      let exact_replay, exact_errors =
        generated_map_proof_spoof_replay json payload
      in
      let errors = errors @ exact_errors in
      (exact_replay && errors = [], errors)
  | Some "map-proof-spoof", None ->
      ( false,
        add_error errors
          "payload expected value for exact map proof-spoof replay" )
  | Some "map-lookup-fail-closed", Some payload ->
      let exact_replay, exact_errors =
        generated_map_lookup_fail_closed_replay json payload
      in
      let errors = errors @ exact_errors in
      (exact_replay && errors = [], errors)
  | Some "map-lookup-fail-closed", None ->
      ( false,
        add_error errors
          "payload expected value for exact map lookup fail-closed replay" )
  | Some "map-read-transcript", Some payload ->
      let exact_replay, exact_errors =
        generated_map_read_transcript_replay json payload
      in
      let errors = errors @ exact_errors in
      (exact_replay && errors = [], errors)
  | Some "map-read-transcript", None ->
      ( false,
        add_error errors
          "payload expected value for exact map read transcript replay" )
  | Some "map-proof-output", Some payload ->
      let exact_replay, exact_errors =
        generated_map_proof_output_replay json payload
      in
      let errors = errors @ exact_errors in
      (exact_replay && errors = [], errors)
  | Some "map-proof-output", None ->
      ( false,
        add_error errors
          "payload expected value for exact map proof-output replay" )
  | Some "direct-emitter", Some payload ->
      let exact_replay, exact_errors =
        generated_direct_emitter_replay json payload
      in
      let errors = errors @ exact_errors in
      (exact_replay && errors = [], errors)
  | Some "direct-emitter", None ->
      ( false,
        add_error errors
          "payload expected value for exact direct-emitter replay" )
  | Some "scenario", Some payload ->
      let exact_replay, exact_errors = generated_scenario_replay json payload in
      let errors = errors @ exact_errors in
      (exact_replay && errors = [], errors)
  | Some "scenario", None ->
      (false, add_error errors "payload expected value for exact scenario replay")
  | _ -> (false, errors)

let validate_proof_runner_raw json =
  let errors =
    []
    |> require_string json [ "format" ]
         "cabol-official-proof-runner-replay-artifact"
    |> require_int json [ "version" ] 1
    |> require_string json [ "target" ] "MIDNIGHT-ZKIR-V1"
    |> require_string json [ "backendMode" ] "official-direct-zkir"
    |> require_string json [ "schemaContract"; "digestAlgorithm" ] "sha256"
    |> require_string json [ "schemaContract"; "stability" ]
         "stable-for-property-replay-v1"
    |> require_bool json [ "propertyReplay"; "requiresRandomGenerator" ] false
    |> require_bool json [ "propertyReplay"; "privatePayloadsRedacted" ] true
    |> require_string json [ "digestBinding"; "digestAlgorithm" ] "sha256"
  in
  let errors =
    match
      ( string_path json [ "status" ],
        string_path json [ "machineStatus"; "status" ],
        string_path json [ "propertyReplay"; "assertStatus" ] )
    with
    | Some status, Some machine_status, Some replay_status
      when String.equal status machine_status
           && String.equal status replay_status ->
        errors
    | _ ->
        add_error errors
          "status, machineStatus.status, and propertyReplay.assertStatus must match"
  in
  let errors =
    match
      ( string_path json [ "machineStatus"; "phase" ],
        string_path json [ "propertyReplay"; "assertPhase" ],
        string_path json [ "machineStatus"; "code" ],
        string_path json [ "propertyReplay"; "assertCode" ],
        string_path json [ "machineStatus"; "outcome" ],
        string_path json [ "propertyReplay"; "assertOutcome" ] )
    with
    | Some phase, Some assert_phase, Some code, Some assert_code, Some outcome,
      Some assert_outcome
      when String.equal phase assert_phase
           && String.equal code assert_code
           && String.equal outcome assert_outcome ->
        errors
    | _ ->
        add_error errors
          "machineStatus phase/code/outcome must match propertyReplay assertions"
  in
  let errors =
    require_machine_diagnostic_rows ~layer:"official-proof-runner-replay"
      ~location_kind:"official-proof-runner-replay-artifact"
      ~artifact:"contract.midnight-proof-runner-replay.json" json errors
  in
  let errors =
    match string_path json [ "propertyReplay"; "scenario" ] with
    | Some _ -> (
        match string_list_path json [ "propertyReplay"; "stableFields" ] with
        | Some fields
          when List.exists
                 (String.equal "propertyReplay.scenario")
                 fields ->
            errors
        | Some _ ->
            add_error errors
              "propertyReplay.stableFields expected propertyReplay.scenario when propertyReplay.scenario is present"
        | None ->
            add_error errors
              "propertyReplay.stableFields expected string array when propertyReplay.scenario is present" )
    | None -> errors
  in
  let errors =
    errors
    |> require_bool_paths_equal json [ "officialZkir" ] [ "rawZkirEmitted" ]
    |> require_bool_paths_equal json [ "officialZkir" ]
         [ "machineStatus"; "officialSuccessAllowed" ]
    |> require_bool_paths_equal json [ "proofRunnerSuccessTrusted" ]
         [ "machineStatus"; "proofRunnerSuccessTrusted" ]
    |> require_string_paths_equal json [ "officialSuccessGateStatus" ]
         [ "machineStatus"; "officialSuccessGateStatus" ]
    |> require_string_paths_equal json [ "officialSuccessPromotionStatus" ]
         [ "machineStatus"; "officialSuccessPromotionStatus" ]
    |> require_bool_present json [ "machineStatus"; "proofRunnerSucceeded" ]
  in
  let errors =
    match
      ( string_list_path json [ "digestBinding"; "missingDigestFields" ],
        bool_path json [ "digestBinding"; "complete" ] )
    with
    | Some missing_fields, Some complete
      when Bool.equal complete (missing_fields = []) ->
        errors
    | Some missing_fields, Some complete ->
        add_error errors
          (Printf.sprintf
             "digestBinding.complete expected %b from digestBinding.missingDigestFields, got %b"
             (missing_fields = []) complete)
    | Some _, None ->
        add_error errors "digestBinding.complete expected boolean"
    | None, _ ->
        add_error errors
          "digestBinding.missingDigestFields expected string array"
  in
  (* The digest *values* must agree with the missing-field list: a field
     listed as present (not in missingDigestFields) whose value is null /
     empty / absent makes the binding a lie (complete would even claim
     true), and a field listed missing whose value is present contradicts
     the list. Mirror the producer predicate
     (Backend.official_proof_runner_digest_json_present): a nonblank
     string, or a nonempty list whose elements are all present. *)
  let errors =
    let rec present = function
      | `String value -> String.trim value <> ""
      | `List values ->
          values <> [] && List.for_all present values
      | _ -> false
    in
    match string_list_path json [ "digestBinding"; "missingDigestFields" ] with
    | None -> errors
    | Some listed_missing ->
        let known_fields =
          [
            "replayInputDigest";
            "proofArtifactIndexDigest";
            "trustedOfficialProofArtifacts";
            "proofOutputDigest";
            "verificationOutputDigest";
          ]
        in
        let derived_missing =
          List.filter
            (fun field ->
              not
                (match value_path json [ "digestBinding"; field ] with
                 | Some (`List entries) when field = "trustedOfficialProofArtifacts" ->
                     entries <> []
                 | Some value -> present value
                 | None -> false))
            known_fields
        in
        (* Producer variant: a nonempty trusted list whose entries lack a
           present contentDigest is reported as
           "trustedOfficialProofArtifacts.contentDigest" missing. *)
        let derived_missing =
          match
            value_path json [
              "digestBinding"; "trustedOfficialProofArtifacts" ]
          with
          | Some (`List entries) when entries <> [] ->
              (* List-of-objects shape plus the producer's string-only
                 contentDigest predicate (Backend: `String _ counts, any
                 other JSON shape does not): a non-object entry, or a
                 non-string/missing contentDigest, is a missing digest. *)
              let all_have_digest =
                List.for_all
                  (fun entry ->
                    match entry with
                    | `Assoc _ -> (
                        match value_path entry [ "contentDigest" ] with
                        | Some (`String _) -> true
                        | _ -> false)
                    | _ -> false)
                  entries
              in
              if all_have_digest then derived_missing
              else derived_missing @ [ "trustedOfficialProofArtifacts.contentDigest" ]
          | _ -> derived_missing
        in
        let sort = List.sort String.compare in
        if sort derived_missing = sort listed_missing then errors
        else
          add_error errors
            (Printf.sprintf
               "digestBinding.missingDigestFields %s does not match digest values (derived missing: %s)"
               (Yojson.Safe.to_string (`List (List.map (fun s -> `String s) listed_missing)))
               (String.concat "," derived_missing))
  in
  if private_values_redacted json then errors
  else add_error errors "private payload bytesHex was not redacted"

type proof_runner_raw_expectation = {
  scenario : string option;
  contract : string;
  status : string;
  phase : string;
  code : string;
  outcome : string;
  official_success : bool;
  trusted_success : bool;
  proof_runner_succeeded : bool;
  gate_status : string;
  promotion_status : string;
  replay_input_validation_status : string;
  missing_digest_fields : string list;
}

let proof_runner_expectation ?scenario ?(proof_runner_succeeded = false)
    ?(missing_digest_fields = []) contract status phase code outcome
    official_success trusted_success gate_status promotion_status
    replay_input_validation_status =
  {
    scenario;
    contract;
    status;
    phase;
    code;
    outcome;
    official_success;
    trusted_success;
    proof_runner_succeeded;
    gate_status;
    promotion_status;
    replay_input_validation_status;
    missing_digest_fields;
  }

let proof_runner_verified ?scenario contract =
  proof_runner_expectation ?scenario ~proof_runner_succeeded:true contract
    "proof-runner-prove-and-verify-succeeded-verified"
    "verification"
    "proof-runner-prove-and-verify-succeeded-verified"
    "success-verified" true true "proof-runner-success-trusted"
    "promoted-official-direct-zkir" "replay-input-valid"

let proof_runner_input_failure ?scenario contract phase code replay_status =
  proof_runner_expectation ?scenario
    ~missing_digest_fields:[ "proofOutputDigest"; "verificationOutputDigest" ]
    contract
    "proof-runner-replay-input-validation-failed" phase code
    "blocked-before-runner-invocation" false false
    "proof-runner-not-successful" "proof-runner-not-successful"
    replay_status

(* Lane A: pure (platform-unprovable) programs fail closed before proof
   artifacts. Contract varies per scenario; the blocked shape is uniform.
   Scenarios WITH replay inputs (all pure ones except static-readiness)
   carry the input + index digests. *)
let proof_runner_pure_blocked ?scenario contract =
  proof_runner_expectation ?scenario
    ~missing_digest_fields:
      [
        "trustedOfficialProofArtifacts";
        "proofOutputDigest";
        "verificationOutputDigest";
      ]
    contract "blocked-before-proof-artifacts" "artifact"
    "official-proof-runner-proof-artifacts-not-ready"
    "blocked-before-runner-invocation" false false
    "proof-runner-not-successful" "proof-runner-not-successful" "not-run"

let proof_runner_output_failure ?scenario contract phase code =
  proof_runner_expectation ?scenario contract
    "proof-runner-output-validation-failed" phase code "runner-failed" false
    false "proof-runner-not-successful" "proof-runner-not-successful"
    "replay-input-valid"

let proof_runner_raw_expectations =
  [
    (* Lane A: the pure default program blocks before proof artifacts;
       no replay input is supplied, hence the fuller missing set. *)
    proof_runner_expectation
      ~scenario:"static-readiness"
      ~missing_digest_fields:
        [
          "replayInputDigest";
          "proofArtifactIndexDigest";
          "trustedOfficialProofArtifacts";
          "proofOutputDigest";
          "verificationOutputDigest";
        ]
      "PURE-HASH-COMMITMENT" "blocked-before-proof-artifacts" "artifact"
      "official-proof-runner-proof-artifacts-not-ready"
      "blocked-before-runner-invocation" false false
      "proof-runner-not-successful" "proof-runner-not-successful" "not-run";
    proof_runner_expectation ~scenario:"successful-replay"
      ~proof_runner_succeeded:true "DISCLOSED-LEDGER-WRITE-OFFICIAL"
      "proof-runner-prove-and-verify-succeeded-untrusted" "verification"
      "proof-runner-prove-and-verify-succeeded-untrusted"
      "success-untrusted" false false
      "blocked-unverified-proof-runner-contract"
      "blocked-unverified-proof-runner-contract" "replay-input-valid";
    proof_runner_pure_blocked ~scenario:"verified-success" "PURE-HASH-COMMITMENT";
    proof_runner_pure_blocked ~scenario:"verified-byte-constant-success" "PURE-BYTE-CONSTANT-OFFICIAL";
    proof_runner_pure_blocked ~scenario:"verified-field-constant-success" "PURE-FIELD-CONSTANT-OFFICIAL";
    proof_runner_verified ~scenario:"verified-ledger-success"
      "READ-ONLY-LEDGER-DIRECT";
    proof_runner_verified ~scenario:"verified-ledger-bytes-success"
      "READ-ONLY-LEDGER-BYTES";
    proof_runner_verified ~scenario:"verified-ledger-vector-success"
      "READ-ONLY-LEDGER-VECTOR-GENERATED";
    proof_runner_pure_blocked ~scenario:"verified-field-identity-success" "FIELD-IDENTITY-OFFICIAL";
    proof_runner_input_failure ~scenario:"ledger-snapshot-overflow"
      "READ-ONLY-LEDGER-DIRECT" "input-adapter"
      "official-proof-runner-replay-integer-out-of-range:input-adapter:ledgerSnapshots:current_value"
      "replay-input-validation-failed";
    proof_runner_input_failure ~scenario:"ledger-bytes-short-snapshot"
      "READ-ONLY-LEDGER-BYTES" "input-adapter"
      "official-proof-runner-replay-bytes-wrong-exact-width:input-adapter:ledgerSnapshots:ledger_key"
      "replay-input-validation-failed";
    proof_runner_input_failure ~scenario:"ledger-vector-count-mismatch"
      "READ-ONLY-LEDGER-VECTOR-GENERATED" "input-adapter"
      "official-proof-runner-replay-vector-count-mismatch:input-adapter:ledgerSnapshots:ledger_keys"
      "replay-input-validation-failed";
    proof_runner_pure_blocked ~scenario:"field-identity-over-modulus" "FIELD-IDENTITY-OFFICIAL";
    proof_runner_pure_blocked ~scenario:"field-identity-wrong-domain" "FIELD-IDENTITY-OFFICIAL";
    proof_runner_pure_blocked ~scenario:"overwide-public-input" "PURE-HASH-COMMITMENT";
    proof_runner_input_failure ~scenario:"replay-invalid-json"
      "DISCLOSED-LEDGER-WRITE-OFFICIAL" "input-adapter"
      "official-proof-runner-replay-input-invalid-json" "invalid-json";
    proof_runner_input_failure ~scenario:"replay-top-level-array"
      "DISCLOSED-LEDGER-WRITE-OFFICIAL" "input-adapter"
      "official-proof-runner-replay-top-level-not-object"
      "replay-input-validation-failed";
    proof_runner_input_failure ~scenario:"replay-missing-entry-arguments-section"
      "DISCLOSED-LEDGER-WRITE-OFFICIAL" "input-adapter"
      "official-proof-runner-replay-section-missing:input-adapter:entryArguments"
      "replay-input-validation-failed";
    proof_runner_expectation ~scenario:"verifier-reject" "DISCLOSED-LEDGER-WRITE-OFFICIAL"
      "proof-runner-verifier-rejected" "verifier-reject"
      "official-proof-runner-verifier-rejected" "runner-failed" false false
      "proof-runner-not-successful" "proof-runner-not-successful"
      "replay-input-valid";
    proof_runner_expectation ~scenario:"contract-reject" "DISCLOSED-LEDGER-WRITE-OFFICIAL"
      "proof-runner-contract-rejected" "contract-reject"
      "MIDNIGHT-CONTRACT-REJECT" "runner-failed" false false
      "proof-runner-not-successful" "proof-runner-not-successful"
      "replay-input-valid";
    proof_runner_output_failure ~scenario:"proof-output-circuit-mismatch" "DISCLOSED-LEDGER-WRITE-OFFICIAL" "proof-output"
      "official-proof-runner-output-circuit-mismatch:proof-output:circuit";
    proof_runner_output_failure ~scenario:"proof-output-not-object" "DISCLOSED-LEDGER-WRITE-OFFICIAL" "proof-output"
      "official-proof-runner-proof-output-not-object:proof-output:proofOutput";
    proof_runner_output_failure ~scenario:"verification-circuit-mismatch" "DISCLOSED-LEDGER-WRITE-OFFICIAL" "verification"
      "official-proof-runner-verification-circuit-mismatch";
    proof_runner_output_failure ~scenario:"verification-output-not-object" "DISCLOSED-LEDGER-WRITE-OFFICIAL" "verification"
      "official-proof-runner-verification-output-not-object";
    proof_runner_output_failure ~scenario:"verification-success-conflict" "DISCLOSED-LEDGER-WRITE-OFFICIAL" "verification"
      "official-proof-runner-verification-success-flag-conflict";
    proof_runner_output_failure ~scenario:"verification-success-not-boolean" "DISCLOSED-LEDGER-WRITE-OFFICIAL" "verification"
      "official-proof-runner-verification-success-flag-not-boolean";
    proof_runner_verified ~scenario:"verified-disclosed-write-success"
      "DISCLOSED-LEDGER-WRITE-OFFICIAL";
    proof_runner_verified ~scenario:"verified-disclosed-bytes-success"
      "DISCLOSED-LEDGER-BYTES-OFFICIAL";
    proof_runner_verified ~scenario:"verified-disclosed-field-success"
      "DISCLOSED-LEDGER-FIELD-OFFICIAL";
    proof_runner_verified ~scenario:"verified-branch-field-ledger-write-success"
      "BRANCH-SAME-TARGET-LEDGER-FIELD-OFFICIAL";
    proof_runner_verified
      ~scenario:"verified-branch-boolean-ledger-write-success"
      "BRANCH-SAME-TARGET-LEDGER-BOOLEAN-OFFICIAL";
    proof_runner_verified
      ~scenario:"verified-branch-bytes-ledger-write-success"
      "BRANCH-SAME-TARGET-LEDGER-BYTES-OFFICIAL";
    proof_runner_verified ~scenario:"verified-witness-hash-disclose-success"
      "WITNESS-HASH-DISCLOSE-OFFICIAL";
    proof_runner_input_failure ~scenario:"witness-hash-short-return"
      "WITNESS-HASH-DISCLOSE-OFFICIAL"
      "proof-setup"
      "official-proof-runner-replay-bytes-wrong-exact-width:proof-setup:witnessReturns:get_local_witness"
      "replay-input-validation-failed";
    proof_runner_expectation ~scenario:"verified-incomplete-replay-coverage"
      ~proof_runner_succeeded:true
      "PRIVACY-BULLETIN-BOARD"
      "proof-runner-prove-and-verify-succeeded-incomplete-replay-coverage"
      "replay-coverage"
      "proof-runner-prove-and-verify-succeeded-incomplete-replay-coverage"
      "success-trusted-incomplete-replay-coverage" false true
      "blocked-incomplete-proof-circuit-replay-coverage"
      "blocked-incomplete-proof-circuit-replay-coverage" "replay-input-valid";
    proof_runner_pure_blocked ~scenario:"verified-boolean-identity-success" "BOOLEAN-IDENTITY-OFFICIAL";
    proof_runner_pure_blocked ~scenario:"verified-boolean-identity-false-success" "BOOLEAN-IDENTITY-OFFICIAL";
    proof_runner_pure_blocked ~scenario:"boolean-identity-wrong-domain" "BOOLEAN-IDENTITY-OFFICIAL";
    proof_runner_pure_blocked ~scenario:"verified-boolean-value-constant-success" "PURE-BOOLEAN-VALUE-CONSTANT-OFFICIAL";
    proof_runner_expectation ~scenario:"verified-bulletin-bundle-success"
      ~proof_runner_succeeded:true
      "PRIVACY-BULLETIN-BOARD"
      "proof-runner-prove-and-verify-succeeded-verified" "verification"
      "proof-runner-prove-and-verify-succeeded-verified"
      "success-verified" true true "proof-runner-success-trusted"
      "promoted-official-direct-zkir" "replay-bundle-inputs-valid";
    proof_runner_verified ~scenario:"verified-ledger-group-leaf-success"
      "READ-ONLY-LEDGER-GROUP-LEAF";
    proof_runner_pure_blocked ~scenario:"verified-uint64-constant-arithmetic-success" "PURE-CONSTANT-ARITHMETIC-OFFICIAL";
    proof_runner_pure_blocked ~scenario:"verified-unit-exit-success" "PURE-UNIT-EXIT-OFFICIAL";
    proof_runner_pure_blocked ~scenario:"verified-unit-goback-success" "PURE-UNIT-GOBACK-OFFICIAL";
    proof_runner_pure_blocked ~scenario:"verified-byte-identity-success" "PURE-IDENTITY-OFFICIAL";
    proof_runner_pure_blocked ~scenario:"verified-byte5-identity-success" "PURE-IDENTITY-BYTES5-OFFICIAL";
    proof_runner_pure_blocked ~scenario:"verified-uint64-identity-success" "PURE-IDENTITY-UINT-OFFICIAL";
    proof_runner_pure_blocked ~scenario:"verified-string-fixed-byte-concat-success" "STRING-FIXED-BYTE-CONCAT-OFFICIAL";
    proof_runner_pure_blocked ~scenario:"verified-constant-bytes-concat-success" "PURE-CONSTANT-CONCAT-OFFICIAL";
    proof_runner_pure_blocked ~scenario:"verified-fixed-byte-length-success" "PURE-OCTET-LENGTH-OFFICIAL";
    proof_runner_pure_blocked ~scenario:"verified-fixed-byte-slice-success" "PURE-SLICE-OFFICIAL";
    proof_runner_pure_blocked ~scenario:"verified-fixed-byte-index-success" "PURE-FIXED-BYTE-INDEX-OFFICIAL";
    proof_runner_pure_blocked ~scenario:"verified-inspect-replacing-success" "INSPECT-REPLACING-DIRECT-HANDOFF";
    proof_runner_pure_blocked ~scenario:"verified-inspect-replacing-first-success" "INSPECT-REPLACING-FIRST-DIRECT-HANDOFF";
    proof_runner_pure_blocked ~scenario:"verified-inspect-replacing-leading-success" "INSPECT-REPLACING-LEADING-DIRECT-HANDOFF";
    proof_runner_pure_blocked ~scenario:"verified-inspect-tallying-success" "INSPECT-TALLYING-DIRECT-HANDOFF";
    proof_runner_pure_blocked ~scenario:"verified-runtime-string-delimiter-success" "RUNTIME-STRING-DIRECT-HANDOFF";
    proof_runner_pure_blocked ~scenario:"verified-runtime-unstring-delimiter-success" "UNSTRING-DIRECT-HANDOFF";
    proof_runner_pure_blocked ~scenario:"verified-runtime-string-pointer-success" "STRING-POINTER-DIRECT-HANDOFF";
    proof_runner_pure_blocked ~scenario:"verified-runtime-unstring-pointer-success" "UNSTRING-POINTER-DIRECT-HANDOFF";
    proof_runner_pure_blocked ~scenario:"verified-uint64-guarded-increment-success" "PURE-GUARDED-UINT-INCREMENT-OFFICIAL";
    proof_runner_pure_blocked ~scenario:"verified-uint64-guarded-decrement-success" "PURE-GUARDED-UINT-DECREMENT-OFFICIAL";
    proof_runner_pure_blocked ~scenario:"verified-uint64-guarded-add-delta-success" "PURE-GUARDED-UINT-ADD-DELTA-OFFICIAL";
    proof_runner_pure_blocked ~scenario:"verified-uint64-guarded-reversed-add-delta-success" "PURE-GUARDED-UINT-REVERSED-ADD-DELTA-OFFICIAL";
    proof_runner_pure_blocked ~scenario:"verified-uint64-guarded-subtract-delta-success" "PURE-GUARDED-UINT-SUBTRACT-DELTA-OFFICIAL";
    proof_runner_verified ~scenario:"verified-map-insert-success"
      "MAP-LEDGER-WRITE";
    proof_runner_pure_blocked ~scenario:"verified-boolean-binary-success" "PURE-BOOLEAN-BINARY-OFFICIAL";
    proof_runner_pure_blocked ~scenario:"verified-field-equality-success" "PURE-FIELD-EQUALITY-OFFICIAL";
    proof_runner_pure_blocked ~scenario:"verified-vector-length-success" "PURE-VECTOR-LENGTH-OFFICIAL";
    proof_runner_pure_blocked ~scenario:"verified-vector-return-success" "PURE-VECTOR-RETURN-OFFICIAL";
    proof_runner_pure_blocked ~scenario:"vector-return-count-mismatch" "PURE-VECTOR-RETURN-OFFICIAL";
    proof_runner_pure_blocked ~scenario:"vector-return-short-element" "PURE-VECTOR-RETURN-OFFICIAL";
    proof_runner_pure_blocked ~scenario:"vector-return-wrong-domain" "PURE-VECTOR-RETURN-OFFICIAL";
    proof_runner_pure_blocked ~scenario:"verified-uint-vector-return-success" "PURE-UINT-VECTOR-RETURN-GENERATED";
    proof_runner_pure_blocked ~scenario:"uint-vector-return-count-mismatch" "PURE-UINT-VECTOR-RETURN-GENERATED";
    proof_runner_pure_blocked ~scenario:"uint-vector-return-negative" "PURE-UINT-VECTOR-RETURN-GENERATED";
    proof_runner_pure_blocked ~scenario:"uint-vector-return-overflow" "PURE-UINT-VECTOR-RETURN-GENERATED";
    proof_runner_pure_blocked ~scenario:"uint-vector-return-wrong-domain" "PURE-UINT-VECTOR-RETURN-GENERATED";
    proof_runner_pure_blocked ~scenario:"verified-field-vector-return-success" "PURE-FIELD-VECTOR-RETURN-GENERATED";
    proof_runner_pure_blocked ~scenario:"field-vector-return-count-mismatch" "PURE-FIELD-VECTOR-RETURN-GENERATED";
    proof_runner_pure_blocked ~scenario:"field-vector-return-over-modulus" "PURE-FIELD-VECTOR-RETURN-GENERATED";
    proof_runner_pure_blocked ~scenario:"field-vector-return-wrong-domain" "PURE-FIELD-VECTOR-RETURN-GENERATED";
    proof_runner_pure_blocked ~scenario:"verified-boolean-vector-return-success" "PURE-BOOLEAN-VECTOR-RETURN-GENERATED";
    proof_runner_pure_blocked ~scenario:"boolean-vector-return-count-mismatch" "PURE-BOOLEAN-VECTOR-RETURN-GENERATED";
    proof_runner_pure_blocked ~scenario:"boolean-vector-return-wrong-domain" "PURE-BOOLEAN-VECTOR-RETURN-GENERATED";
    proof_runner_pure_blocked ~scenario:"verified-vector-includes-success" "PURE-VECTOR-INCLUDES-OFFICIAL";
    proof_runner_pure_blocked ~scenario:"vector-includes-count-mismatch" "PURE-VECTOR-INCLUDES-OFFICIAL";
    proof_runner_pure_blocked ~scenario:"vector-includes-short-element" "PURE-VECTOR-INCLUDES-OFFICIAL";
    proof_runner_pure_blocked ~scenario:"vector-includes-element-wrong-domain" "PURE-VECTOR-INCLUDES-OFFICIAL";
    proof_runner_pure_blocked ~scenario:"vector-includes-needle-short" "PURE-VECTOR-INCLUDES-OFFICIAL";
    proof_runner_pure_blocked ~scenario:"vector-includes-needle-wrong-domain" "PURE-VECTOR-INCLUDES-OFFICIAL";
    proof_runner_pure_blocked ~scenario:"verified-uint-vector-includes-success" "PURE-UINT-VECTOR-INCLUDES-GENERATED";
    proof_runner_pure_blocked ~scenario:"verified-field-vector-includes-success" "PURE-FIELD-VECTOR-INCLUDES-GENERATED";
    proof_runner_pure_blocked ~scenario:"verified-boolean-vector-includes-success" "PURE-BOOLEAN-VECTOR-INCLUDES-GENERATED";
    proof_runner_pure_blocked ~scenario:"boolean-vector-includes-count-mismatch" "PURE-BOOLEAN-VECTOR-INCLUDES-GENERATED";
    proof_runner_pure_blocked ~scenario:"boolean-vector-includes-element-wrong-domain" "PURE-BOOLEAN-VECTOR-INCLUDES-GENERATED";
    proof_runner_pure_blocked ~scenario:"boolean-vector-includes-needle-wrong-domain" "PURE-BOOLEAN-VECTOR-INCLUDES-GENERATED";
    proof_runner_pure_blocked ~scenario:"verified-uint-vector-index-success" "PURE-UINT-VECTOR-INDEX-GENERATED";
    proof_runner_pure_blocked ~scenario:"uint-vector-index-count-mismatch" "PURE-UINT-VECTOR-INDEX-GENERATED";
    proof_runner_pure_blocked ~scenario:"uint-vector-index-negative" "PURE-UINT-VECTOR-INDEX-GENERATED";
    proof_runner_pure_blocked ~scenario:"uint-vector-index-overflow" "PURE-UINT-VECTOR-INDEX-GENERATED";
    proof_runner_pure_blocked ~scenario:"uint-vector-index-wrong-domain" "PURE-UINT-VECTOR-INDEX-GENERATED";
    proof_runner_pure_blocked ~scenario:"uint-vector-index-index-negative" "PURE-UINT-VECTOR-INDEX-GENERATED";
    proof_runner_pure_blocked ~scenario:"uint-vector-index-index-wrong-domain" "PURE-UINT-VECTOR-INDEX-GENERATED";
    proof_runner_pure_blocked ~scenario:"verified-field-vector-index-success" "PURE-FIELD-VECTOR-INDEX-GENERATED";
    proof_runner_pure_blocked ~scenario:"verified-boolean-vector-index-success" "PURE-BOOLEAN-VECTOR-INDEX-GENERATED";
    proof_runner_pure_blocked ~scenario:"boolean-vector-index-count-mismatch" "PURE-BOOLEAN-VECTOR-INDEX-GENERATED";
    proof_runner_pure_blocked ~scenario:"boolean-vector-index-element-wrong-domain" "PURE-BOOLEAN-VECTOR-INDEX-GENERATED";
    proof_runner_pure_blocked ~scenario:"boolean-vector-index-index-negative" "PURE-BOOLEAN-VECTOR-INDEX-GENERATED";
    proof_runner_pure_blocked ~scenario:"boolean-vector-index-index-wrong-domain" "PURE-BOOLEAN-VECTOR-INDEX-GENERATED";
    proof_runner_pure_blocked ~scenario:"verified-vector-index-success" "PURE-VECTOR-INDEX-OFFICIAL";
    proof_runner_pure_blocked ~scenario:"vector-index-count-mismatch" "PURE-VECTOR-INDEX-OFFICIAL";
    proof_runner_pure_blocked ~scenario:"vector-index-short-element" "PURE-VECTOR-INDEX-OFFICIAL";
    proof_runner_pure_blocked ~scenario:"vector-index-element-wrong-domain" "PURE-VECTOR-INDEX-OFFICIAL";
    proof_runner_pure_blocked ~scenario:"vector-index-index-negative" "PURE-VECTOR-INDEX-OFFICIAL";
    proof_runner_pure_blocked ~scenario:"vector-index-index-wrong-domain" "PURE-VECTOR-INDEX-OFFICIAL";
    proof_runner_pure_blocked ~scenario:"byte-identity-short-input" "PURE-IDENTITY-OFFICIAL";
    proof_runner_pure_blocked ~scenario:"uint64-identity-negative" "PURE-IDENTITY-UINT-OFFICIAL";
    proof_runner_pure_blocked ~scenario:"uint64-identity-overflow" "PURE-IDENTITY-UINT-OFFICIAL";
  ]

let proof_runner_raw_expectation_matches json expected =
  (match (string_path json [ "propertyReplay"; "scenario" ], expected.scenario) with
  | Some actual, Some expected -> String.equal actual expected
  | Some _, None -> false
  | None, _ -> true)
  && string_path json [ "contract" ] = Some expected.contract
  && string_path json [ "status" ] = Some expected.status
  && string_path json [ "machineStatus"; "phase" ] = Some expected.phase
  && string_path json [ "machineStatus"; "code" ] = Some expected.code
  && string_path json [ "machineStatus"; "status" ] = Some expected.status
  && string_path json [ "machineStatus"; "outcome" ] = Some expected.outcome
  && bool_path json [ "officialZkir" ] = Some expected.official_success
  && bool_path json [ "rawZkirEmitted" ] = Some expected.official_success
  && bool_path json [ "proofRunnerSuccessTrusted" ]
     = Some expected.trusted_success
  && bool_path json [ "machineStatus"; "officialSuccessAllowed" ]
     = Some expected.official_success
  && bool_path json [ "machineStatus"; "proofRunnerSuccessTrusted" ]
     = Some expected.trusted_success
  && bool_path json [ "machineStatus"; "proofRunnerSucceeded" ]
     = Some expected.proof_runner_succeeded
  && string_path json [ "officialSuccessGateStatus" ]
     = Some expected.gate_status
  && string_path json [ "officialSuccessPromotionStatus" ]
     = Some expected.promotion_status
  && string_path json [ "machineStatus"; "officialSuccessGateStatus" ]
     = Some expected.gate_status
  && string_path json [ "machineStatus"; "officialSuccessPromotionStatus" ]
     = Some expected.promotion_status
  && string_path json [ "replayInputValidationStatus" ]
     = Some expected.replay_input_validation_status
  && bool_path json [ "digestBinding"; "complete" ]
     = Some (expected.missing_digest_fields = [])
  && string_list_path json [ "digestBinding"; "missingDigestFields" ]
     = Some expected.missing_digest_fields

let proof_runner_raw_exact_scenario_count json =
  proof_runner_raw_expectations
  |> List.fold_left
       (fun count expected ->
         if proof_runner_raw_expectation_matches json expected then count + 1
         else count)
       0

let proof_runner_known_scenario scenario =
  proof_runner_raw_expectations
  |> List.exists (fun expected ->
         match expected.scenario with
         | Some expected_scenario -> String.equal expected_scenario scenario
         | None -> false)

let proof_runner_raw_scenario_match_count scenario json =
  proof_runner_raw_expectations
  |> List.fold_left
       (fun count expected ->
         match expected.scenario with
         | Some expected_scenario
           when String.equal expected_scenario scenario
                && proof_runner_raw_expectation_matches json expected ->
             count + 1
         | _ -> count)
       0

let validate_proof_runner_raw_scenario_marker json errors =
  match string_path json [ "propertyReplay"; "scenario" ] with
  | None -> errors
  | Some scenario ->
      let errors =
        if proof_runner_known_scenario scenario then errors
        else
          add_error errors
            (Printf.sprintf "propertyReplay.scenario unknown proof-runner scenario %S"
               scenario)
      in
      let matching_count = proof_runner_raw_scenario_match_count scenario json in
      if matching_count = 1 then errors
      else
        add_error errors
          (Printf.sprintf
             "propertyReplay.scenario %S did not match the proof-runner replay artifact"
             scenario)

let require_json_equal label path expected actual errors =
  if actual = expected then errors
  else
    add_error errors
      (Printf.sprintf "%s changed: expected %s got %s"
         (String.concat "." (label :: path))
         (Yojson.Safe.to_string expected)
         (Yojson.Safe.to_string actual))

let require_projected_json_path_equal label prefix expected actual path errors =
  let full_path = prefix @ path in
  match (value_path expected path, value_path actual path) with
  | Some expected_value, Some actual_value ->
      require_json_equal label full_path expected_value actual_value errors
  | Some expected_value, None ->
      add_error errors
        (Printf.sprintf "%s missing; expected %s"
           (String.concat "." (label :: full_path))
           (Yojson.Safe.to_string expected_value))
  | None, Some actual_value ->
      add_error errors
        (Printf.sprintf "%s unexpected value %s"
           (String.concat "." (label :: full_path))
           (Yojson.Safe.to_string actual_value))
  | None, None -> errors

let validate_proof_runner_machine_projection ~label artifact projection errors =
  let errors =
    errors
    |> require_string projection [ "officialDirectProofRunnerMachine"; "format" ]
         "cabol-official-proof-runner-machine-summary"
    |> require_int projection [ "officialDirectProofRunnerMachine"; "version" ] 1
    |> require_string projection
         [ "officialDirectProofRunnerMachine"; "target" ]
         "MIDNIGHT-ZKIR-V1"
    |> require_string projection
         [ "officialDirectProofRunnerMachine"; "backendMode" ]
         "official-direct-zkir"
    |> require_string projection
         [ "officialDirectProofRunnerMachine"; "artifact" ]
         "contract.midnight-proof-runner-replay.json"
  in
  let compare_string artifact_path projection_path errors =
    match (string_path artifact artifact_path, string_path projection projection_path) with
    | Some expected, Some actual when String.equal expected actual -> errors
    | Some expected, Some actual ->
        add_error errors
          (Printf.sprintf "%s expected %S, got %S"
             (String.concat "." (label :: projection_path))
             expected actual)
    | Some expected, None ->
        add_error errors
          (Printf.sprintf "%s expected string %S"
             (String.concat "." (label :: projection_path))
             expected)
    | None, _ ->
        add_error errors
          (Printf.sprintf "%s expected source artifact string"
             (String.concat "." artifact_path))
  in
  let errors =
    errors
    |> compare_string [ "machineStatus"; "phase" ]
         [ "officialDirectProofRunnerMachine"; "machineStatus"; "phase" ]
    |> compare_string [ "machineStatus"; "code" ]
         [ "officialDirectProofRunnerMachine"; "machineStatus"; "code" ]
    |> compare_string [ "machineStatus"; "status" ]
         [ "officialDirectProofRunnerMachine"; "machineStatus"; "status" ]
    |> compare_string [ "machineStatus"; "outcome" ]
         [ "officialDirectProofRunnerMachine"; "machineStatus"; "outcome" ]
  in
  let errors =
    match
      ( int_path artifact [ "machineDiagnosticCount" ],
        int_path projection
          [ "officialDirectProofRunnerMachine"; "machineDiagnosticCount" ] )
    with
    | Some expected, Some actual when expected = actual -> errors
    | Some expected, Some actual ->
        add_error errors
          (Printf.sprintf
             "%s.officialDirectProofRunnerMachine.machineDiagnosticCount expected %d, got %d"
             label expected actual)
    | Some expected, None ->
        add_error errors
          (Printf.sprintf
             "%s.officialDirectProofRunnerMachine.machineDiagnosticCount expected integer %d"
             label expected)
    | None, _ ->
        add_error errors "artifact.machineDiagnosticCount expected integer"
  in
  match
    ( list_path artifact [ "machineDiagnostics" ],
      list_path projection
        [ "officialDirectProofRunnerMachine"; "machineDiagnostics" ] )
  with
  | Some expected, Some actual ->
      require_json_equal label
        [ "officialDirectProofRunnerMachine"; "machineDiagnostics" ]
        (`List expected) (`List actual) errors
  | Some _, None ->
      add_error errors
        (label
       ^ ".officialDirectProofRunnerMachine.machineDiagnostics expected array")
  | None, _ -> add_error errors "artifact.machineDiagnostics expected array"

let validate_proof_runner_wrapper json =
  let errors =
    []
    |> require_string json [ "format" ]
         "cabol-generated-proof-runner-replay-file"
    |> require_int json [ "version" ] 1
    |> require_string json [ "sourceProperty" ]
         "midnight-proof-runner-replay-schema"
    |> require_string json [ "target" ] "MIDNIGHT-ZKIR-V1"
    |> require_string json [ "backendMode" ] "official-direct-zkir"
    |> require_present json [ "scenario" ]
    |> require_present json [ "artifact" ]
    |> require_present json [ "manifest" ]
    |> require_present json [ "proofIndex" ]
  in
  match value_path json [ "artifact" ] with
  | Some artifact ->
      let errors = errors @ validate_proof_runner_raw artifact in
      let errors = validate_proof_runner_raw_scenario_marker artifact errors in
      let errors =
        match string_path json [ "scenario" ] with
        | Some scenario ->
            let errors =
              if proof_runner_known_scenario scenario then errors
              else
                add_error errors
                  (Printf.sprintf
                     "scenario unknown proof-runner scenario %S" scenario)
            in
            let errors =
              if proof_runner_raw_scenario_match_count scenario artifact = 1 then
                errors
              else
                add_error errors
                  (Printf.sprintf
                     "scenario %S did not match the proof-runner replay artifact"
                     scenario)
            in
            (match string_path artifact [ "propertyReplay"; "scenario" ] with
            | Some artifact_scenario
              when String.equal scenario artifact_scenario ->
                errors
            | Some artifact_scenario ->
                add_error errors
                  (Printf.sprintf
                     "scenario %S did not match artifact.propertyReplay.scenario %S"
                     scenario artifact_scenario)
            | None -> errors)
        | None -> errors
      in
      let errors =
        match value_path json [ "manifest" ] with
        | Some manifest ->
            validate_proof_runner_machine_projection ~label:"manifest" artifact
              manifest errors
        | None -> errors
      in
      let errors =
        match value_path json [ "proofIndex" ] with
        | Some proof_index ->
            validate_proof_runner_machine_projection ~label:"proofIndex"
              artifact proof_index errors
        | None -> errors
      in
      let exact_replay = errors = [] in
      (exact_replay, errors)
  | None -> (false, errors)

let validate_direct_comparison_circuit circuit errors =
  let errors =
    errors
    |> require_string_present circuit [ "compactName" ]
    |> require_string_present circuit [ "comparisonState" ]
    |> require_string_present circuit [ "comparisonResult" ]
    |> require_string_one_of circuit [ "comparisonKind" ]
         [
           "proof-zkir-byte-reference";
           "pure-runtime-reference";
           "skipped-ineligible";
         ]
    |> require_bool_present circuit [ "eligible" ]
    |> require_bool_present circuit [ "requiredForProof" ]
  in
  let rows, errors = require_list circuit [ "machineDiagnostics" ] errors in
  let errors =
    match int_path circuit [ "machineDiagnosticCount" ] with
    | Some count when count = List.length rows -> errors
    | Some count ->
        add_error errors
          (Printf.sprintf
             "circuit machineDiagnosticCount expected %d, got %d"
             (List.length rows) count)
    | None -> add_error errors "circuit machineDiagnosticCount expected integer"
  in
  let errors = require_machine_diagnostic_skeleton_rows rows errors in
  match
    ( string_path circuit [ "comparisonKind" ],
      bool_path circuit [ "requiredForProof" ],
      bool_path circuit [ "eligible" ] )
  with
  | Some "proof-zkir-byte-reference", Some true, Some true ->
      errors
      |> require_string circuit [ "managedReferenceKind" ] "proof-zkir"
      |> require_bool_present circuit [ "managedReferenceReleaseEligible" ]
      |> require_bool_present circuit [ "releaseComparisonEligible" ]
      |> require_bool_present circuit [ "byteComparisonAvailable" ]
      |> require_bool_present circuit [ "runtimeComparisonAvailable" ]
  | Some "pure-runtime-reference", Some false, Some true ->
      errors
      |> require_string_one_of circuit [ "managedReferenceKind" ]
           [ "pure-runtime"; "impure-witness-runtime" ]
      |> require_bool circuit [ "byteComparisonAvailable" ] false
      |> require_bool_present circuit [ "runtimeComparisonAvailable" ]
      |> require_bool_present circuit [ "releaseComparisonEligible" ]
  | Some "skipped-ineligible", _, Some false ->
      errors
      |> require_string circuit [ "comparisonState" ] "skipped-ineligible"
      |> require_string circuit [ "comparisonResult" ] "skipped-ineligible"
      |> require_string circuit [ "directArtifactKind" ] "none"
      |> require_bool circuit [ "byteComparisonAvailable" ] false
      |> require_bool circuit [ "runtimeComparisonAvailable" ] false
  | Some "proof-zkir-byte-reference", _, _ ->
      add_error errors
        "proof-zkir-byte-reference circuit expected eligible=true and requiredForProof=true"
  | Some "pure-runtime-reference", _, _ ->
      add_error errors
        "pure-runtime-reference circuit expected eligible=true and requiredForProof=false"
  | Some "skipped-ineligible", _, _ ->
      add_error errors "skipped-ineligible circuit expected eligible=false"
  | _ -> errors

let validate_direct_comparison_raw json =
  let errors =
    []
    |> require_string json [ "format" ] "cabol-direct-zkir-comparison"
    |> require_string json [ "target" ] "MIDNIGHT-ZKIR-V1"
    |> require_bool json [ "managedReferenceReleaseEligible" ] false
  in
  let circuits, errors = require_list json [ "circuits" ] errors in
  let errors =
    if circuits = [] then add_error errors "circuits must not be empty"
    else errors
  in
  let errors =
    circuits
    |> List.fold_left
         (fun errors circuit -> validate_direct_comparison_circuit circuit errors)
         errors
  in
  require_machine_diagnostic_rows ~layer:"direct-zkir-comparison"
    ~location_kind:"direct-zkir-comparison-circuit"
    ~artifact:"contract.direct-zkir-comparison.json" json errors

let direct_comparison_projection_paths =
  [
    [ "format" ];
    [ "version" ];
    [ "target" ];
    [ "artifact" ];
    [ "status" ];
    [ "rawZkirEmitted" ];
    [ "managedReferenceProvenance" ];
    [ "managedReferenceTrustStatus" ];
    [ "managedReferenceReleaseEligible" ];
    [ "managedReferenceProvenanceEvidence" ];
    [ "eligibleCircuits" ];
    [ "proofCircuits" ];
    [ "comparisonSummary" ];
    [ "machineDiagnosticCount" ];
    [ "machineDiagnostics" ];
    [ "officialDirectComparisonGate" ];
    [ "circuitResults" ];
  ]

let validate_direct_comparison_manifest_projection ~label comparison manifest
    errors =
  let expected =
    Backend.direct_zkir_comparison_manifest_summary_json comparison
  in
  match value_path manifest [ "directZkirComparisonStatus" ] with
  | Some actual ->
      direct_comparison_projection_paths
      |> List.fold_left
           (fun errors path ->
             require_projected_json_path_equal label
               [ "directZkirComparisonStatus" ]
               expected actual path errors)
           errors
  | None ->
      add_error errors (label ^ ".directZkirComparisonStatus expected value")

let validate_direct_comparison_gate_projection ~label comparison manifest errors =
  let expected = Backend.official_direct_comparison_gate_json comparison in
  match value_path manifest [ "officialDirectComparisonGate" ] with
  | Some actual ->
      require_json_equal label [ "officialDirectComparisonGate" ] expected
        actual errors
  | None ->
      add_error errors (label ^ ".officialDirectComparisonGate expected value")

type direct_comparison_scenario_expectation = {
  compact_name : string;
  comparison_state : string;
  comparison_result : string;
  provenance : string;
  trust_status : string;
  machine_code : string option;
  byte_available_count : int;
  byte_match_count : int;
  byte_mismatch_count : int;
  release_match_count : int;
  release_ineligible_match_count : int;
}

let direct_comparison_scenario_expectation_for_outcome compact_name outcome =
  match outcome with
  | "missing-managed-proof-reference" ->
      Some
        {
          compact_name;
          comparison_state = "waiting-for-managed-zkir-reference";
          comparison_result = "byte-comparison-unavailable";
          provenance = "managed-reference-unavailable-or-untrusted";
          trust_status = "managed-reference-release-ineligible";
          machine_code =
            Some "MIDNIGHT-COMPARISON-MANAGED-ZKIR-REFERENCE-MISSING";
          byte_available_count = 0;
          byte_match_count = 0;
          byte_mismatch_count = 0;
          release_match_count = 0;
          release_ineligible_match_count = 0;
        }
  | "managed-proof-byte-mismatch" ->
      Some
        {
          compact_name;
          comparison_state = "ready-for-byte-comparison";
          comparison_result = "byte-mismatch";
          provenance = "compact-managed-toolchain-output";
          trust_status = "compact-managed-reference-unaudited";
          machine_code = Some "MIDNIGHT-COMPARISON-BYTE-MISMATCH";
          byte_available_count = 1;
          byte_match_count = 0;
          byte_mismatch_count = 1;
          release_match_count = 0;
          release_ineligible_match_count = 0;
        }
  | "managed-proof-byte-match" ->
      Some
        {
          compact_name;
          comparison_state = "ready-for-byte-comparison";
          comparison_result = "byte-match";
          provenance = "compact-managed-toolchain-output";
          trust_status = "compact-managed-reference-unaudited";
          machine_code = None;
          byte_available_count = 1;
          byte_match_count = 1;
          byte_mismatch_count = 0;
          release_match_count = 0;
          release_ineligible_match_count = 1;
        }
  | _ -> None

let direct_comparison_scenario_expectation = function
  | "missing-managed-proof-reference" ->
      direct_comparison_scenario_expectation_for_outcome "set_value"
        "missing-managed-proof-reference"
  | "managed-proof-byte-mismatch" ->
      direct_comparison_scenario_expectation_for_outcome "set_value"
        "managed-proof-byte-mismatch"
  | "managed-proof-byte-match" ->
      direct_comparison_scenario_expectation_for_outcome "set_value"
        "managed-proof-byte-match"
  | "disclosed-bytes-missing-managed-proof-reference" ->
      direct_comparison_scenario_expectation_for_outcome "set_key"
        "missing-managed-proof-reference"
  | "disclosed-bytes-managed-proof-byte-mismatch" ->
      direct_comparison_scenario_expectation_for_outcome "set_key"
        "managed-proof-byte-mismatch"
  | "disclosed-bytes-managed-proof-byte-match" ->
      direct_comparison_scenario_expectation_for_outcome "set_key"
        "managed-proof-byte-match"
  | "disclosed-field-missing-managed-proof-reference" ->
      direct_comparison_scenario_expectation_for_outcome "set_field"
        "missing-managed-proof-reference"
  | "disclosed-field-managed-proof-byte-mismatch" ->
      direct_comparison_scenario_expectation_for_outcome "set_field"
        "managed-proof-byte-mismatch"
  | "disclosed-field-managed-proof-byte-match" ->
      direct_comparison_scenario_expectation_for_outcome "set_field"
        "managed-proof-byte-match"
  | _ -> None

let direct_comparison_known_scenarios =
  [
    "missing-managed-proof-reference";
    "managed-proof-byte-mismatch";
    "managed-proof-byte-match";
    "disclosed-bytes-missing-managed-proof-reference";
    "disclosed-bytes-managed-proof-byte-mismatch";
    "disclosed-bytes-managed-proof-byte-match";
    "disclosed-field-missing-managed-proof-reference";
    "disclosed-field-managed-proof-byte-mismatch";
    "disclosed-field-managed-proof-byte-match";
  ]

let validate_direct_comparison_scenario_contract ~label scenario comparison
    errors =
  match direct_comparison_scenario_expectation scenario with
  | None ->
      add_error errors
        (Printf.sprintf
           "%s.scenario expected one of %s; got %S" label
           (String.concat ", " direct_comparison_known_scenarios)
           scenario)
  | Some expected ->
      let errors =
        errors
        |> require_string comparison [ "managedReferenceProvenance" ]
             expected.provenance
        |> require_string comparison [ "managedReferenceTrustStatus" ]
             expected.trust_status
        |> require_bool comparison [ "managedReferenceReleaseEligible" ] false
        |> require_int comparison
             [ "comparisonSummary"; "byteComparisonAvailableCount" ]
             expected.byte_available_count
        |> require_int comparison [ "comparisonSummary"; "byteComparisonMatchCount" ]
             expected.byte_match_count
        |> require_int comparison
             [ "comparisonSummary"; "byteComparisonMismatchCount" ]
             expected.byte_mismatch_count
        |> require_int comparison
             [ "comparisonSummary"; "releaseEligibleByteComparisonMatchCount" ]
             expected.release_match_count
        |> require_int comparison
             [ "comparisonSummary"; "releaseIneligibleByteComparisonMatchCount" ]
             expected.release_ineligible_match_count
      in
      let errors =
        match list_path comparison [ "circuits" ] with
        | Some [ circuit ] ->
            errors
            |> require_string circuit [ "compactName" ] expected.compact_name
            |> require_string circuit [ "comparisonState" ]
                 expected.comparison_state
            |> require_string circuit [ "comparisonResult" ]
                 expected.comparison_result
            |> require_string circuit [ "managedReferenceProvenance" ]
                 expected.provenance
            |> require_string circuit [ "managedReferenceTrustStatus" ]
                 expected.trust_status
        | Some circuits ->
            add_error errors
              (Printf.sprintf
                 "%s.scenario %S expected one comparison circuit, got %d"
                 label scenario (List.length circuits))
        | None ->
            add_error errors
              (Printf.sprintf "%s.scenario %S expected comparison circuits"
                 label scenario)
      in
      match expected.machine_code with
      | None ->
          let errors =
            errors |> require_int comparison [ "machineDiagnosticCount" ] 0
          in
          (match list_path comparison [ "machineDiagnostics" ] with
          | Some [] -> errors
          | Some rows ->
              add_error errors
                (Printf.sprintf
                   "%s.scenario %S expected no machineDiagnostics, got %d"
                   label scenario (List.length rows))
          | None ->
              add_error errors
                (Printf.sprintf
                   "%s.scenario %S expected machineDiagnostics array" label
                   scenario))
      | Some code -> (
          let errors =
            errors |> require_int comparison [ "machineDiagnosticCount" ] 1
          in
          match list_path comparison [ "machineDiagnostics" ] with
          | Some [ row ] ->
              errors
              |> require_string row [ "code" ] code
              |> require_string row [ "location"; "compactName" ]
                   expected.compact_name
              |> require_string row [ "location"; "comparisonState" ]
                   expected.comparison_state
              |> require_string row [ "location"; "comparisonResult" ]
                   expected.comparison_result
          | Some rows ->
              add_error errors
                (Printf.sprintf
                   "%s.scenario %S expected one machineDiagnostic, got %d"
                   label scenario (List.length rows))
          | None ->
              add_error errors
                (Printf.sprintf
                   "%s.scenario %S expected machineDiagnostics array" label
                   scenario))

let direct_comparison_exact_scenario_count comparison =
  direct_comparison_known_scenarios
  |> List.fold_left
       (fun count scenario ->
         let errors =
           validate_direct_comparison_scenario_contract
             ~label:"raw-direct-comparison" scenario comparison []
         in
         if errors = [] then count + 1 else count)
       0

let validate_direct_comparison_wrapper json =
  let errors =
    []
    |> require_string json [ "format" ]
         "cabol-generated-direct-comparison-replay-file"
    |> require_int json [ "version" ] 1
    |> require_string json [ "sourceProperty" ]
         "midnight-direct-comparison-machine-schema"
    |> require_string json [ "target" ] "MIDNIGHT-ZKIR-V1"
    |> require_string json [ "backendMode" ] "official-direct-zkir"
    |> require_present json [ "scenario" ]
    |> require_present json [ "comparison" ]
    |> require_present json [ "manifest" ]
  in
  match value_path json [ "comparison" ] with
  | Some comparison ->
      let errors = errors @ validate_direct_comparison_raw comparison in
      let errors =
        match value_path json [ "manifest" ] with
        | Some manifest ->
            errors
            |> validate_direct_comparison_manifest_projection ~label:"manifest"
                 comparison manifest
            |> validate_direct_comparison_gate_projection ~label:"manifest"
                 comparison manifest
        | None -> errors
      in
      let errors =
        match string_path json [ "scenario" ] with
        | Some scenario ->
            validate_direct_comparison_scenario_contract ~label:"wrapper"
              scenario comparison errors
        | None -> errors
      in
      let exact_replay = errors = [] in
      (exact_replay, errors)
  | None -> (false, errors)

let classify json =
  match string_path json [ "format" ] with
  | Some "cabol-generated-invalid-profile-replay" -> Generated_invalid_profile
  | Some "cabol-generated-proof-runner-replay-file" -> Proof_runner_wrapper
  | Some "cabol-official-proof-runner-replay-artifact" -> Proof_runner_raw
  | Some "cabol-generated-direct-comparison-replay-file" ->
      Direct_comparison_wrapper
  | Some "cabol-direct-zkir-comparison" -> Direct_comparison_raw
  | _ -> Unsupported

let validate_json json =
  match classify json with
  | Generated_invalid_profile ->
      let exact_replay, errors = validate_generated_invalid json in
      (Generated_invalid_profile, exact_replay, errors)
  | Proof_runner_wrapper ->
      let exact_replay, errors = validate_proof_runner_wrapper json in
      (Proof_runner_wrapper, exact_replay, errors)
  | Proof_runner_raw ->
      let errors =
        validate_proof_runner_raw json
        |> validate_proof_runner_raw_scenario_marker json
      in
      let exact_replay =
        errors = [] && proof_runner_raw_exact_scenario_count json = 1
      in
      (Proof_runner_raw, exact_replay, errors)
  | Direct_comparison_wrapper ->
      let exact_replay, errors = validate_direct_comparison_wrapper json in
      (Direct_comparison_wrapper, exact_replay, errors)
  | Direct_comparison_raw ->
      let errors = validate_direct_comparison_raw json in
      let exact_replay =
        errors = [] && direct_comparison_exact_scenario_count json = 1
      in
      (Direct_comparison_raw, exact_replay, errors)
  | Unsupported -> (Unsupported, false, [])

let machine_diagnostic_count json =
  match classify json with
  | Generated_invalid_profile ->
      int_path json [ "diagnosticRoundtrip"; "observedDiagnosticCount" ]
  | Proof_runner_wrapper -> (
      match value_path json [ "artifact" ] with
      | Some artifact -> int_path artifact [ "machineDiagnosticCount" ]
      | None -> None)
  | Direct_comparison_wrapper -> (
      match value_path json [ "comparison" ] with
      | Some comparison -> int_path comparison [ "machineDiagnosticCount" ]
      | None -> None)
  | _ -> int_path json [ "machineDiagnosticCount" ]

let file_result_of_json path json =
  let artifact_kind, exact_replay, errors = validate_json json in
  let format = string_path json [ "format" ] in
  let status =
    match artifact_kind with
    | Unsupported -> "skipped-unsupported-format"
    | _ when errors = [] -> "valid"
    | _ -> "invalid"
  in
  {
    path;
    artifact_kind;
    format;
    status;
    exact_replay;
    machine_diagnostic_count = machine_diagnostic_count json;
    errors = List.rev errors;
  }

let file_result_of_path path =
  try file_result_of_json path (Yojson.Safe.from_file path) with
  | Yojson.Json_error msg ->
      {
        path;
        artifact_kind = Unsupported;
        format = None;
        status = "invalid-json";
        exact_replay = false;
        machine_diagnostic_count = None;
        errors = [ msg ];
      }
  | Sys_error msg ->
      {
        path;
        artifact_kind = Unsupported;
        format = None;
        status = "read-error";
        exact_replay = false;
        machine_diagnostic_count = None;
        errors = [ msg ];
      }

let input_files input_path =
  if not (Sys.file_exists input_path) then
    invalid_arg ("replay input not found: " ^ input_path)
  else if Sys.is_directory input_path then
    Sys.readdir input_path
    |> Array.to_list
    |> List.filter (String.ends_with ~suffix:".json")
    |> List.sort String.compare
    |> List.map (Filename.concat input_path)
  else [ input_path ]

let replay_path input_path =
  let files = input_files input_path in
  let results = List.map file_result_of_path files in
  let supported_count =
    List.fold_left
      (fun count file ->
        match file.artifact_kind with Unsupported -> count | _ -> count + 1)
      0 results
  in
  let valid_count =
    List.fold_left
      (fun count file ->
        if file.artifact_kind <> Unsupported && file.errors = [] then count + 1
        else count)
      0 results
  in
  let invalid_count =
    List.fold_left
      (fun count file ->
        if file.errors <> [] then count + 1 else count)
      0 results
  in
  (* DEF-E-28: unsupported files that also carry errors (unreadable or
     malformed JSON) used to be excluded from skipped_count, so
     supportedCount + skippedFileCount no longer summed to totalFileCount
     and the summary under-reported what was skipped. Count by artifact
     kind regardless of errors; invalidCount still tracks the error side. *)
  let skipped_count =
    List.fold_left
      (fun count file ->
        if file.artifact_kind = Unsupported then count + 1 else count)
      0 results
  in
  {
    input_path;
    files = results;
    supported_count;
    valid_count;
    invalid_count;
    skipped_count;
  }

let has_errors result = result.supported_count = 0 || result.invalid_count > 0

let exact_replay_count result =
  result.files
  |> List.fold_left
       (fun count file ->
         if
           file.artifact_kind <> Unsupported
           && file.errors = [] && file.exact_replay
         then count + 1
         else count)
       0

let generic_replay_count result =
  result.files
  |> List.fold_left
       (fun count file ->
         if
           file.artifact_kind <> Unsupported
           && file.errors = [] && not file.exact_replay
         then count + 1
         else count)
       0

let file_result_to_yojson file =
  `Assoc
    [
      ("path", `String file.path);
      ("artifactKind", `String (artifact_kind_to_string file.artifact_kind));
      ( "format",
        match file.format with Some value -> `String value | None -> `Null );
      ("status", `String file.status);
      ("exactReplay", `Bool file.exact_replay);
      ( "machineDiagnosticCount",
        match file.machine_diagnostic_count with
        | Some count -> `Int count
        | None -> `Null );
      ("errors", `List (List.map (fun error -> `String error) file.errors));
    ]

let to_yojson result =
  let exact_count = exact_replay_count result in
  let generic_count = generic_replay_count result in
  `Assoc
    [
      ("format", `String "cabol-midnight-replay-summary");
      ("version", `Int 1);
      ("target", `String "MIDNIGHT-ZKIR-V1");
      ("inputPath", `String result.input_path);
      ("status", `String (if has_errors result then "failed" else "ok"));
      ("supportedCount", `Int result.supported_count);
      ("validCount", `Int result.valid_count);
      ("invalidCount", `Int result.invalid_count);
      ("skippedJsonCount", `Int result.skipped_count);
      ("totalFileCount", `Int (List.length result.files));
      ("supportedFileCount", `Int result.supported_count);
      ("validFileCount", `Int result.valid_count);
      ("invalidFileCount", `Int result.invalid_count);
      ("skippedFileCount", `Int result.skipped_count);
      ("unsupportedFileCount", `Int result.skipped_count);
      ("exactReplayCount", `Int exact_count);
      ("genericReplayCount", `Int generic_count);
      ("files", `List (List.map file_result_to_yojson result.files));
    ]

let to_string result = to_yojson result |> Yojson.Safe.to_string

let human_summary result =
  let header =
    Printf.sprintf
      "Replay summary: %s supported=%d valid=%d invalid=%d skippedJson=%d exactReplay=%d genericReplay=%d"
      (if has_errors result then "failed" else "ok")
      result.supported_count result.valid_count result.invalid_count
      result.skipped_count (exact_replay_count result)
      (generic_replay_count result)
  in
  let lines =
    result.files
    |> List.map (fun file ->
           let base =
             Printf.sprintf "%s: %s %s" file.path
               (artifact_kind_to_string file.artifact_kind)
               file.status
           in
           match file.errors with
           | [] -> base
           | errors -> base ^ " (" ^ String.concat "; " errors ^ ")")
  in
  String.concat "\n" (header :: lines)
