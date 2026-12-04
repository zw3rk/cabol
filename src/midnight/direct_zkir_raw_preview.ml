let string_list_json values =
  `List (List.map (fun value -> `String value) values)

let assoc name = function
  | `Assoc fields -> List.assoc_opt name fields
  | _ -> None

let assoc_string name json =
  match assoc name json with Some (`String value) -> Some value | _ -> None

let assoc_bool name json =
  match assoc name json with Some (`Bool value) -> Some value | _ -> None

let assoc_int name json =
  match assoc name json with Some (`Int value) -> Some value | _ -> None

let assoc_list name json =
  match assoc name json with Some (`List values) -> values | _ -> []

let assoc_string_list name json =
  assoc_list name json
  |> List.filter_map (function `String value -> Some value | _ -> None)

let opt_string_field name = function
  | None -> []
  | Some value -> [ (name, `String value) ]

let opt_json_field name = function
  | None -> []
  | Some value -> [ (name, value) ]

let join_csv values = String.concat ", " values

let raw_preview_path compact_name =
  Printf.sprintf "direct-zkir/raw-preview/%s.zkir.preview" compact_name

let raw_preview_map_path compact_name = raw_preview_path compact_name ^ ".map.json"

let raw_preview_program_path compact_name =
  raw_preview_path compact_name ^ ".program.json"

let line_count text =
  if text = "" then 0
  else
    text |> String.split_on_char '\n'
    |> List.filter (fun line -> String.trim line <> "")
    |> List.length

let byte_length text = String.length text

let digest_json text =
  if text = "" then (`Null, `Null)
  else (`String (Digest.string text |> Digest.to_hex), `String "md5")

let wire_rows_by_ids wires ids =
  ids
  |> List.filter_map (fun id ->
         wires
         |> List.find_opt (fun wire ->
                match assoc_string "wireId" wire with
                | Some wire_id -> String.equal id wire_id
                | None -> false))

let ready_for_raw_encoder = function
  | `Assoc fields -> (
      let ready_for_encoder =
        match List.assoc_opt "readyForEncoder" fields with
        | Some (`Bool value) -> value
        | _ -> false
      in
      match List.assoc_opt "encoderInputValidation" fields with
      | Some (`Assoc validation_fields) -> (
          match List.assoc_opt "readyForRawEncoder" validation_fields with
          | Some (`Bool value) -> ready_for_encoder && value
          | _ -> false)
      | _ -> false)
  | _ -> false

let wire_line wire =
  let wire_id = Option.value (assoc_string "wireId" wire) ~default:"<missing>" in
  let source_kind =
    Option.value (assoc_string "sourceKind" wire) ~default:"unknown"
  in
  let role = Option.value (assoc_string "role" wire) ~default:"-" in
  let typ = Option.value (assoc_string "type" wire) ~default:"unknown" in
  let source_name =
    match assoc_string "valueName" wire with
    | Some value -> value
    | None -> Option.value (assoc_string "expressionId" wire) ~default:"-"
  in
  let constant =
    match assoc "constantValue" wire with
    | None -> ""
    | Some value ->
        Printf.sprintf " const=%s" (Yojson.Safe.to_string value)
  in
  Printf.sprintf "  wire %s kind=%s role=%s type=%s source=%s%s" wire_id
    source_kind role typ source_name constant

let bracketed values = "[" ^ join_csv values ^ "]"

let payload_json instr =
  match assoc "encoderPayload" instr with
  | Some (`Assoc _ as payload) -> Some payload
  | _ -> None

let payload_digest_json instr =
  match payload_json instr with
  | None -> (`Null, `Null)
  | Some payload ->
      ( `String (Digest.string (Yojson.Safe.to_string payload) |> Digest.to_hex),
        `String "md5" )

let payload_scalar payload name =
  match assoc name payload with
  | Some (`String value) -> value
  | Some (`Int value) -> string_of_int value
  | Some (`Bool value) -> string_of_bool value
  | Some value -> Yojson.Safe.to_string value
  | None -> "?"

let payload_wire_list payload name = bracketed (assoc_string_list name payload)

let payload_literal payload =
  match assoc "literalValue" payload with
  | Some value -> Yojson.Safe.to_string value
  | None -> "?"

let payload_source_value payload =
  match assoc "sourceValue" payload with
  | Some (`Assoc fields) -> (
      match List.assoc_opt "compactName" fields with
      | Some (`String value) -> value
      | _ -> (
          match List.assoc_opt "sourceName" fields with
          | Some (`String value) -> value
          | _ -> Yojson.Safe.to_string (`Assoc fields)))
  | Some value -> Yojson.Safe.to_string value
  | None -> "?"

let first_output_wire instr =
  match assoc_string_list "outputWireIds" instr with
  | wire_id :: _ -> wire_id
  | [] -> "?"

let expression_output_wire instr payload =
  Option.value (assoc_string "outputExpressionWireId" payload)
    ~default:(first_output_wire instr)

let type_args payload =
  match assoc_string_list "typeArguments" payload with
  | [] -> ""
  | args -> "<" ^ join_csv args ^ ">"

let instruction_payload_summary instr opcode =
  match payload_json instr with
  | None -> None
  | Some payload -> (
      let summary =
        match opcode with
        | "wire.expr.reference" ->
            Printf.sprintf "reference %s from %s"
              (payload_source_value payload)
              (payload_scalar payload "sourceValueWireId")
        | "wire.expr.persistent-hash" ->
            Printf.sprintf "persistent-hash%s(%s) -> %s"
              (type_args payload)
              (join_csv (assoc_string_list "argumentExpressionInputWireIds" payload))
              (expression_output_wire instr payload)
        | "wire.expr.map-lookup" ->
            Printf.sprintf "map-lookup map=%s key=%s"
              (payload_scalar payload "mapInputWireId")
              (payload_scalar payload "keyInputWireId")
        | "wire.expr.length-property" ->
            Printf.sprintf "%s.%s -> %s"
              (payload_scalar payload "receiverInputWireId")
              (payload_scalar payload "property")
              (expression_output_wire instr payload)
        | "wire.expr.includes-call" ->
            Printf.sprintf "%s.%s(%s) -> %s"
              (payload_scalar payload "receiverInputWireId")
              (payload_scalar payload "method")
              (payload_scalar payload "needleInputWireId")
              (expression_output_wire instr payload)
        | "wire.expr.index-access" ->
            Printf.sprintf "%s[%s] -> %s"
              (payload_scalar payload "receiverInputWireId")
              (payload_scalar payload "indexInputWireId")
              (expression_output_wire instr payload)
        | "wire.expr.data-constr-call" ->
            Printf.sprintf "%s(%s) -> %s"
              (payload_scalar payload "functionName")
              (join_csv (assoc_string_list "argumentExpressionInputWireIds" payload))
              (expression_output_wire instr payload)
        | "wire.expr.function-call" ->
            Printf.sprintf "%s(%s) -> %s"
              (payload_scalar payload "functionName")
              (join_csv (assoc_string_list "argumentExpressionInputWireIds" payload))
              (expression_output_wire instr payload)
        | "wire.expr.unary-op" ->
            Printf.sprintf "%s %s -> %s"
              (payload_scalar payload "operator")
              (payload_scalar payload "operandInputWireId")
              (expression_output_wire instr payload)
        | "wire.expr.conditional" ->
            Printf.sprintf "if %s then %s else %s -> %s"
              (payload_scalar payload "conditionInputWireId")
              (payload_scalar payload "thenInputWireId")
              (payload_scalar payload "elseInputWireId")
              (expression_output_wire instr payload)
        | "wire.expr.slice" ->
            Printf.sprintf "slice width=%s offset=%s source=%s -> %s"
              (payload_scalar payload "sliceWidth")
              (payload_scalar payload "sliceOffset")
              (payload_scalar payload "sourceExpressionInputWireId")
              (expression_output_wire instr payload)
        | "wire.expr.bytes-concat" ->
            Printf.sprintf "bytes-concat(%s) -> %s"
              (join_csv (assoc_string_list "componentExpressionInputWireIds" payload))
              (expression_output_wire instr payload)
        | "wire.expr.binary-op" ->
            Printf.sprintf "%s %s %s -> %s"
              (payload_scalar payload "leftInputWireId")
              (payload_scalar payload "operator")
              (payload_scalar payload "rightInputWireId")
              (expression_output_wire instr payload)
        | "wire.expr.boolean-literal"
        | "wire.expr.bytes-literal"
        | "wire.expr.uint-literal" ->
            Printf.sprintf "literal %s -> %s" (payload_literal payload)
              (expression_output_wire instr payload)
        | "wire.expr.pad-bytes-literal" ->
            Printf.sprintf "pad-bytes width=%s value=%s -> %s"
              (payload_scalar payload "literalWidth")
              (payload_literal payload)
              (expression_output_wire instr payload)
        | "wire.assign" ->
            Printf.sprintf
              "assign %s:%s = %s source-wire=%s target-wire=%s expr-inputs=%s"
              (payload_scalar payload "target")
              (payload_scalar payload "targetType")
              (payload_scalar payload "expressionId")
              (payload_scalar payload "sourceExpressionInputWireId")
              (payload_scalar payload "targetValueOutputWireId")
              (payload_wire_list payload "expressionInputWireIds")
        | "wire.branch" ->
            Printf.sprintf "branch %s wire=%s then=%s else=%s"
              (payload_scalar payload "conditionExpressionId")
              (payload_scalar payload "conditionExpressionInputWireId")
              (payload_wire_list payload "thenOperationIds")
              (payload_wire_list payload "elseOperationIds")
        | "wire.return" ->
            Printf.sprintf "return %s %s return-wire=%s expr-inputs=%s"
              (payload_scalar payload "returnType")
              (payload_scalar payload "expressionId")
              (payload_scalar payload "returnExpressionInputWireId")
              (payload_wire_list payload "expressionInputWireIds")
        | "wire.return-unit" ->
            Printf.sprintf "return-unit %s" (payload_scalar payload "returnType")
        | "wire.map-insert" ->
            Printf.sprintf
              "map-insert map=%s key=%s key-wire=%s value=%s value-wire=%s disclosure=%s"
              (payload_scalar payload "mapName")
              (payload_scalar payload "keyExpressionId")
              (payload_scalar payload "keyExpressionInputWireId")
              (payload_scalar payload "valueExpressionId")
              (payload_scalar payload "valueExpressionInputWireId")
              (payload_scalar payload "disclosure")
        | "wire.host-call" ->
            Printf.sprintf
              "host-call %s(%s) arg-wires=%s returning=%s returning-wire=%s"
              (payload_scalar payload "target")
              (join_csv (assoc_string_list "argumentExpressionIds" payload))
              (payload_wire_list payload "argumentExpressionInputWireIds")
              (payload_scalar payload "returning")
              (payload_scalar payload "returningValueOutputWireId")
        | "wire.reject" ->
            Printf.sprintf "reject code=%s reason=%s"
              (payload_scalar payload "code")
              (payload_scalar payload "reason")
        | "wire.display" ->
            Printf.sprintf "display %s wire=%s expr-inputs=%s"
              (payload_scalar payload "messageExpressionId")
              (payload_scalar payload "messageExpressionInputWireId")
              (payload_wire_list payload "expressionInputWireIds")
        | _ -> ""
      in
      if summary = "" then None else Some summary)

let instruction_payload_detail instr opcode =
  match instruction_payload_summary instr opcode with
  | Some summary -> " :: " ^ summary
  | None -> ""

let preview_opcode = function
  | "wire.expr.reference" -> "expr.reference"
  | "wire.expr.persistent-hash" -> "expr.persistent-hash"
  | "wire.expr.map-lookup" -> "expr.map-lookup"
  | "wire.expr.length-property" -> "expr.length-property"
  | "wire.expr.includes-call" -> "expr.includes-call"
  | "wire.expr.index-access" -> "expr.index-access"
  | "wire.expr.function-call" -> "expr.function-call"
  | "wire.expr.data-constr-call" -> "expr.data-constr-call"
  | "wire.expr.unary-op" -> "expr.unary-op"
  | "wire.expr.conditional" -> "expr.conditional"
  | "wire.expr.slice" -> "expr.slice"
  | "wire.expr.bytes-concat" -> "expr.bytes-concat"
  | "wire.expr.binary-op" -> "expr.binary-op"
  | "wire.expr.boolean-literal" -> "expr.boolean-literal"
  | "wire.expr.bytes-literal" -> "expr.bytes-literal"
  | "wire.expr.uint-literal" -> "expr.uint-literal"
  | "wire.expr.pad-bytes-literal" -> "expr.pad-bytes-literal"
  | "wire.assign" -> "assign"
  | "wire.branch" -> "branch"
  | "wire.return" -> "return"
  | "wire.return-unit" -> "return-unit"
  | "wire.map-insert" -> "map-insert"
  | "wire.host-call" -> "host-call"
  | "wire.reject" -> "reject"
  | "wire.display" -> "display"
  | opcode -> opcode

let instruction_line instr =
  let instruction_id =
    Option.value (assoc_string "instructionId" instr) ~default:"<missing>"
  in
  let opcode =
    Option.value (assoc_string "wireOpcode" instr) ~default:"wire.<missing>"
  in
  let inputs = assoc_string_list "inputWireIds" instr in
  let outputs = assoc_string_list "outputWireIds" instr in
  let source =
    match assoc_string "expressionId" instr with
    | Some expression_id -> " expr=" ^ expression_id
    | None -> (
        match assoc_string "operationId" instr with
        | Some operation_id -> " op=" ^ operation_id
        | None -> "")
  in
  let payload_detail = instruction_payload_detail instr opcode in
  Printf.sprintf "  instr %s %s inputs=[%s] outputs=[%s]%s%s"
    instruction_id opcode (join_csv inputs) (join_csv outputs) source
    payload_detail

let circuit_preview_lines contract circuit =
  let compact_name =
    Option.value (assoc_string "compactName" circuit) ~default:"<anonymous>"
  in
  let return_type =
    Option.value (assoc_string "returnType" circuit) ~default:"[]"
  in
  let public_input_wire_ids = assoc_string_list "publicInputWireIds" circuit in
  let ledger_read_wire_ids = assoc_string_list "ledgerReadWireIds" circuit in
  let ledger_write_wire_ids = assoc_string_list "ledgerWriteWireIds" circuit in
  let return_wire_ids = assoc_string_list "returnWireIds" circuit in
  let wires = assoc_list "wires" circuit in
  let instructions = assoc_list "instructions" circuit in
  [
    "; cabol-direct-zkir-raw-preview v1";
    "; official-zkir=false";
    "; raw-zkir-emitted=false";
    Printf.sprintf "; contract=%s" contract;
    Printf.sprintf "circuit %s returns %s {" compact_name return_type;
    Printf.sprintf "  public-inputs [%s]" (join_csv public_input_wire_ids);
    Printf.sprintf "  ledger-reads [%s]" (join_csv ledger_read_wire_ids);
    Printf.sprintf "  ledger-writes [%s]" (join_csv ledger_write_wire_ids);
    Printf.sprintf "  returns [%s]" (join_csv return_wire_ids);
    "  wires {";
  ]
  @ List.map wire_line wires
  @ [ "  }"; "  instructions {" ]
  @ List.map instruction_line instructions
  @ [ "  }"; "}" ]

let circuit_preview_text contract circuit =
  String.concat "\n" (circuit_preview_lines contract circuit) ^ "\n"

let map_row line kind fields = `Assoc (("line", `Int line) :: ("kind", `String kind) :: fields)

let opt_string_map_field name = function
  | None -> []
  | Some value -> [ (name, `String value) ]

let instruction_start_line wire_count = 13 + wire_count

let raw_preview_program_row line instr =
  let opcode =
    Option.value (assoc_string "wireOpcode" instr) ~default:"wire.<missing>"
  in
  let payload_digest, payload_digest_algorithm = payload_digest_json instr in
  `Assoc
    ([
       ("line", `Int line);
       ( "instructionId",
         Option.value (assoc "instructionId" instr) ~default:`Null );
       ("wireOpcode", `String opcode);
       ("previewOpcode", `String (preview_opcode opcode));
       ( "inputWireIds",
         Option.value (assoc "inputWireIds" instr) ~default:(`List []) );
       ( "outputWireIds",
         Option.value (assoc "outputWireIds" instr) ~default:(`List []) );
     ]
    @ opt_string_map_field "draftOpcode" (assoc_string "draftOpcode" instr)
    @ opt_string_map_field "expressionId" (assoc_string "expressionId" instr)
    @ opt_string_map_field "operationId" (assoc_string "operationId" instr)
    @ opt_string_map_field "mapWriteOperation"
        (assoc_string "mapWriteOperation" instr)
    @ opt_string_map_field "mapWriteSourceOperation"
        (assoc_string "mapWriteSourceOperation" instr)
    @ opt_string_map_field "mapWriteSemantics"
        (assoc_string "mapWriteSemantics" instr)
    @ opt_json_field "mapReadModifyWrite" (assoc "mapReadModifyWrite" instr)
    @ opt_string_map_field "mapReadModifyOperator"
        (assoc_string "mapReadModifyOperator" instr)
    @ opt_json_field "sourceInstructionRef" (assoc "sourceInstructionRef" instr)
    @ opt_string_map_field "payloadSummary"
        (instruction_payload_summary instr opcode)
    @ [
        ("encoderPayloadDigest", payload_digest);
        ("encoderPayloadDigestAlgorithm", payload_digest_algorithm);
      ]
    @ opt_json_field "encoderPayload" (payload_json instr))

let raw_preview_program_rows wires instructions =
  let first_line = instruction_start_line (List.length wires) in
  instructions
  |> List.mapi (fun index instr ->
         raw_preview_program_row (first_line + index) instr)

let has_field name = function
  | `Assoc fields -> List.mem_assoc name fields
  | _ -> false

let missing_program_fields row =
  [
    "line";
    "instructionId";
    "wireOpcode";
    "previewOpcode";
    "inputWireIds";
    "outputWireIds";
    "sourceInstructionRef";
    "payloadSummary";
    "encoderPayloadDigest";
    "encoderPayloadDigestAlgorithm";
    "encoderPayload";
  ]
  |> List.filter (fun field -> not (has_field field row))

let program_row_instruction_id = function
  | `Assoc fields -> (
      match List.assoc_opt "instructionId" fields with
      | Some (`String value) -> value
      | _ -> "<unknown>")
  | _ -> "<unknown>"

let missing_program_field_rows program_rows =
  program_rows
  |> List.mapi (fun index row ->
         missing_program_fields row
         |> List.map (fun field ->
                `Assoc
                  [
                    ("rowIndex", `Int index);
                    ("instructionId", `String (program_row_instruction_id row));
                    ("field", `String field);
                  ]))
  |> List.concat

let program_line_numbers_aligned wires program_rows =
  let first_line = instruction_start_line (List.length wires) in
  program_rows
  |> List.mapi (fun index row ->
         match assoc_int "line" row with
         | Some line -> line = first_line + index
         | None -> false)
  |> List.for_all (fun value -> value)

let raw_preview_program_validation_json ~ready wires instructions program_rows =
  let missing_fields = missing_program_field_rows program_rows in
  let program_count = List.length program_rows in
  let expected_count = if ready then List.length instructions else 0 in
  let program_expected = ready in
  let rows_complete =
    (not program_expected && program_count = 0)
    || (program_count = expected_count && missing_fields = [])
  in
  let line_numbers_aligned =
    (not program_expected && program_count = 0)
    || program_line_numbers_aligned wires program_rows
  in
  `Assoc
    [
      ("programExpected", `Bool program_expected);
      ("expectedInstructionCount", `Int expected_count);
      ("programInstructionCount", `Int program_count);
      ("programRowsComplete", `Bool rows_complete);
      ("programLineNumbersAligned", `Bool line_numbers_aligned);
      ( "programRowsHaveEncoderPayloads",
        `Bool (List.for_all (has_field "encoderPayload") program_rows) );
      ( "programRowsHavePayloadSummaries",
        `Bool (List.for_all (has_field "payloadSummary") program_rows) );
      ("missingProgramFields", `List missing_fields);
    ]

let wire_map_row line wire =
  map_row line "wire"
    ([
       ("wireId", Option.value (assoc "wireId" wire) ~default:`Null);
       ("sourceKind", Option.value (assoc "sourceKind" wire) ~default:`Null);
     ]
    @ opt_string_map_field "role" (assoc_string "role" wire)
    @ opt_string_map_field "type" (assoc_string "type" wire)
    @ opt_string_map_field "valueName" (assoc_string "valueName" wire)
    @ opt_string_map_field "sourceName" (assoc_string "sourceName" wire)
    @ opt_string_map_field "expressionId" (assoc_string "expressionId" wire))

let instruction_map_row line instr =
  let opcode = assoc_string "wireOpcode" instr in
  let payload_digest, payload_digest_algorithm = payload_digest_json instr in
  map_row line "instruction"
    ([
       ("instructionId", Option.value (assoc "instructionId" instr) ~default:`Null);
       ("wireOpcode", Option.value (assoc "wireOpcode" instr) ~default:`Null);
     ]
    @ opt_string_map_field "draftOpcode" (assoc_string "draftOpcode" instr)
    @ opt_string_map_field "expressionId" (assoc_string "expressionId" instr)
    @ opt_string_map_field "operationId" (assoc_string "operationId" instr)
    @ opt_json_field "sourceInstructionRef" (assoc "sourceInstructionRef" instr)
    @ opt_string_map_field "payloadSummary"
        (Option.bind opcode (instruction_payload_summary instr))
    @ [
        ("encoderPayloadDigest", payload_digest);
        ("encoderPayloadDigestAlgorithm", payload_digest_algorithm);
      ])

let circuit_preview_map_json ~source_plan ~source_draft ~source_wire_program
    ~source_encoder_input contract circuit =
  let compact_name =
    Option.value (assoc_string "compactName" circuit) ~default:"<anonymous>"
  in
  let preview_path = raw_preview_path compact_name in
  let map_path = raw_preview_map_path compact_name in
  let wires = assoc_list "wires" circuit in
  let instructions = assoc_list "instructions" circuit in
  let header_rows =
    [
      map_row 1 "header" [];
      map_row 2 "header" [];
      map_row 3 "header" [];
      map_row 4 "contract" [ ("contract", `String contract) ];
      map_row 5 "circuit"
        [
          ("compactName", `String compact_name);
          ("returnType", Option.value (assoc "returnType" circuit) ~default:`Null);
        ];
      map_row 6 "public-inputs"
        [
          ( "wireIds",
            Option.value (assoc "publicInputWireIds" circuit) ~default:(`List []) );
        ];
      map_row 7 "ledger-reads"
        [
          ( "wireIds",
            Option.value (assoc "ledgerReadWireIds" circuit) ~default:(`List []) );
        ];
      map_row 8 "ledger-writes"
        [
          ( "wireIds",
            Option.value (assoc "ledgerWriteWireIds" circuit) ~default:(`List []) );
        ];
      map_row 9 "returns"
        [
          ("wireIds", Option.value (assoc "returnWireIds" circuit) ~default:(`List []));
        ];
      map_row 10 "wires-open" [];
    ]
  in
  let wire_rows =
    wires |> List.mapi (fun index wire -> wire_map_row (11 + index) wire)
  in
  let after_wires_line = 11 + List.length wires in
  let instruction_start_line = instruction_start_line (List.length wires) in
  let instruction_rows =
    instructions
    |> List.mapi (fun index instr ->
           instruction_map_row (instruction_start_line + index) instr)
  in
  let closing_line = instruction_start_line + List.length instructions in
  let line_mappings =
    header_rows @ wire_rows
    @ [
        map_row after_wires_line "wires-close" [];
        map_row (after_wires_line + 1) "instructions-open" [];
      ]
    @ instruction_rows
    @ [
        map_row closing_line "instructions-close" [];
        map_row (closing_line + 1) "circuit-close" [];
      ]
  in
  `Assoc
    [
      ("format", `String "cabol-direct-zkir-raw-preview-map");
      ("version", `Int 1);
      ("target", `String "MIDNIGHT-ZKIR-V1");
      ("artifactKind", `String "cabol-experimental-raw-zkir-preview-map");
      ("officialZkir", `Bool false);
      ("rawZkirEmitted", `Bool false);
      ("contract", `String contract);
      ("circuit", `String compact_name);
      ("rawPreviewPath", `String preview_path);
      ("rawPreviewMapPath", `String map_path);
      ("sourcePlan", `String source_plan);
      ("sourceDraft", `String source_draft);
      ("sourceWireProgram", `String source_wire_program);
      ("sourceEncoderInput", `String source_encoder_input);
      ("lineCount", `Int (List.length (circuit_preview_lines contract circuit)));
      ("lineMappings", `List line_mappings);
    ]

let circuit_preview_program_json ~source_plan ~source_draft ~source_wire_program
    ~source_encoder_input contract circuit =
  let compact_name =
    Option.value (assoc_string "compactName" circuit) ~default:"<anonymous>"
  in
  let wires = assoc_list "wires" circuit in
  let instructions = assoc_list "instructions" circuit in
  let program_rows = raw_preview_program_rows wires instructions in
  let program_validation =
    raw_preview_program_validation_json ~ready:true wires instructions program_rows
  in
  `Assoc
    [
      ("format", `String "cabol-direct-zkir-raw-preview-program");
      ("version", `Int 1);
      ("target", `String "MIDNIGHT-ZKIR-V1");
      ("artifactKind", `String "cabol-experimental-raw-zkir-preview-program");
      ("officialZkir", `Bool false);
      ("rawZkirEmitted", `Bool false);
      ("contract", `String contract);
      ("circuit", `String compact_name);
      ("rawPreviewPath", `String (raw_preview_path compact_name));
      ("rawPreviewMapPath", `String (raw_preview_map_path compact_name));
      ("rawPreviewProgramPath", `String (raw_preview_program_path compact_name));
      ("sourcePlan", `String source_plan);
      ("sourceDraft", `String source_draft);
      ("sourceWireProgram", `String source_wire_program);
      ("sourceEncoderInput", `String source_encoder_input);
      ("instructionCount", `Int (List.length program_rows));
      ("rawPreviewProgramValidation", program_validation);
      ("rawPreviewProgram", `List program_rows);
    ]

let circuit_preview_json ?(blocked_for_raw_preview = false) contract circuit =
  let ready = ready_for_raw_encoder circuit in
  let compact_name = assoc_string "compactName" circuit in
  let wires = assoc_list "wires" circuit in
  let instructions = assoc_list "instructions" circuit in
  let public_input_wire_ids = assoc_string_list "publicInputWireIds" circuit in
  let ledger_read_wire_ids = assoc_string_list "ledgerReadWireIds" circuit in
  let ledger_write_wire_ids = assoc_string_list "ledgerWriteWireIds" circuit in
  let witness_callback_argument_wire_ids =
    assoc_string_list "witnessCallbackArgumentWireIds" circuit
  in
  let witness_callback_return_wire_ids =
    assoc_string_list "witnessCallbackReturnWireIds" circuit
  in
  let return_wire_ids = assoc_string_list "returnWireIds" circuit in
  let preview_text = if ready then circuit_preview_text contract circuit else "" in
  let raw_preview_program =
    if ready then raw_preview_program_rows wires instructions else []
  in
  let raw_preview_program_validation =
    raw_preview_program_validation_json ~ready wires instructions raw_preview_program
  in
  let raw_preview_digest, digest_algorithm = digest_json preview_text in
  `Assoc
    ([
       ("sourceName", Option.value (assoc "sourceName" circuit) ~default:`Null);
       ("compactName", Option.value (assoc "compactName" circuit) ~default:`Null);
       ("returnType", Option.value (assoc "returnType" circuit) ~default:`Null);
       ("readyForRawPreview", `Bool ready);
       ( "rawPreviewPath",
         match (ready && not blocked_for_raw_preview, compact_name) with
         | true, Some name -> `String (raw_preview_path name)
         | _ -> `Null );
       ( "rawPreviewMapPath",
         match (ready && not blocked_for_raw_preview, compact_name) with
         | true, Some name -> `String (raw_preview_map_path name)
         | _ -> `Null );
       ( "rawPreviewProgramPath",
         match (ready && not blocked_for_raw_preview, compact_name) with
         | true, Some name -> `String (raw_preview_program_path name)
         | _ -> `Null );
       ("rawPreviewNonEmpty", `Bool (preview_text <> ""));
       ("rawPreviewByteLength", `Int (byte_length preview_text));
       ( "encoderInputValidation",
         Option.value (assoc "encoderInputValidation" circuit) ~default:`Null );
       ("wireCount", `Int (List.length wires));
       ("instructionCount", `Int (List.length instructions));
       ( "instructionOrder",
         Option.value (assoc "instructionOrder" circuit) ~default:(`List []) );
       ( "publicInputWireIds",
         string_list_json public_input_wire_ids );
       ( "publicInputWires",
         `List (wire_rows_by_ids wires public_input_wire_ids) );
       ( "ledgerReadWireIds",
         string_list_json ledger_read_wire_ids );
       ( "ledgerReadWires",
         `List (wire_rows_by_ids wires ledger_read_wire_ids) );
       ( "ledgerWriteWireIds",
         string_list_json ledger_write_wire_ids );
       ( "ledgerWriteWires",
         `List (wire_rows_by_ids wires ledger_write_wire_ids) );
       ( "witnessCallbackArgumentWireIds",
         string_list_json witness_callback_argument_wire_ids );
       ( "witnessCallbackArgumentWires",
         `List (wire_rows_by_ids wires witness_callback_argument_wire_ids) );
       ( "witnessCallbackReturnWireIds",
         string_list_json witness_callback_return_wire_ids );
       ( "witnessCallbackReturnWires",
         `List (wire_rows_by_ids wires witness_callback_return_wire_ids) );
       ( "witnessStorageWires",
         Option.value (assoc "witnessStorageWires" circuit) ~default:(`List [])
       );
       ("returnWireIds", string_list_json return_wire_ids);
       ("returnWires", `List (wire_rows_by_ids wires return_wire_ids));
       ("rawPreviewLineCount", `Int (line_count preview_text));
       ("rawPreviewProgramInstructionCount", `Int (List.length raw_preview_program));
       ("rawPreviewProgramValidation", raw_preview_program_validation);
       ("rawPreviewProgram", `List raw_preview_program);
       ("rawPreviewDigest", raw_preview_digest);
       ("digestAlgorithm", digest_algorithm);
     ]
    @
    (if blocked_for_raw_preview then [ ("blockedForRawPreview", `Bool true) ]
     else [])
    @
    if ready then
      [
        ("rawPreviewText", `String preview_text);
        ( "message",
          `String
            "Experimental CABOL raw-preview text generated from validated encoder input. This is not official Midnight ZKIR." );
      ]
    else [ ("rawPreviewText", `Null) ])

let skipped_circuit_summary contract skipped =
  let blocked_encoder_input =
    match assoc "blockedEncoderInput" skipped with
    | Some (`Assoc _ as encoder_input) -> Some encoder_input
    | _ -> None
  in
  `Assoc
    ([
       ("sourceName", Option.value (assoc "sourceName" skipped) ~default:`Null);
       ("compactName", Option.value (assoc "compactName" skipped) ~default:`Null);
       ("draftReady", Option.value (assoc "draftReady" skipped) ~default:`Null);
       ("reasons", `List (assoc_list "reasons" skipped));
       ( "blockedWireProgramAvailable",
         Option.value (assoc "blockedWireProgramAvailable" skipped)
           ~default:(`Bool false) );
       ( "blockedEncoderInputAvailable",
         Option.value (assoc "blockedEncoderInputAvailable" skipped)
           ~default:(`Bool false) );
       ( "blockedRawPreviewAvailable",
         `Bool (blocked_encoder_input <> None) );
     ]
    @ opt_json_field "blockedWireProgram" (assoc "blockedWireProgram" skipped)
    @ opt_json_field "blockedEncoderInput" blocked_encoder_input
    @ opt_json_field "blockedRawPreview"
        (Option.map
           (fun encoder_input ->
             circuit_preview_json ~blocked_for_raw_preview:true contract
               encoder_input)
           blocked_encoder_input))

let preview_row_ready = function
  | `Assoc fields -> (
      match List.assoc_opt "readyForRawPreview" fields with
      | Some (`Bool value) -> value
      | _ -> false)
  | _ -> false

let preview_row_nonempty = function
  | `Assoc fields -> (
      match List.assoc_opt "rawPreviewNonEmpty" fields with
      | Some (`Bool value) -> value
      | _ -> false)
  | _ -> false

let preview_row_program_complete = function
  | `Assoc fields -> (
      match List.assoc_opt "rawPreviewProgramValidation" fields with
      | Some (`Assoc validation_fields) -> (
          match
            ( List.assoc_opt "programRowsComplete" validation_fields,
              List.assoc_opt "programLineNumbersAligned" validation_fields,
              List.assoc_opt "programRowsHaveEncoderPayloads" validation_fields,
              List.assoc_opt "programRowsHavePayloadSummaries" validation_fields )
          with
          | ( Some (`Bool true),
              Some (`Bool true),
              Some (`Bool true),
              Some (`Bool true) ) ->
              true
          | _ -> false)
      | _ -> false)
  | _ -> false

let ready_circuit_names preview_rows =
  preview_rows
  |> List.filter preview_row_ready
  |> List.filter_map (assoc_string "compactName")

let status_of preview_rows =
  let ready_count = preview_rows |> List.filter preview_row_ready |> List.length in
  if preview_rows = [] then "no-raw-preview-circuits"
  else if ready_count = List.length preview_rows then "raw-preview-ready"
  else if ready_count = 0 then "blocked-by-encoder-input-validation"
  else "partial-raw-preview-ready"

let validation_json preview_rows =
  let ready_rows = List.filter preview_row_ready preview_rows in
  let ready_and_nonempty =
    preview_rows <> []
    && List.length ready_rows = List.length preview_rows
    && List.for_all preview_row_nonempty ready_rows
  in
  `Assoc
    [
      ("readyForComparison", `Bool ready_and_nonempty);
      ("validatedCircuitCount", `Int (List.length preview_rows));
      ("rawPreviewCircuitCount", `Int (List.length ready_rows));
      ( "blockedCircuitCount",
        `Int (List.length preview_rows - List.length ready_rows) );
      ( "rawPreviewTextNonEmpty",
        `Bool (ready_rows <> [] && List.for_all preview_row_nonempty ready_rows)
      );
      ( "rawPreviewProgramComplete",
        `Bool
          (ready_rows <> []
          && List.for_all preview_row_program_complete ready_rows) );
      ( "digestAlgorithm",
        if ready_rows = [] then `Null else `String "md5" );
    ]

let preview_file_rows preview_rows =
  preview_rows
  |> List.filter_map (fun row ->
         match
           ( preview_row_ready row,
             assoc_string "compactName" row,
             assoc_string "rawPreviewPath" row,
             assoc_string "rawPreviewText" row )
         with
         | true, Some circuit, Some path, Some content ->
             Some (circuit, path, content)
         | _ -> None)

let preview_file_json (_circuit, path, _content) = `String path

let preview_map_file_rows ~source_plan ~source_draft ~source_wire_program
    ~source_encoder_input contract circuit_rows preview_rows =
  let ready_by_name = Hashtbl.create 16 in
  preview_rows
  |> List.iter (fun row ->
         match
           ( preview_row_ready row,
             assoc_string "compactName" row,
             assoc_string "rawPreviewMapPath" row )
         with
         | true, Some compact_name, Some map_path ->
             Hashtbl.replace ready_by_name compact_name map_path
         | _ -> ());
  circuit_rows
  |> List.filter_map (fun circuit ->
         match assoc_string "compactName" circuit with
         | Some compact_name -> (
             match Hashtbl.find_opt ready_by_name compact_name with
             | Some map_path ->
                 let content =
                   circuit_preview_map_json ~source_plan ~source_draft
                     ~source_wire_program ~source_encoder_input contract circuit
                   |> Midnight_ir.pp_json
                 in
                 Some (compact_name, map_path, content)
         | None -> None)
         | None -> None)

let preview_program_file_rows ~source_plan ~source_draft ~source_wire_program
    ~source_encoder_input contract circuit_rows preview_rows =
  let ready_by_name = Hashtbl.create 16 in
  preview_rows
  |> List.iter (fun row ->
         match
           ( preview_row_ready row,
             assoc_string "compactName" row,
             assoc_string "rawPreviewProgramPath" row )
         with
         | true, Some compact_name, Some program_path ->
             Hashtbl.replace ready_by_name compact_name program_path
         | _ -> ());
  circuit_rows
  |> List.filter_map (fun circuit ->
         match assoc_string "compactName" circuit with
         | Some compact_name -> (
             match Hashtbl.find_opt ready_by_name compact_name with
             | Some program_path ->
                 let content =
                   circuit_preview_program_json ~source_plan ~source_draft
                     ~source_wire_program ~source_encoder_input contract circuit
                   |> Midnight_ir.pp_json
                 in
                 Some (compact_name, program_path, content)
             | None -> None)
         | None -> None)

let to_yojson ?(source_plan = "contract.direct-zkir-plan.json")
    ?(source_draft = "contract.direct-zkir-draft.json")
    ?(source_wire_program = "contract.direct-zkir-wire-program.json")
    ?(source_encoder_input = "contract.direct-zkir-encoder-input.json") ir =
  let encoder_input =
    Direct_zkir_encoder_input.to_yojson ~source_plan ~source_draft
      ~source_wire_program ir
  in
  let circuit_rows = assoc_list "circuits" encoder_input in
  let contract =
    Option.value (assoc_string "contract" encoder_input) ~default:"<unknown>"
  in
  let preview_rows = List.map (circuit_preview_json contract) circuit_rows in
  let ready_names = ready_circuit_names preview_rows in
  let preview_files = preview_file_rows preview_rows in
  let preview_map_files =
    preview_map_file_rows ~source_plan ~source_draft ~source_wire_program
      ~source_encoder_input contract circuit_rows preview_rows
  in
  let preview_program_files =
    preview_program_file_rows ~source_plan ~source_draft ~source_wire_program
      ~source_encoder_input contract circuit_rows preview_rows
  in
  `Assoc
    [
      ("format", `String "cabol-direct-zkir-raw-preview");
      ("version", `Int 1);
      ("target", `String "MIDNIGHT-ZKIR-V1");
      ("status", `String (status_of preview_rows));
      ("artifactKind", `String "cabol-experimental-raw-zkir-preview");
      ("emitterScope", `String "deterministic-boundary-circuit");
      ("officialZkir", `Bool false);
      ("rawZkirEmitted", `Bool false);
      ("rawPreviewEmitted", `Bool (ready_names <> []));
      ("rawPreviewValidation", validation_json preview_rows);
      ("rawPreviewFiles", `List (List.map preview_file_json preview_files));
      ( "rawPreviewMapFiles",
        `List (List.map preview_file_json preview_map_files) );
      ( "rawPreviewProgramFiles",
        `List (List.map preview_file_json preview_program_files) );
      ("sourcePlan", `String source_plan);
      ("sourceDraft", `String source_draft);
      ("sourceWireProgram", `String source_wire_program);
      ("sourceEncoderInput", `String source_encoder_input);
      ("contract", Option.value (assoc "contract" encoder_input) ~default:`Null);
      ( "eligibleCircuits",
        Option.value (assoc "eligibleCircuits" encoder_input) ~default:(`List [])
      );
      ("rawPreviewCircuits", string_list_json ready_names);
      ( "skippedCircuits",
        `List
          (List.map (skipped_circuit_summary contract)
             (assoc_list "skippedCircuits" encoder_input))
      );
      ("circuits", `List preview_rows);
      ( "message",
        `String
          "CABOL emitted experimental direct-ZKIR preview text for encoder-ready direct circuits. This is not official Midnight ZKIR and cannot replace Compact-generated .zkir/.bzkir artifacts." );
    ]

let preview_files ?source_plan ?source_draft ?source_wire_program
    ?source_encoder_input ir =
  to_yojson ?source_plan ?source_draft ?source_wire_program
    ?source_encoder_input ir
  |> fun json -> preview_file_rows (assoc_list "circuits" json)

let preview_map_files ?(source_plan = "contract.direct-zkir-plan.json")
    ?(source_draft = "contract.direct-zkir-draft.json")
    ?(source_wire_program = "contract.direct-zkir-wire-program.json")
    ?(source_encoder_input = "contract.direct-zkir-encoder-input.json") ir =
  let encoder_input =
    Direct_zkir_encoder_input.to_yojson ~source_plan ~source_draft
      ~source_wire_program ir
  in
  let circuit_rows = assoc_list "circuits" encoder_input in
  let contract =
    Option.value (assoc_string "contract" encoder_input) ~default:"<unknown>"
  in
  let preview_rows = List.map (circuit_preview_json contract) circuit_rows in
  preview_map_file_rows ~source_plan ~source_draft ~source_wire_program
    ~source_encoder_input contract circuit_rows preview_rows

let preview_program_files ?(source_plan = "contract.direct-zkir-plan.json")
    ?(source_draft = "contract.direct-zkir-draft.json")
    ?(source_wire_program = "contract.direct-zkir-wire-program.json")
    ?(source_encoder_input = "contract.direct-zkir-encoder-input.json") ir =
  let encoder_input =
    Direct_zkir_encoder_input.to_yojson ~source_plan ~source_draft
      ~source_wire_program ir
  in
  let circuit_rows = assoc_list "circuits" encoder_input in
  let contract =
    Option.value (assoc_string "contract" encoder_input) ~default:"<unknown>"
  in
  let preview_rows = List.map (circuit_preview_json contract) circuit_rows in
  preview_program_file_rows ~source_plan ~source_draft ~source_wire_program
    ~source_encoder_input contract circuit_rows preview_rows

let render ?source_plan ?source_draft ?source_wire_program
    ?source_encoder_input ir =
  to_yojson ?source_plan ?source_draft ?source_wire_program
    ?source_encoder_input ir
  |> Midnight_ir.pp_json
