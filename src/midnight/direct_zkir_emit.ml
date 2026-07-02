type source_kind =
  | Value
  | Expression
  | Unknown_source_kind of string

type wire_role =
  | Public_input
  | Constant
  | Working
  | Ledger
  | Witness
  | Unknown_role of string

type opcode =
  | Wire_assign
  | Wire_branch
  | Wire_return
  | Wire_return_unit
  | Wire_map_insert
  | Wire_host_call
  | Wire_reject
  | Wire_display
  | Expr_reference
  | Expr_persistent_hash
  | Expr_map_lookup
  | Expr_length_property
  | Expr_includes_call
  | Expr_index_access
  | Expr_function_call
  | Expr_data_constr_call
  | Expr_unary_op
  | Expr_conditional
  | Expr_slice
  | Expr_bytes_concat
  | Expr_binary_op
  | Expr_boolean_literal
  | Expr_bytes_literal
  | Expr_pad_bytes_literal
  | Expr_uint_literal
  | Unsupported_opcode of string

type wire = {
  wire_id : string;
  source_kind : source_kind;
  role : wire_role option;
  typ : string option;
  value_name : string option;
  source_name : string option;
  expression_id : string option;
  constant_value : Yojson.Safe.t option;
}

type instruction = {
  instruction_id : string;
  phase : string option;
  opcode : opcode;
  raw_opcode : string;
  input_wire_ids : string list;
  output_wire_ids : string list;
  expression_id : string option;
  expression_kind : string option;
  payload_present : bool;
  source_instruction_ref : Yojson.Safe.t option;
}

type circuit = {
  source_name : string option;
  compact_name : string option;
  return_type : string option;
  ready_for_raw_encoder : bool;
  public_input_wire_ids : string list;
  ledger_read_wire_ids : string list;
  ledger_write_wire_ids : string list;
  witness_callback_argument_wire_ids : string list;
  witness_callback_return_wire_ids : string list;
  witness_storage_wire_ids : string list;
  return_wire_ids : string list;
  wires : wire list;
  instructions : instruction list;
  structural_blockers : string list;
}

type model = {
  contract : string option;
  source_encoder_input : string;
  circuits : circuit list;
}

let official_format_unimplemented = "official-zkir-format-unimplemented"

let string_list_json values =
  `List (List.map (fun value -> `String value) values)

let assoc name = function
  | `Assoc fields -> List.assoc_opt name fields
  | _ -> None

let assoc_string name json =
  match assoc name json with Some (`String value) -> Some value | _ -> None

let assoc_bool name json =
  match assoc name json with Some (`Bool value) -> Some value | _ -> None

let assoc_list name json =
  match assoc name json with Some (`List values) -> values | _ -> []

let assoc_string_list name json =
  assoc_list name json
  |> List.filter_map (function `String value -> Some value | _ -> None)

let bool_field_or_false name json =
  Option.value (assoc_bool name json) ~default:false

let field_or_null name json = Option.value (assoc name json) ~default:`Null

let opt_string_json = function
  | None -> `Null
  | Some value -> `String value

let opt_json = function
  | None -> `Null
  | Some value -> value

let unique_strings values =
  let seen = Hashtbl.create 16 in
  values
  |> List.filter (fun value ->
         if Hashtbl.mem seen value then false
         else (
           Hashtbl.add seen value ();
           true))

let source_kind_of_string = function
  | "value" -> Value
  | "expression" -> Expression
  | other -> Unknown_source_kind other

let source_kind_to_string = function
  | Value -> "value"
  | Expression -> "expression"
  | Unknown_source_kind value -> value

let role_of_string = function
  | "public-input" -> Public_input
  | "constant" -> Constant
  | "working" -> Working
  | "ledger" -> Ledger
  | "witness" -> Witness
  | other -> Unknown_role other

let role_to_string = function
  | Public_input -> "public-input"
  | Constant -> "constant"
  | Working -> "working"
  | Ledger -> "ledger"
  | Witness -> "witness"
  | Unknown_role value -> value

let opcode_of_string = function
  | "wire.assign" -> Wire_assign
  | "wire.branch" -> Wire_branch
  | "wire.return" -> Wire_return
  | "wire.return-unit" -> Wire_return_unit
  | "wire.map-insert" -> Wire_map_insert
  | "wire.host-call" -> Wire_host_call
  | "wire.reject" -> Wire_reject
  | "wire.display" -> Wire_display
  | "wire.expr.reference" -> Expr_reference
  | "wire.expr.persistent-hash" -> Expr_persistent_hash
  | "wire.expr.map-lookup" -> Expr_map_lookup
  | "wire.expr.length-property" -> Expr_length_property
  | "wire.expr.includes-call" -> Expr_includes_call
  | "wire.expr.index-access" -> Expr_index_access
  | "wire.expr.function-call" -> Expr_function_call
  | "wire.expr.data-constr-call" -> Expr_data_constr_call
  | "wire.expr.unary-op" -> Expr_unary_op
  | "wire.expr.conditional" -> Expr_conditional
  | "wire.expr.slice" -> Expr_slice
  | "wire.expr.bytes-concat" -> Expr_bytes_concat
  | "wire.expr.binary-op" -> Expr_binary_op
  | "wire.expr.boolean-literal" -> Expr_boolean_literal
  | "wire.expr.bytes-literal" -> Expr_bytes_literal
  | "wire.expr.pad-bytes-literal" -> Expr_pad_bytes_literal
  | "wire.expr.uint-literal" -> Expr_uint_literal
  | other -> Unsupported_opcode other

let opcode_to_string = function
  | Wire_assign -> "wire.assign"
  | Wire_branch -> "wire.branch"
  | Wire_return -> "wire.return"
  | Wire_return_unit -> "wire.return-unit"
  | Wire_map_insert -> "wire.map-insert"
  | Wire_host_call -> "wire.host-call"
  | Wire_reject -> "wire.reject"
  | Wire_display -> "wire.display"
  | Expr_reference -> "wire.expr.reference"
  | Expr_persistent_hash -> "wire.expr.persistent-hash"
  | Expr_map_lookup -> "wire.expr.map-lookup"
  | Expr_length_property -> "wire.expr.length-property"
  | Expr_includes_call -> "wire.expr.includes-call"
  | Expr_index_access -> "wire.expr.index-access"
  | Expr_function_call -> "wire.expr.function-call"
  | Expr_data_constr_call -> "wire.expr.data-constr-call"
  | Expr_unary_op -> "wire.expr.unary-op"
  | Expr_conditional -> "wire.expr.conditional"
  | Expr_slice -> "wire.expr.slice"
  | Expr_bytes_concat -> "wire.expr.bytes-concat"
  | Expr_binary_op -> "wire.expr.binary-op"
  | Expr_boolean_literal -> "wire.expr.boolean-literal"
  | Expr_bytes_literal -> "wire.expr.bytes-literal"
  | Expr_pad_bytes_literal -> "wire.expr.pad-bytes-literal"
  | Expr_uint_literal -> "wire.expr.uint-literal"
  | Unsupported_opcode value -> value

let opcode_scope_blocker = function
  | Wire_assign | Wire_branch | Wire_return | Wire_return_unit
  | Expr_reference | Expr_persistent_hash | Expr_length_property
  | Expr_includes_call | Expr_index_access | Expr_function_call
  | Expr_data_constr_call | Expr_unary_op | Expr_conditional | Expr_slice
  | Expr_bytes_concat | Expr_binary_op | Expr_boolean_literal
  | Expr_bytes_literal | Expr_pad_bytes_literal | Expr_uint_literal ->
      None
  | Expr_map_lookup -> Some "official-map-lookup-deferred"
  | Wire_map_insert -> Some "official-map-insert-deferred"
  | Wire_host_call -> Some "official-witness-callback-deferred"
  | Wire_reject -> Some "official-rejection-deferred"
  | Wire_display -> Some "official-display-diagnostic-deferred"
  | Unsupported_opcode value ->
      Some ("unsupported-wire-opcode:" ^ value)

let wire_of_yojson json =
  {
    wire_id =
      Option.value (assoc_string "wireId" json) ~default:"<missing-wire-id>";
    source_kind =
      source_kind_of_string
        (Option.value (assoc_string "sourceKind" json) ~default:"unknown");
    role = Option.map role_of_string (assoc_string "role" json);
    typ = assoc_string "type" json;
    value_name = assoc_string "valueName" json;
    source_name = assoc_string "sourceName" json;
    expression_id = assoc_string "expressionId" json;
    constant_value = assoc "constantValue" json;
  }

let instruction_of_yojson json =
  let raw_opcode =
    Option.value (assoc_string "wireOpcode" json)
      ~default:"<missing-wire-opcode>"
  in
  {
    instruction_id =
      Option.value (assoc_string "instructionId" json)
        ~default:"<missing-instruction-id>";
    phase = assoc_string "phase" json;
    opcode = opcode_of_string raw_opcode;
    raw_opcode;
    input_wire_ids = assoc_string_list "inputWireIds" json;
    output_wire_ids = assoc_string_list "outputWireIds" json;
    expression_id = assoc_string "expressionId" json;
    expression_kind = assoc_string "expressionKind" json;
    payload_present = assoc "encoderPayload" json <> None;
    source_instruction_ref = assoc "sourceInstructionRef" json;
  }

let wire_ids wires = List.map (fun wire -> wire.wire_id) wires

let missing_wire_ids wires instructions =
  let known = Hashtbl.create 32 in
  List.iter (fun id -> Hashtbl.replace known id ()) (wire_ids wires);
  instructions
  |> List.concat_map (fun instruction ->
         instruction.input_wire_ids @ instruction.output_wire_ids)
  |> List.filter (fun id -> not (Hashtbl.mem known id))
  |> unique_strings

let missing_payload_instruction_ids instructions =
  instructions
  |> List.filter_map (fun instruction ->
         if instruction.payload_present then None
         else Some instruction.instruction_id)

let opcode_blockers instructions =
  instructions
  |> List.filter_map (fun instruction -> opcode_scope_blocker instruction.opcode)
  |> unique_strings

let field_nonempty name json = assoc_string_list name json <> []

let ready_for_raw_encoder json =
  match assoc "encoderInputValidation" json with
  | Some validation -> bool_field_or_false "readyForRawEncoder" validation
  | None -> false

let circuit_name circuit =
  Option.value circuit.compact_name
    ~default:
      (Option.value circuit.source_name ~default:"<unknown-circuit>")

let structural_blockers row wires instructions =
  let missing_wires = missing_wire_ids wires instructions in
  let missing_payloads = missing_payload_instruction_ids instructions in
  let base =
    (if ready_for_raw_encoder row then [] else [ "encoder-input-not-ready" ])
    @ (if missing_wires = [] then []
       else [ "official-wire-reference-unresolved" ])
    @ (if missing_payloads = [] then []
       else [ "official-encoder-payload-missing" ])
    @ (if field_nonempty "ledgerReadWireIds" row then
         [ "official-ledger-read-deferred" ]
       else [])
    @ (if field_nonempty "ledgerWriteWireIds" row then
         [ "official-ledger-write-deferred" ]
       else [])
    @ (if field_nonempty "witnessCallbackArgumentWireIds" row then
         [ "official-witness-callback-argument-deferred" ]
       else [])
    @ (if field_nonempty "witnessCallbackReturnWireIds" row then
         [ "official-witness-callback-return-deferred" ]
       else [])
    @ (if assoc_list "witnessStorageWires" row <> [] then
         [ "official-witness-storage-deferred" ]
       else [])
    @ (if
         Option.value (assoc_string "returnType" row) ~default:"[]" <> "[]"
         && not (field_nonempty "returnWireIds" row)
       then [ "official-return-wire-missing" ]
       else [])
    @ opcode_blockers instructions
  in
  unique_strings base

let circuit_of_yojson row =
  let wires = List.map wire_of_yojson (assoc_list "wires" row) in
  let instructions =
    List.map instruction_of_yojson (assoc_list "instructions" row)
  in
  {
    source_name = assoc_string "sourceName" row;
    compact_name = assoc_string "compactName" row;
    return_type = assoc_string "returnType" row;
    ready_for_raw_encoder = ready_for_raw_encoder row;
    public_input_wire_ids = assoc_string_list "publicInputWireIds" row;
    ledger_read_wire_ids = assoc_string_list "ledgerReadWireIds" row;
    ledger_write_wire_ids = assoc_string_list "ledgerWriteWireIds" row;
    witness_callback_argument_wire_ids =
      assoc_string_list "witnessCallbackArgumentWireIds" row;
    witness_callback_return_wire_ids =
      assoc_string_list "witnessCallbackReturnWireIds" row;
    witness_storage_wire_ids =
      assoc_list "witnessStorageWires" row
      |> List.filter_map (assoc_string "wireId");
    return_wire_ids = assoc_string_list "returnWireIds" row;
    wires;
    instructions;
    structural_blockers = structural_blockers row wires instructions;
  }

let model_of_encoder_input ?(source_encoder_input =
    "contract.direct-zkir-encoder-input.json") encoder_input =
  {
    contract = assoc_string "contract" encoder_input;
    source_encoder_input;
    circuits = List.map circuit_of_yojson (assoc_list "circuits" encoder_input);
  }

let wire_to_yojson wire =
  `Assoc
    [
      ("wireId", `String wire.wire_id);
      ("sourceKind", `String (source_kind_to_string wire.source_kind));
      ("role", opt_string_json (Option.map role_to_string wire.role));
      ("type", opt_string_json wire.typ);
      ("valueName", opt_string_json wire.value_name);
      ("sourceName", opt_string_json wire.source_name);
      ("expressionId", opt_string_json wire.expression_id);
      ("constantValue", opt_json wire.constant_value);
    ]

let instruction_to_yojson instruction =
  `Assoc
    [
      ("instructionId", `String instruction.instruction_id);
      ("phase", opt_string_json instruction.phase);
      ("wireOpcode", `String (opcode_to_string instruction.opcode));
      ("rawWireOpcode", `String instruction.raw_opcode);
      ("inputWireIds", string_list_json instruction.input_wire_ids);
      ("outputWireIds", string_list_json instruction.output_wire_ids);
      ("expressionId", opt_string_json instruction.expression_id);
      ("expressionKind", opt_string_json instruction.expression_kind);
      ("encoderPayloadPresent", `Bool instruction.payload_present);
      ("sourceInstructionRef", opt_json instruction.source_instruction_ref);
      ( "officialScopeBlocker",
        match opcode_scope_blocker instruction.opcode with
        | None -> `Null
        | Some blocker -> `String blocker );
    ]

let circuit_official_blockers circuit =
  if circuit.structural_blockers = [] then [ official_format_unimplemented ]
  else circuit.structural_blockers

let circuit_to_yojson circuit =
  let pure_public_candidate = circuit.structural_blockers = [] in
  `Assoc
    [
      ("sourceName", opt_string_json circuit.source_name);
      ("compactName", opt_string_json circuit.compact_name);
      ("returnType", opt_string_json circuit.return_type);
      ("officialScope", `String "pure-public-circuit-v1");
      ("typedModelReady", `Bool true);
      ("readyForRawEncoder", `Bool circuit.ready_for_raw_encoder);
      ("purePublicCandidate", `Bool pure_public_candidate);
      ("officialEmissionReady", `Bool false);
      ( "structuralBlockers",
        string_list_json circuit.structural_blockers );
      ( "officialEmissionBlockers",
        string_list_json (circuit_official_blockers circuit) );
      ("publicInputWireIds", string_list_json circuit.public_input_wire_ids);
      ("ledgerReadWireIds", string_list_json circuit.ledger_read_wire_ids);
      ("ledgerWriteWireIds", string_list_json circuit.ledger_write_wire_ids);
      ( "witnessCallbackArgumentWireIds",
        string_list_json circuit.witness_callback_argument_wire_ids );
      ( "witnessCallbackReturnWireIds",
        string_list_json circuit.witness_callback_return_wire_ids );
      ("witnessStorageWireIds", string_list_json circuit.witness_storage_wire_ids);
      ("returnWireIds", string_list_json circuit.return_wire_ids);
      ("typedWireCount", `Int (List.length circuit.wires));
      ("typedInstructionCount", `Int (List.length circuit.instructions));
      ("typedWires", `List (List.map wire_to_yojson circuit.wires));
      ( "typedInstructionOrder",
        string_list_json
          (List.map (fun instruction -> instruction.instruction_id)
             circuit.instructions) );
      ( "typedInstructions",
        `List (List.map instruction_to_yojson circuit.instructions) );
    ]

let phase_scope_candidates circuits =
  List.filter (fun circuit -> circuit.structural_blockers = []) circuits

let scope_blocked circuits =
  List.filter (fun circuit -> circuit.structural_blockers <> []) circuits

let model_status model =
  let candidates = phase_scope_candidates model.circuits in
  let blocked = scope_blocked model.circuits in
  match (model.circuits, candidates, blocked) with
  | [], _, _ -> "no-official-emitter-circuits"
  | _, _ :: _, [] -> "typed-model-ready-official-format-unimplemented"
  | _, _ :: _, _ :: _ -> "mixed-official-scope-candidates"
  | _, [], _ :: _ -> "blocked-by-official-scope"
  | _ :: _, [], [] -> "blocked-by-official-scope"

let model_blocking_reasons model =
  let structural =
    model.circuits
    |> List.concat_map (fun circuit -> circuit.structural_blockers)
  in
  let format =
    if phase_scope_candidates model.circuits = [] then []
    else [ official_format_unimplemented ]
  in
  unique_strings (structural @ format)

let to_yojson ?(source_encoder_input =
    "contract.direct-zkir-encoder-input.json") ir =
  let encoder_input = Direct_zkir_encoder_input.to_yojson ir in
  let model = model_of_encoder_input ~source_encoder_input encoder_input in
  let candidates = phase_scope_candidates model.circuits in
  let blocked = scope_blocked model.circuits in
  `Assoc
    [
      ("format", `String "cabol-direct-zkir-official-emitter");
      ("version", `Int 1);
      ("target", `String "MIDNIGHT-ZKIR-V1");
      ("status", `String (model_status model));
      ("artifactKind", `String "cabol-official-direct-emitter-model");
      ("officialScope", `String "pure-public-circuit-v1");
      ("officialZkir", `Bool false);
      ("rawZkirEmitted", `Bool false);
      ("officialEmitterAvailable", `Bool false);
      ("typedModelBuilt", `Bool (model.circuits <> []));
      ("officialEmissionReady", `Bool false);
      ( "officialEmissionBlockers",
        string_list_json (model_blocking_reasons model) );
      ("sourceEncoderInput", `String model.source_encoder_input);
      ("contract", opt_string_json model.contract);
      ("typedCircuitCount", `Int (List.length model.circuits));
      ("phaseScopeCandidateCircuitCount", `Int (List.length candidates));
      ( "phaseScopeCandidateCircuits",
        string_list_json (List.map circuit_name candidates) );
      ("scopeBlockedCircuitCount", `Int (List.length blocked));
      ( "scopeBlockedCircuits",
        string_list_json (List.map circuit_name blocked) );
      ("circuits", `List (List.map circuit_to_yojson model.circuits));
      ( "message",
        `String
          "CABOL built a typed official-direct emitter model from the encoder-input handoff. Official Midnight ZKIR text/binary emission is still disabled until the official format and key lifecycle are implemented." );
    ]

let summary_json ?(artifact = "contract.direct-zkir-official-emitter.json")
    ?(map_artifact = "contract.direct-zkir-official-emitter.map.json") emitter =
  `Assoc
    [
      ("format", `String "cabol-direct-zkir-official-emitter-summary");
      ("version", `Int 1);
      ("artifact", `String artifact);
      ("mapArtifact", `String map_artifact);
      ("status", field_or_null "status" emitter);
      ("officialScope", field_or_null "officialScope" emitter);
      ("officialZkir", field_or_null "officialZkir" emitter);
      ("rawZkirEmitted", field_or_null "rawZkirEmitted" emitter);
      ("officialEmitterAvailable", field_or_null "officialEmitterAvailable" emitter);
      ("typedModelBuilt", field_or_null "typedModelBuilt" emitter);
      ("officialEmissionReady", field_or_null "officialEmissionReady" emitter);
      ("typedCircuitCount", field_or_null "typedCircuitCount" emitter);
      ( "phaseScopeCandidateCircuitCount",
        field_or_null "phaseScopeCandidateCircuitCount" emitter );
      ( "phaseScopeCandidateCircuits",
        field_or_null "phaseScopeCandidateCircuits" emitter );
      ("scopeBlockedCircuitCount", field_or_null "scopeBlockedCircuitCount" emitter);
      ("scopeBlockedCircuits", field_or_null "scopeBlockedCircuits" emitter);
      ("officialEmissionBlockers", field_or_null "officialEmissionBlockers" emitter);
    ]

let render ?source_encoder_input ir =
  to_yojson ?source_encoder_input ir |> Midnight_ir.pp_json

let source_ref_field instruction =
  match instruction.source_instruction_ref with
  | None -> `Null
  | Some value -> value

let wire_map_row ~circuit_name row_index wire =
  `Assoc
    [
      ("row", `Int row_index);
      ("kind", `String "typed-wire");
      ("circuit", `String circuit_name);
      ("wireId", `String wire.wire_id);
      ("sourceKind", `String (source_kind_to_string wire.source_kind));
      ("role", opt_string_json (Option.map role_to_string wire.role));
      ("type", opt_string_json wire.typ);
      ("valueName", opt_string_json wire.value_name);
      ("sourceName", opt_string_json wire.source_name);
      ("expressionId", opt_string_json wire.expression_id);
    ]

let instruction_map_row ~circuit_name row_index instruction =
  `Assoc
    [
      ("row", `Int row_index);
      ("kind", `String "typed-instruction");
      ("circuit", `String circuit_name);
      ("instructionId", `String instruction.instruction_id);
      ("phase", opt_string_json instruction.phase);
      ("wireOpcode", `String (opcode_to_string instruction.opcode));
      ("rawWireOpcode", `String instruction.raw_opcode);
      ("expressionId", opt_string_json instruction.expression_id);
      ("expressionKind", opt_string_json instruction.expression_kind);
      ("inputWireIds", string_list_json instruction.input_wire_ids);
      ("outputWireIds", string_list_json instruction.output_wire_ids);
      ("encoderPayloadPresent", `Bool instruction.payload_present);
      ("sourceInstructionRef", source_ref_field instruction);
      ("futureZkirLine", `Null);
      ("futureZkirColumn", `Null);
    ]

let circuit_map_rows row_start circuit =
  let name = circuit_name circuit in
  let header =
    `Assoc
      [
        ("row", `Int row_start);
        ("kind", `String "typed-circuit");
        ("circuit", `String name);
        ("sourceName", opt_string_json circuit.source_name);
        ("compactName", opt_string_json circuit.compact_name);
        ("returnType", opt_string_json circuit.return_type);
        ("purePublicCandidate", `Bool (circuit.structural_blockers = []));
        ("structuralBlockers", string_list_json circuit.structural_blockers);
        ( "officialEmissionBlockers",
          string_list_json (circuit_official_blockers circuit) );
      ]
  in
  let wire_start = row_start + 1 in
  let wire_rows =
    circuit.wires
    |> List.mapi (fun index wire ->
           wire_map_row ~circuit_name:name (wire_start + index) wire)
  in
  let instruction_start = wire_start + List.length circuit.wires in
  let instruction_rows =
    circuit.instructions
    |> List.mapi (fun index instruction ->
           instruction_map_row ~circuit_name:name
             (instruction_start + index) instruction)
  in
  header :: wire_rows @ instruction_rows

let map_rows model =
  let _next_row, rows =
    List.fold_left
      (fun (row, acc) circuit ->
        let circuit_rows = circuit_map_rows row circuit in
        (row + List.length circuit_rows, acc @ circuit_rows))
      (1, []) model.circuits
  in
  rows

let map_json ?(source_encoder_input = "contract.direct-zkir-encoder-input.json")
    ?(source_emitter_model = "contract.direct-zkir-official-emitter.json") ir =
  let encoder_input = Direct_zkir_encoder_input.to_yojson ir in
  let model = model_of_encoder_input ~source_encoder_input encoder_input in
  let rows = map_rows model in
  `Assoc
    [
      ("format", `String "cabol-direct-zkir-official-emitter-map");
      ("version", `Int 1);
      ("target", `String "MIDNIGHT-ZKIR-V1");
      ( "artifactKind",
        `String "cabol-official-direct-emitter-source-map" );
      ("officialZkir", `Bool false);
      ("rawZkirEmitted", `Bool false);
      ("officialEmitterAvailable", `Bool false);
      ("officialEmissionReady", `Bool false);
      ("sourceEncoderInput", `String source_encoder_input);
      ("sourceEmitterModel", `String source_emitter_model);
      ("futureZkirArtifact", `Null);
      ("contract", opt_string_json model.contract);
      ("mappedCircuitCount", `Int (List.length model.circuits));
      ("mappedRowCount", `Int (List.length rows));
      ("lineMappings", `List rows);
      ( "message",
        `String
          "CABOL preserved typed official-direct emitter source references for future official .zkir emission. No official ZKIR text has been emitted yet." );
    ]

let render_map ?source_encoder_input ?source_emitter_model ir =
  map_json ?source_encoder_input ?source_emitter_model ir |> Midnight_ir.pp_json
