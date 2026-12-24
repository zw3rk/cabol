type source_kind =
  | Value
  | Expression
  | Unknown_source_kind of string

type wire_role =
  | Public_input
  | Public_argument
  | Constant
  | Working
  | Ledger
  | Ledger_read
  | Ledger_write
  | Linkage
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
  usage : string option;
  value_name : string option;
  source_name : string option;
  occurs_count : int option;
  vector_element_type : string option;
  expression_id : string option;
  constant_value : Yojson.Safe.t option;
}

type instruction = {
  instruction_id : string;
  operation_id : string option;
  operation_kind : string option;
  phase : string option;
  opcode : opcode;
  raw_opcode : string;
  input_wire_ids : string list;
  output_wire_ids : string list;
  expression_id : string option;
  expression_kind : string option;
  payload_present : bool;
  encoder_payload : Yojson.Safe.t option;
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

(* MZK-O S2 perf: the dependency walks below run once per deferred
   instruction during IrSource blocker classification, and each walk
   re-scanned the instruction list per wire with no memoization. Past a
   few hundred wires (dynamic PERFORM unrolling) that turns cubic and
   compiles never finish. Tables are built once per physical circuit and
   walk results memoized per wire. Wire/circuit records are immutable, so
   physical identity is a sound cache key; every fresh circuit misses
   exactly once. Memoized results are exact on acyclic graphs (the
   [seen] guard never fires, so results are path-independent); on a
   cyclic graph both the old and new walk terminate with the same
   false-on-revisit bias. *)
type dependency_tables = {
  producers_by_wire : (string, instruction list) Hashtbl.t;
  consumers_by_wire : (string, instruction list) Hashtbl.t;
  wires_by_id : (string, wire) Hashtbl.t;
  depends_on_raw_data_wire : (string, bool) Hashtbl.t;
  depends_on_raw_data_identity : (string, bool) Hashtbl.t;
  uint_policy_blockers : (string, string list) Hashtbl.t;
}

let dependency_tables_cache : (circuit * dependency_tables) option ref =
  ref None

let dependency_tables (circuit : circuit) =
  match !dependency_tables_cache with
  | Some (cached_circuit, tables) when cached_circuit == circuit -> tables
  | _ ->
      (* Reverse iteration + cons keeps each bucket in circuit order,
         matching the old List.filter. *)
      let producers_by_wire = Hashtbl.create 64 in
      let consumers_by_wire = Hashtbl.create 64 in
      List.rev circuit.instructions
      |> List.iter (fun (instruction : instruction) ->
             instruction.output_wire_ids
             |> List.iter (fun wire_id ->
                    let existing =
                      Hashtbl.find_opt producers_by_wire wire_id
                      |> Option.value ~default:[]
                    in
                    Hashtbl.replace producers_by_wire wire_id
                      (instruction :: existing));
             instruction.input_wire_ids
             |> List.iter (fun wire_id ->
                    let existing =
                      Hashtbl.find_opt consumers_by_wire wire_id
                      |> Option.value ~default:[]
                    in
                    Hashtbl.replace consumers_by_wire wire_id
                      (instruction :: existing)));
      let wires_by_id = Hashtbl.create 64 in
      circuit.wires
      |> List.iter (fun (wire : wire) ->
             (* First-wins: matches wire_by_id (List.find_opt) exactly. *)
             if not (Hashtbl.mem wires_by_id wire.wire_id) then
               Hashtbl.add wires_by_id wire.wire_id wire);
      let tables =
        {
          producers_by_wire;
          consumers_by_wire;
          wires_by_id;
          depends_on_raw_data_wire = Hashtbl.create 64;
          depends_on_raw_data_identity = Hashtbl.create 64;
          uint_policy_blockers = Hashtbl.create 64;
        }
      in
      dependency_tables_cache := Some (circuit, tables);
      tables

(* MZK-O R9: indexed wire lookup (moved up from below so every
   lowering-path caller can use it). First-wins: matches wire_by_id
   (List.find_opt) exactly. *)
let wire_by_id_tables tables id = Hashtbl.find_opt tables.wires_by_id id

let wire_producers circuit wire_id =
  Hashtbl.find_opt (dependency_tables circuit).producers_by_wire wire_id
  |> Option.value ~default:[]

let first_producer_for_wire circuit wire_id =
  match
    Hashtbl.find_opt (dependency_tables circuit).producers_by_wire wire_id
  with
  | Some (producer :: _) -> Some producer
  | Some [] | None -> None


type model = {
  contract : string option;
  source_encoder_input : string;
  circuits : circuit list;
}

type validation_issue = {
  category : string;
  reason : string;
  severity : string;
  wire_id : string option;
  instruction_id : string option;
  field : string option;
  expected : string option;
  observed : string option;
}

let official_format_unimplemented = "official-zkir-format-unimplemented"

let official_serializer_pin_kinds =
  [
    "official-text-zkir-grammar";
    "official-serializer-command-contract";
    "official-serializer-library-interface";
    "official-zkir-linter-validation-contract";
  ]

type official_serializer_pin = {
  pin_kind : string;
  contract_name : string;
  contract_version : string;
  authority : string;
  source_uri : string option;
  content_digest : string option;
  source_repository_ref : string option;
  crate_name : string option;
  crate_version : string option;
  ir_format : string option;
  text_grammar_version : string option;
  instruction_set_version : string option;
  binary_tool_name : string option;
  validation_command : string option;
  supported_cli_subcommands : string list;
  accepted_input_extensions : string list;
  generated_output_extensions : string list;
  verified_official : bool;
}

let make_official_serializer_pin ?source_uri ?content_digest
    ?source_repository_ref ?crate_name ?crate_version ?ir_format
    ?text_grammar_version ?instruction_set_version ?binary_tool_name
    ?validation_command ?(supported_cli_subcommands = [])
    ?(accepted_input_extensions = []) ?(generated_output_extensions = [])
    ?(verified_official = false) ~pin_kind ~contract_name
    ~contract_version ~authority () =
  {
    pin_kind;
    contract_name;
    contract_version;
    authority;
    source_uri;
    content_digest;
    source_repository_ref;
    crate_name;
    crate_version;
    ir_format;
    text_grammar_version;
    instruction_set_version;
    binary_tool_name;
    validation_command;
    supported_cli_subcommands;
    accepted_input_extensions;
    generated_output_extensions;
    verified_official;
  }

let string_list_json values =
  `List (List.map (fun value -> `String value) values)

let official_external_contract_decision_json =
  Official_external_contract.decision_json

let assoc name = function
  | `Assoc fields -> List.assoc_opt name fields
  | _ -> None

let assoc_string name json =
  match assoc name json with Some (`String value) -> Some value | _ -> None

let assoc_int name json =
  match assoc name json with Some (`Int value) -> Some value | _ -> None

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

let string_is_nonempty value = String.trim value <> ""

let string_contains ~needle value =
  let needle_len = String.length needle in
  let value_len = String.length value in
  let rec loop index =
    index + needle_len <= value_len
    && (String.sub value index needle_len = needle || loop (index + 1))
  in
  needle_len = 0 || loop 0

let command_first_token value =
  value |> String.trim |> String.split_on_char ' '
  |> List.find_opt string_is_nonempty

let command_names_binary ~binary_tool_name command =
  match command_first_token command with
  | Some token ->
      String.equal (Filename.basename token) binary_tool_name
      || String.equal token binary_tool_name
  | None -> false

let string_list_contains expected values =
  List.exists (String.equal expected) values

let string_has_prefix ~prefix value =
  let prefix_len = String.length prefix in
  String.length value >= prefix_len && String.sub value 0 prefix_len = prefix

let require_selected_optional failures ?missing ~mismatch ~expected = function
  | Some value when String.equal value expected -> ()
  | Some _ -> failures := mismatch :: !failures
  | None -> (
      match missing with
      | Some failure -> failures := failure :: !failures
      | None -> ())

let is_selected_serializer_contract_pin_kind = function
  | "official-serializer-command-contract"
  | "official-serializer-library-interface" ->
      true
  | _ -> false

let compact_identifier_char = function
  | 'a' .. 'z' | 'A' .. 'Z' | '0' .. '9' | '_' -> true
  | _ -> false

let string_references_compact_identifier ~identifier value =
  let identifier_len = String.length identifier in
  let value_len = String.length value in
  let boundary_before index =
    index = 0 || not (compact_identifier_char value.[index - 1])
  in
  let boundary_after index =
    index + identifier_len >= value_len
    || not (compact_identifier_char value.[index + identifier_len])
  in
  let rec loop index =
    index + identifier_len <= value_len
    && ((String.sub value index identifier_len = identifier
         && boundary_before index && boundary_after index)
       || loop (index + 1))
  in
  identifier_len > 0 && loop 0

let official_serializer_pin_to_json pin =
  `Assoc
    [
      ("format", `String "cabol-official-zkir-serializer-pin");
      ("version", `Int 1);
      ("target", `String "MIDNIGHT-ZKIR-V1");
      ("pinKind", `String pin.pin_kind);
      ("contractName", `String pin.contract_name);
      ("contractVersion", `String pin.contract_version);
      ("authority", `String pin.authority);
      ("sourceUri", opt_string_json pin.source_uri);
      ("contentDigest", opt_string_json pin.content_digest);
      ("sourceRepositoryRef", opt_string_json pin.source_repository_ref);
      ("crateName", opt_string_json pin.crate_name);
      ("crateVersion", opt_string_json pin.crate_version);
      ("irFormat", opt_string_json pin.ir_format);
      ("textGrammarVersion", opt_string_json pin.text_grammar_version);
      ("instructionSetVersion", opt_string_json pin.instruction_set_version);
      ("binaryToolName", opt_string_json pin.binary_tool_name);
      ("validationCommand", opt_string_json pin.validation_command);
      ( "supportedCliSubcommands",
        string_list_json pin.supported_cli_subcommands );
      ( "acceptedInputExtensions",
        string_list_json pin.accepted_input_extensions );
      ( "generatedOutputExtensions",
        string_list_json pin.generated_output_extensions );
      ("verifiedOfficial", `Bool pin.verified_official);
    ]

let required_string_field field json =
  match assoc field json with
  | Some (`String value) -> Ok value
  | Some _ -> Error (field ^ "-must-be-string")
  | None -> Error (field ^ "-missing")

let required_int_field field json =
  match assoc field json with
  | Some (`Int value) -> Ok value
  | Some _ -> Error (field ^ "-must-be-integer")
  | None -> Error (field ^ "-missing")

let required_bool_field field json =
  match assoc field json with
  | Some (`Bool value) -> Ok value
  | Some _ -> Error (field ^ "-must-be-boolean")
  | None -> Error (field ^ "-missing")

let optional_string_field field json =
  match assoc field json with
  | None | Some `Null -> Ok None
  | Some (`String value) -> Ok (Some value)
  | Some _ -> Error (field ^ "-must-be-string-or-null")

let optional_string_list_field field json =
  match assoc field json with
  | None | Some `Null -> Ok []
  | Some (`List values) ->
      let rec loop acc = function
        | [] -> Ok (List.rev acc)
        | `String value :: rest -> loop (value :: acc) rest
        | _ -> Error (field ^ "-must-be-list-of-strings")
      in
      loop [] values
  | Some _ -> Error (field ^ "-must-be-list-of-strings")

let bind_result result f = match result with Ok value -> f value | Error _ as e -> e

let official_serializer_pin_of_json json =
  let ( let* ) = bind_result in
  match json with
  | `Assoc _ ->
      let* format = required_string_field "format" json in
      let* version = required_int_field "version" json in
      let* target = required_string_field "target" json in
      if not (String.equal format "cabol-official-zkir-serializer-pin") then
        Error "format-must-be-cabol-official-zkir-serializer-pin"
      else if version <> 1 then Error "version-must-be-1"
      else if not (String.equal target "MIDNIGHT-ZKIR-V1") then
        Error "target-must-be-MIDNIGHT-ZKIR-V1"
      else
        let* pin_kind = required_string_field "pinKind" json in
        let* contract_name = required_string_field "contractName" json in
        let* contract_version = required_string_field "contractVersion" json in
        let* authority = required_string_field "authority" json in
        let* source_uri = optional_string_field "sourceUri" json in
        let* content_digest = optional_string_field "contentDigest" json in
        let* source_repository_ref =
          optional_string_field "sourceRepositoryRef" json
        in
        let* crate_name = optional_string_field "crateName" json in
        let* crate_version = optional_string_field "crateVersion" json in
        let* ir_format = optional_string_field "irFormat" json in
        let* text_grammar_version =
          optional_string_field "textGrammarVersion" json
        in
        let* instruction_set_version =
          optional_string_field "instructionSetVersion" json
        in
        let* binary_tool_name = optional_string_field "binaryToolName" json in
        let* validation_command = optional_string_field "validationCommand" json in
        let* supported_cli_subcommands =
          optional_string_list_field "supportedCliSubcommands" json
        in
        let* accepted_input_extensions =
          optional_string_list_field "acceptedInputExtensions" json
        in
        let* generated_output_extensions =
          optional_string_list_field "generatedOutputExtensions" json
        in
        let* verified_official = required_bool_field "verifiedOfficial" json in
        Ok
          (make_official_serializer_pin ?source_uri ?content_digest
             ?source_repository_ref ?crate_name ?crate_version ?ir_format
             ?text_grammar_version ?instruction_set_version ?binary_tool_name
             ?validation_command ~supported_cli_subcommands
             ~accepted_input_extensions ~generated_output_extensions
             ~verified_official ~pin_kind ~contract_name ~contract_version
             ~authority ())
  | _ -> Error "serializer-pin-json-must-be-object"

let official_serializer_pin_of_string text =
  try Yojson.Safe.from_string text |> official_serializer_pin_of_json with
  | Yojson.Json_error msg -> Error ("json-parse-error: " ^ msg)

let official_serializer_pin_from_file path =
  try Yojson.Safe.from_file path |> official_serializer_pin_of_json with
  | Sys_error msg -> Error ("serializer-pin-file-error: " ^ msg)
  | Yojson.Json_error msg -> Error ("json-parse-error: " ^ msg)

let official_serializer_pin_path_from_sources ?cli_path ?env_path () =
  match cli_path with
  | Some path -> Some path
  | None -> (
      match env_path with
      | Some path when String.trim path <> "" -> Some path
      | _ -> None)

let official_serializer_pin_path_from_env () =
  official_serializer_pin_path_from_sources
    ?env_path:(Sys.getenv_opt "CABOL_MIDNIGHT_OFFICIAL_SERIALIZER_PIN")
    ()

let ir_minor_version_env_var = "CABOL_MIDNIGHT_IR_MINOR"

let ir_major_version_env_var = "CABOL_MIDNIGHT_IR_MAJOR"

let ir_major_zkir_version_env_var = "CABOL_MIDNIGHT_ZKIR_VERSION"

(* ZKIR v3 (ir_major = 3) emitter path. The default stays 2 with zero
   changes to v2 output. Resolution goes through the single
   Official_external_contract authority (CLI/env/defaults), so any
   ZKIR/IR_MAJOR conflict, cross-era mix, or unknown version fails closed
   here exactly as on the product route. *)
let ir_major_version_from_env () =
  (Official_external_contract.version_selection_of_env_exn ())
    .Official_external_contract.sel_ir_major

(* Lane K (G0): IR minor flip for the deployed proof-server line (8.0.3
   accepts IR 2.0 only). Default 1 preserves audit-line behavior until
   the comparison story exists. On the v3 line upstream only defines
   IrMinorVersion::V0 = 0 (zkir-v3/src/ir.rs accepts minor 0..=0), so
   ir_major = 3 always defaults to 0 regardless of the resolved ZKIR 3.x
   release; ir_major = 2 keeps the historical default 1. An explicitly
   set CABOL_MIDNIGHT_IR_MINOR honours "0" (and "1" on the v2 line) and
   fails closed on anything else. *)
let ir_minor_default ~ir_major () = if ir_major = 3 then 0 else 1

let ir_minor_version_from_env ?ir_major () =
  let ir_major =
    match ir_major with
    | Some major -> major
    | None -> ir_major_version_from_env ()
  in
  match Sys.getenv_opt ir_minor_version_env_var with
  | Some value when String.trim value = "" -> ir_minor_default ~ir_major ()
  | None -> ir_minor_default ~ir_major ()
  | Some value when String.trim value = "0" -> 0
  | Some value when ir_major = 3 ->
      invalid_arg ("ZKIR v3 IR minor is not supported: " ^ value ^ " (want 0)")
  | Some value when String.trim value = "1" -> 1
  | Some value ->
      invalid_arg
        ("ZKIR IR minor is not supported: " ^ value ^ " (want 0 or 1)")

let ir_source_version_string major minor =
  if major = 3 then (if minor = 0 then "3.0" else "3.1") else "2.1"

(* WP4: v3 operand formatting. Variable references are %-prefixed named SSA
   identifiers ("%v0", "%v1", ...); immediates are canonical little-endian
   0x hex strings with trailing zero bytes stripped (the v3 Operand rule:
   Immediate Fr is 0x LE hex, optional "-" prefix, trailing zeros stripped). *)

let v3_canonical_imm hex =
  let neg, digits =
    if String.length hex > 0 && hex.[0] = '-' then
      (true, String.sub hex 1 (String.length hex - 1))
    else (false, hex)
  in
  let digits = String.lowercase_ascii (String.trim digits) in
  let bare =
    if String.length digits >= 2 && String.sub digits 0 2 = "0x" then
      String.sub digits 2 (String.length digits - 2)
    else digits
  in
  let bare = if String.length bare mod 2 = 1 then "0" ^ bare else bare in
  let rec strip bytes =
    if String.length bytes > 2 && String.sub bytes (String.length bytes - 2) 2 = "00" then
      strip (String.sub bytes 0 (String.length bytes - 2))
    else bytes
  in
  let bare = if bare = "" then "00" else strip bare in
  (if neg then "-0x" else "0x") ^ bare

(* v2 numeric memory-index fields that become %-prefixed SSA references on
   the v3 path. "bits"/"count" stay integers (they are widths, not refs);
   "imm" is rewritten by v3_canonical_imm; "inputs"/"outputs" lists and the
   output "vals" list map elementwise. "val" is the upstream v3 operand key
   (copy/constrain/divmod read "val", never "var"); "input"/"bytes"/"native"/
   "point" cover the single-operand value ops with no v2 emitter yet. *)
let v3_var_ref_fields =
  [ "var"; "val"; "a"; "b"; "bit"; "cond"; "a_x"; "a_y"; "b_x"; "b_y";
    "scalar"; "divisor"; "modulus"; "guard"; "input"; "bytes"; "native";
    "point" ]

(* v3 SSA naming. Memory indices [0, num_inputs) are the circuit's declared
   inputs and name as %in0..%in(k-1) (matching the "inputs" envelope);
   allocated temporaries name as %v0.. (slot = index - num_inputs). *)
let v3_var ~num_inputs index =
  if index < 0 then invalid_arg "ZKIR v3 SSA index is negative"
  else if index < num_inputs then Printf.sprintf "%%in%d" index
  else Printf.sprintf "%%v%d" (index - num_inputs)

(* Upstream v3 instruction shape (zkir-v3/src/ir.rs, serde snake_case with
   an "op" tag): every value-producing instruction names its destination
   slot(s) as "output"/"outputs", constrain/copy read "val" (never "var"),
   impact is {"op", "guard", "inputs"}, and the terminator is
   {"op", "output", "vals"}. [dest] is the instruction's recorded
   destination slot list (empty for annotation/use-only ops). *)
let v3_single_output_ops =
  [
    "cond_select"; "test_eq"; "not"; "add"; "mul"; "neg"; "inv";
    "less_than"; "transient_hash"; "hash_to_curve"; "ec_mul";
    "ec_mul_generator"; "reconstitute_field"; "jubjub_scalar_from_native";
    "into_bytes32"; "from_bytes32"; "bytes32_from_low_high";
    "from_coordinates";
  ]

let v3_multi_output_ops =
  [
    "persistent_hash"; "keccak256"; "div_mod_power_of_two"; "encode";
    "into_coordinates"; "bytes32_into_low_high";
  ]

let v3_rewrite_operand ~num_inputs value =
  match value with
  | `Int n -> `String (v3_var ~num_inputs n)
  | other -> other

let v3_rewrite_operand_list ~num_inputs value =
  match value with
  | `List items -> `List (List.map (v3_rewrite_operand ~num_inputs) items)
  | other -> other

let v3_rewrite_instruction ~num_inputs ~dest json =
  match json with
  | `Assoc fields -> (
      let op =
        match List.assoc_opt "op" fields with
        | Some (`String op) -> op
        | _ -> ""
      in
      let output_name index = `String (v3_var ~num_inputs index) in
      let single_output () =
        match dest with
        | [ index ] -> [ ("output", output_name index) ]
        | _ ->
            invalid_arg
              ("ZKIR v3 rewrite: op " ^ op
             ^ " defines exactly one slot, destination log disagrees")
      in
      let multi_outputs () =
        [ ("outputs", `List (List.map output_name dest)) ]
      in
      let drop keys fields =
        List.filter (fun (key, _) -> not (List.mem key keys)) fields
      in
      let rewrite_field (key, value) =
        if key = "op" then (key, value)
        else if key = "imm" then
          match value with
          | `String hex -> (key, `String (v3_canonical_imm hex))
          | _ -> (key, value)
        else if key = "inputs" || key = "outputs" || key = "vals" then
          (key, v3_rewrite_operand_list ~num_inputs value)
        else if List.mem key v3_var_ref_fields then
          (key, v3_rewrite_operand ~num_inputs value)
        else (key, value)
      in
      let fields = List.map rewrite_field fields in
      let fields =
        match op with
        | "load_imm" -> (
            let imm =
              match List.assoc_opt "imm" fields with
              | Some (`String hex) -> hex
              | _ ->
                  invalid_arg
                    "ZKIR v3 rewrite: load_imm carries an immediate"
            in
            [ ("op", `String "copy"); ("val", `String imm) ]
            @ single_output ())
        | "copy" ->
            ("op", `String "copy")
            :: ("val", v3_rewrite_operand ~num_inputs
                  (match List.assoc_opt "var" fields with
                  | Some value -> value
                  | None ->
                      invalid_arg "ZKIR v3 rewrite: copy carries a var"))
            :: (drop [ "op"; "var" ] fields @ single_output ())
        | "constrain_bits" | "constrain_to_boolean" -> (
            match List.assoc_opt "var" fields with
            | Some value ->
                ("op", `String op)
                :: ("val", v3_rewrite_operand ~num_inputs value)
                :: drop [ "op"; "var" ] fields
            | None ->
                invalid_arg
                  ("ZKIR v3 rewrite: op " ^ op ^ " carries a var"))
        | "public_input" | "private_input" ->
            ("op", `String op)
            :: ("guard", v3_rewrite_operand ~num_inputs
                  (match List.assoc_opt "guard" fields with
                  | Some value -> value
                  | None -> `Null))
            :: ("type", `String "Scalar<BLS12-381>")
            :: (drop [ "op"; "guard"; "type" ] fields @ single_output ())
        | "div_mod_power_of_two" -> (
            match List.assoc_opt "var" fields with
            | Some value ->
                ("op", `String op)
                :: ("val", v3_rewrite_operand ~num_inputs value)
                :: (drop [ "op"; "var" ] fields @ multi_outputs ())
            | None ->
                ("op", `String op)
                :: (drop [ "op" ] fields @ multi_outputs ()))
        | "output" -> (
            match List.assoc_opt "var" fields with
            | Some value ->
                [
                  ("op", `String "output");
                  ("vals", `List [ v3_rewrite_operand ~num_inputs value ]);
                ]
            | None ->
                invalid_arg "ZKIR v3 rewrite: output carries a var")
        | _ when List.mem op v3_single_output_ops ->
            fields @ single_output ()
        | _ when List.mem op v3_multi_output_ops ->
            fields @ multi_outputs ()
        | _ -> fields
      in
      `Assoc fields)
  | other -> other

(* In-place impact fusion (zkir-v3/src/ir.rs Impact { guard, inputs }:
   the skip count is inputs.len(), so there are no "type"/"vals"/"skipped"
   keys). A declare_pub_input only binds to its own pi_skip: pending
   declares accumulate until the next skip assigns them a guard; a skip
   either opens a run (no open run), extends it (same guard), or closes it
   and opens a new one (guard change). Any other instruction (or the end of
   stream) flushes the open run at its position, then emits orphan declares
   (no skip seen) under a constant-true guard. declare_pub_input/pi_skip
   never appear in v3 output. *)
let v3_emit_impact guard inputs =
  `Assoc
    [
      ("op", `String "impact");
      ("guard", guard);
      ("inputs", `List (List.map (fun name -> `String name) inputs));
    ]

(* Fuse (json, dest-slot) pairs in place: impact groups define no slots,
   every other instruction keeps its recorded destination slots. *)
let v3_fuse_pairs paired =
  let flush_closed acc = function
    | None -> acc
    | Some (guard, inputs) -> (v3_emit_impact guard inputs, []) :: acc
  in
  let flush_pending acc = function
    | [] -> acc
    | pending -> (v3_emit_impact (`String "0x01") pending, []) :: acc
  in
  let rec loop acc closed pending = function
    | [] -> List.rev (flush_pending (flush_closed acc closed) pending)
    | (json, dest) :: rest -> (
        match json with
        | `Assoc fields -> (
            match List.assoc_opt "op" fields with
            | Some (`String "declare_pub_input") -> (
                let pending =
                  match List.assoc_opt "var" fields with
                  | Some (`String name) -> pending @ [ name ]
                  | _ -> pending
                in
                loop acc closed pending rest)
            | Some (`String "pi_skip") -> (
                let guard =
                  match List.assoc_opt "guard" fields with
                  | Some ((`String _ | `Int _) as g) -> g
                  | _ -> `Null
                in
                let acc, closed =
                  match closed with
                  | None -> (acc, Some (guard, pending))
                  | Some (prev_guard, prev_inputs) ->
                      if prev_guard = guard then
                        (acc, Some (guard, prev_inputs @ pending))
                      else
                        ( flush_closed acc (Some (prev_guard, prev_inputs)),
                          Some (guard, pending) )
                in
                loop acc closed [] rest)
            | _ ->
                loop
                  ((json, dest)
                  :: flush_pending (flush_closed acc closed) pending)
                  None [] rest)
        | _ ->
            loop
              ((json, dest)
              :: flush_pending (flush_closed acc closed) pending)
              None [] rest)
  in
  loop [] None [] paired

let v3_fuse_impact instructions =
  List.map fst
    (v3_fuse_pairs (List.map (fun json -> (json, [])) instructions))

let v3_name_is_var = function
  | `String s -> String.length s > 1 && s.[0] = '%'
  | _ -> false

(* Every %-variable read by a v3 instruction: the scalar ref fields plus
   the elementwise "inputs" and output "vals" lists. *)
let v3_uses_of_instruction json =
  match json with
  | `Assoc fields ->
      let scalar =
        List.filter_map
          (fun (key, value) ->
            if List.mem key v3_var_ref_fields && v3_name_is_var value then
              Some value
            else None)
          fields
      in
      let listed key =
        match List.assoc_opt key fields with
        | Some (`List items) ->
            List.filter_map
              (fun item -> if v3_name_is_var item then Some item else None)
              items
        | _ -> []
      in
      scalar @ listed "inputs" @ listed "vals"
  | _ -> []

(* v3 SSA well-formedness: every %-variable read as an operand is already
   bound (declared in "inputs" or defined by an earlier instruction's
   destination slots), and no %-variable is defined twice. [dests] aligns
   with [instructions]: the raw memory indices each v3 instruction defines
   (empty for annotation/use-only ops), named with the same v3_var rule as
   the rewrite. The JSON "output"/"outputs" field (when present) must name
   exactly the mapped destination slots. Fails closed with
   Invalid_argument. *)
let v3_json_string_list field fields =
  match List.assoc_opt field fields with
  | None -> None
  | Some (`List items) ->
      Some
        (List.map
           (function
             | `String name -> name
             | _ ->
                 invalid_arg
                   ("ZKIR v3 SSA validation: " ^ field
                  ^ " carries variable names"))
           items)
  | Some _ ->
      invalid_arg ("ZKIR v3 SSA validation: " ^ field ^ " is not a list")

let validate_v3_ssa_ir ~num_inputs ~dests instructions =
  if List.length dests <> List.length instructions then
    invalid_arg
      "ZKIR v3 SSA validation: destination log length does not match the \
       instruction stream";
  let bound = Hashtbl.create (num_inputs + (8 * List.length instructions)) in
  for index = 0 to num_inputs - 1 do
    Hashtbl.replace bound (Printf.sprintf "%%in%d" index) ()
  done;
  let defined = Hashtbl.create (8 * List.length instructions) in
  List.iter2
    (fun json dest ->
      let op, fields =
        match json with
        | `Assoc fields -> (
            match List.assoc_opt "op" fields with
            | Some (`String op) -> (op, fields)
            | _ -> ("<unknown>", fields))
        | _ -> ("<unknown>", [])
      in
      List.iter
        (fun operand ->
          match operand with
          | `String name ->
              if not (Hashtbl.mem bound name) then
                invalid_arg
                  (Printf.sprintf
                     "ZKIR v3 SSA violation in op %s: operand %s is not bound \
                      by inputs or an earlier instruction"
                     op name)
              else ()
          | _ -> ())
        (v3_uses_of_instruction json);
      let expected = List.map (v3_var ~num_inputs) dest in
      (match List.assoc_opt "output" fields with
      | None -> ()
      | Some (`String name) ->
          if [ name ] <> expected then
            invalid_arg
              (Printf.sprintf
                 "ZKIR v3 SSA violation in op %s: output %s does not match \
                  the destination log"
                 op name)
      | Some _ ->
          invalid_arg
            ("ZKIR v3 SSA violation in op " ^ op
           ^ ": output is not a variable name"));
      (match v3_json_string_list "outputs" fields with
      | None -> ()
      | Some names ->
          if names <> expected then
            invalid_arg
              (Printf.sprintf
                 "ZKIR v3 SSA violation in op %s: outputs disagree with the \
                  destination log"
                 op));
      List.iter
        (fun index ->
          let name = v3_var ~num_inputs index in
          if Hashtbl.mem defined name then
            invalid_arg
              (Printf.sprintf
                 "ZKIR v3 SSA violation in op %s: %s is defined more than \
                  once"
                 op name)
          else (
            Hashtbl.replace defined name ();
            Hashtbl.replace bound name ()))
        dest)
    instructions dests

(* Per-slot v3 input declarations (zkir-v3/src/ir.rs TypedIdentifier is
   exactly {"name", "type"}). CABOL lowers multi-field ABI arguments (such
   as Bytes<64>) into one native-scalar slot per field element, so every
   decomposed slot in IrSource.inputs is {"name": "%inK", "type":
   "Scalar<BLS12-381>"}; only a wire that occupies a single slot and maps
   to a single-slot v3 type keeps its own type name. [slot_multi] marks the
   slots whose wire spans more than one slot. The ABI-to-v3 wire framing
   (compact type, encoded length, slot span) is preserved in the candidate
   map's "inputWireTypes" sidecar instead. *)
let v3_typed_inputs ~num_inputs ~slot_types ~slot_multi =
  if List.length slot_types <> num_inputs then
    invalid_arg
      "ZKIR v3 typed inputs: slot type list length does not match num_inputs";
  if List.length slot_multi <> num_inputs then
    invalid_arg
      "ZKIR v3 typed inputs: slot span list length does not match num_inputs";
  List.mapi
    (fun index (compact_type, multi) ->
      let type_name =
        match compact_type with
        | Some typ when not multi -> (
            match Midnight_ir.zkir_v3_type_of_compact_type typ with
            | Some v3type
              when Midnight_ir.zkir_v3_encoded_len v3type = 1 ->
                Midnight_ir.zkir_v3_type_to_string v3type
            | _ -> "Scalar<BLS12-381>")
        | _ -> "Scalar<BLS12-381>"
      in
      `Assoc
        [
          ("name", `String (Printf.sprintf "%%in%d" index));
          ("type", `String type_name);
        ])
    (List.combine slot_types slot_multi)

(* v3 outputs mirror the emitted output instructions exactly: one entry per
   output instruction, typed by its operand's wire type (falling back to
   the circuit return type, then to the native scalar). A circuit with zero
   output instructions emits an empty list. *)
let v3_typed_outputs ~return_type ~output_operands =
  List.map
    (fun (_var, wire_type) ->
      let compact =
        match wire_type with
        | Some typ -> typ
        | None -> ( match return_type with Some typ -> typ | None -> "Field")
      in
      let v3type =
        match Midnight_ir.zkir_v3_type_of_compact_type compact with
        | Some v3type -> v3type
        | None -> Midnight_ir.V3Native
      in
      Midnight_ir.zkir_v3_serde_json v3type)
    output_operands

let v3_instructions_of_v2 ~num_inputs ~dests instructions =
  if List.length dests <> List.length instructions then
    invalid_arg
      "ZKIR v3 transform: destination log length does not match the v2 \
       instruction stream";
  let rewritten =
    List.map2
      (fun dest json -> v3_rewrite_instruction ~num_inputs ~dest json)
      dests instructions
  in
  let paired = List.combine rewritten dests in
  let fused = v3_fuse_pairs paired in
  validate_v3_ssa_ir ~num_inputs
    ~dests:(List.map snd fused)
    (List.map fst fused);
  List.map fst fused

let official_serializer_pin_failures pin =
  let failures = ref [] in
  let require_nonempty field value =
    if not (string_is_nonempty value) then
      failures := (field ^ "-missing") :: !failures
  in
  let require_list_value failure expected values =
    if not (string_list_contains expected values) then
      failures := failure :: !failures
  in
  let require_command_token command failure token =
    if not (string_contains ~needle:token command) then
      failures := failure :: !failures
  in
  let require_command_binary command failure binary_tool_name =
    match binary_tool_name with
    | Some binary when string_is_nonempty binary ->
        if not (command_names_binary ~binary_tool_name:binary command) then
          failures := failure :: !failures
    | _ -> ()
  in
  require_nonempty "pin-kind" pin.pin_kind;
  require_nonempty "contract-name" pin.contract_name;
  require_nonempty "contract-version" pin.contract_version;
  require_nonempty "authority" pin.authority;
  if
    string_is_nonempty pin.pin_kind
    && not (List.mem pin.pin_kind official_serializer_pin_kinds)
  then failures := "pin-kind-not-accepted" :: !failures;
  (match pin.pin_kind with
  | "official-text-zkir-grammar" ->
      if Option.is_none pin.text_grammar_version then
        failures := "text-grammar-version-required" :: !failures
  | "official-serializer-command-contract"
  | "official-serializer-library-interface" ->
      if Option.is_none pin.instruction_set_version then
        failures := "instruction-set-version-required" :: !failures;
      if Option.is_none pin.binary_tool_name then
        failures := "binary-tool-name-required" :: !failures;
      (match pin.validation_command with
      | None -> failures := "validation-command-required" :: !failures
      | Some command ->
          require_command_binary command
            "validation-command-binary-mismatch"
            pin.binary_tool_name;
          require_command_token command
            "validation-command-must-name-mock-compile-subcommand"
            " mock-compile ";
          require_command_token command
            "validation-command-missing-candidate-placeholder"
            "<candidate>");
      require_list_value "supported-cli-subcommands-missing-mock-compile"
        "mock-compile" pin.supported_cli_subcommands;
      require_list_value "accepted-input-extensions-missing-zkir" ".zkir"
        pin.accepted_input_extensions;
      require_list_value "accepted-input-extensions-missing-json" ".json"
        pin.accepted_input_extensions;
      require_list_value "generated-output-extensions-missing-zkir" ".zkir"
        pin.generated_output_extensions;
      require_list_value "generated-output-extensions-missing-zkir-map-json"
        ".zkir.map.json" pin.generated_output_extensions;
      (* Lane X: the OCaml JSON→bzkir serializer emits binary ZKIR under
         this pin's authority, so the pin must declare the .bzkir
         output. *)
      require_list_value "generated-output-extensions-missing-bzkir" ".bzkir"
        pin.generated_output_extensions
  | "official-zkir-linter-validation-contract" ->
      if Option.is_none pin.validation_command then
        failures := "validation-command-required" :: !failures
  | _ -> ());
  if pin.verified_official then (
    if is_selected_serializer_contract_pin_kind pin.pin_kind then (
        if
          not
            (String.equal pin.contract_name
               Official_external_contract.selected_serializer_contract)
        then
          failures :=
            "verified-pin-contract-name-not-selected-serializer-contract"
            :: !failures;
        if
          not
            (String.equal pin.contract_version
               Official_external_contract.selected_serializer_contract_version)
        then
          failures :=
            "verified-pin-contract-version-not-selected-serializer-contract"
            :: !failures;
        require_selected_optional failures
          ~mismatch:"verified-pin-source-uri-not-selected-external-contract"
          ~expected:Official_external_contract.selected_source_uri
          pin.source_uri;
        require_selected_optional failures
          ~mismatch:"verified-pin-content-digest-not-selected-external-contract"
          ~expected:Official_external_contract.selected_content_digest
          pin.content_digest;
        require_selected_optional failures
          ~missing:"verified-pin-source-repository-ref-required"
          ~mismatch:
            "verified-pin-source-repository-ref-not-selected-external-contract"
          ~expected:Official_external_contract.selected_source_repository_ref
          pin.source_repository_ref;
        require_selected_optional failures
          ~missing:"verified-pin-crate-name-required"
          ~mismatch:"verified-pin-crate-name-not-selected-zkir-crate"
          ~expected:Official_external_contract.selected_zkir_crate
          pin.crate_name;
        require_selected_optional failures
          ~missing:"verified-pin-crate-version-required"
          ~mismatch:"verified-pin-crate-version-not-selected-zkir-crate"
          ~expected:Official_external_contract.selected_zkir_crate_version
          pin.crate_version;
        require_selected_optional failures
          ~missing:"verified-pin-ir-format-required"
          ~mismatch:"verified-pin-ir-format-not-selected-ir-source-format"
          ~expected:Official_external_contract.selected_ir_source_format
          pin.ir_format;
        require_selected_optional failures
          ~missing:"verified-pin-instruction-set-version-required"
          ~mismatch:
            "verified-pin-instruction-set-version-not-selected-instruction-set"
          ~expected:Official_external_contract.selected_instruction_set_version
          pin.instruction_set_version;
        require_selected_optional failures
          ~missing:"verified-pin-binary-tool-name-required"
          ~mismatch:"verified-pin-binary-tool-not-selected-serializer"
          ~expected:
            Official_external_contract.selected_serializer_binary_tool_name
          pin.binary_tool_name);
    if not (String.equal pin.authority "midnight-official") then
      failures := "verified-pin-authority-not-midnight-official" :: !failures;
    (match pin.content_digest with
    | Some digest when string_is_nonempty digest -> ()
    | _ -> failures := "verified-pin-content-digest-required" :: !failures);
    match pin.source_uri with
    | Some uri
      when string_has_prefix ~prefix:"https://docs.midnight.network/" uri
           || string_has_prefix ~prefix:"https://github.com/midnightntwrk/" uri ->
        ()
    | Some _ -> failures := "verified-pin-source-not-official" :: !failures
    | None -> failures := "verified-pin-source-uri-required" :: !failures);
  List.rev !failures

let official_serializer_pin_validation_json = function
  | None ->
      ( false,
        false,
        "no-pin-provided",
        [],
        `Assoc
          [
            ("format", `String "cabol-official-zkir-serializer-pin-validation");
            ("version", `Int 1);
            ("target", `String "MIDNIGHT-ZKIR-V1");
            ("pinProvided", `Bool false);
            ("status", `String "no-pin-provided");
            ("validShape", `Bool false);
            ("verifiedOfficial", `Bool false);
            ("failures", `List []);
            ("pin", `Null);
          ] )
  | Some pin ->
      let failures = official_serializer_pin_failures pin in
      let valid_shape = failures = [] in
      let verified_official = valid_shape && pin.verified_official in
      let status =
        if not valid_shape then "invalid-pin"
        else if verified_official then "valid-official-pin"
        else "valid-pin-shape-unverified"
      in
      ( valid_shape,
        verified_official,
        status,
        failures,
        `Assoc
          [
            ("format", `String "cabol-official-zkir-serializer-pin-validation");
            ("version", `Int 1);
            ("target", `String "MIDNIGHT-ZKIR-V1");
            ("pinProvided", `Bool true);
            ("status", `String status);
            ("validShape", `Bool valid_shape);
            ("verifiedOfficial", `Bool verified_official);
            ("failures", string_list_json failures);
            ("pin", official_serializer_pin_to_json pin);
          ] )

let digest_json json =
  let text = Yojson.Safe.to_string json in
  (`String (Digest.string text |> Digest.to_hex), `String "md5")

let unique_strings values =
  let seen = Hashtbl.create 16 in
  values
  |> List.filter (fun value ->
         if Hashtbl.mem seen value then false
         else (
           Hashtbl.add seen value ();
           true))

(* MZK-O R9: linear duplicate detection (was O(n^2) via per-value
   recount with polymorphic equality: ~20min CPU on the 54K-op S3
   twin). Output identical: values occurring more than once, in
   first-occurrence order, deduplicated. *)
let duplicate_strings values =
  let counts = Hashtbl.create 16 in
  List.iter
    (fun value ->
      Hashtbl.replace counts value
        (1 + (Hashtbl.find_opt counts value |> Option.value ~default:0)))
    values;
  values
  |> List.filter (fun value ->
         Hashtbl.find_opt counts value |> Option.value ~default:0 > 1)
  |> unique_strings

let issue ?wire_id ?instruction_id ?field ?expected ?observed ~category
    reason =
  {
    category;
    reason;
    severity = "blocker";
    wire_id;
    instruction_id;
    field;
    expected;
    observed;
  }

let opt_field name value =
  match value with None -> [] | Some value -> [ (name, `String value) ]

let validation_issue_to_yojson ~circuit issue =
  `Assoc
    ([
       ("circuit", `String circuit);
       ("category", `String issue.category);
       ("reason", `String issue.reason);
       ("severity", `String issue.severity);
     ]
    @ opt_field "wireId" issue.wire_id
    @ opt_field "instructionId" issue.instruction_id
    @ opt_field "field" issue.field
    @ opt_field "expected" issue.expected
    @ opt_field "observed" issue.observed)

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
  | "public-argument" -> Public_argument
  | "constant" -> Constant
  | "working" -> Working
  | "ledger" -> Ledger
  | "ledger-read" -> Ledger_read
  | "ledger-write" -> Ledger_write
  | "linkage" -> Linkage
  | "witness" -> Witness
  | other -> Unknown_role other

let role_to_string = function
  | Public_input -> "public-input"
  | Public_argument -> "public-argument"
  | Constant -> "constant"
  | Working -> "working"
  | Ledger -> "ledger"
  | Ledger_read -> "ledger-read"
  | Ledger_write -> "ledger-write"
  | Linkage -> "linkage"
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
  | Wire_assign | Wire_branch | Wire_return | Wire_return_unit | Wire_map_insert
  | Wire_reject | Wire_display
  | Expr_reference | Expr_persistent_hash | Expr_map_lookup
  | Expr_length_property | Expr_includes_call | Expr_index_access
  | Expr_function_call | Expr_data_constr_call | Expr_unary_op
  | Expr_conditional | Expr_slice | Expr_bytes_concat | Expr_binary_op
  | Expr_boolean_literal | Expr_bytes_literal | Expr_pad_bytes_literal
  | Expr_uint_literal | Wire_host_call ->
      None
  | Unsupported_opcode value ->
      Some ("official-wire-opcode-unknown:" ^ value)

let payload_kind = function
  | Wire_assign -> "assign"
  | Wire_branch -> "branch"
  | Wire_return -> "return"
  | Wire_return_unit -> "return-unit"
  | Wire_map_insert -> "map-insert"
  | Wire_host_call -> "host-call"
  | Wire_reject -> "reject"
  | Wire_display -> "display"
  | Expr_reference -> "reference"
  | Expr_persistent_hash -> "persistent-hash"
  | Expr_map_lookup -> "map-lookup"
  | Expr_length_property -> "length-property"
  | Expr_includes_call -> "includes-call"
  | Expr_index_access -> "index-access"
  | Expr_function_call -> "function-call"
  | Expr_data_constr_call -> "data-constr-call"
  | Expr_unary_op -> "unary-op"
  | Expr_conditional -> "conditional"
  | Expr_slice -> "slice"
  | Expr_bytes_concat -> "bytes-concat"
  | Expr_binary_op -> "binary-op"
  | Expr_boolean_literal -> "boolean-literal"
  | Expr_bytes_literal -> "bytes-literal"
  | Expr_pad_bytes_literal -> "pad-bytes-literal"
  | Expr_uint_literal -> "uint-literal"
  (* MZK-O SITE-5: fixed token; the value is preserved in the adjacent
     wireOpcode field and the official-wire-opcode-unknown:<value>
     scope blocker. *)
  | Unsupported_opcode _ -> "unlowered"

let required_payload_fields = function
  | Expr_reference ->
      [
        "sourceValueWireId";
        "expressionType";
        "valueDependencyWireIds";
        "outputExpressionWireId";
      ]
  | Expr_persistent_hash ->
      [
        "typeArguments";
        "argumentExpressionInputWireIds";
        "expressionType";
        "valueDependencyWireIds";
        "outputExpressionWireId";
      ]
  | Expr_length_property ->
      [
        "receiverInputWireId";
        "expressionType";
        "valueDependencyWireIds";
        "outputExpressionWireId";
      ]
  | Expr_includes_call ->
      [
        "receiverInputWireId";
        "needleInputWireId";
        "expressionType";
        "valueDependencyWireIds";
        "outputExpressionWireId";
      ]
  | Expr_index_access ->
      [
        "receiverInputWireId";
        "indexInputWireId";
        "expressionType";
        "valueDependencyWireIds";
        "outputExpressionWireId";
      ]
  | Expr_function_call ->
      [
        "functionName";
        "argumentExpressionInputWireIds";
        "expressionType";
        "valueDependencyWireIds";
        "outputExpressionWireId";
      ]
  | Expr_data_constr_call ->
      [
        "functionName";
        "argumentExpressionInputWireIds";
        "expressionType";
        "valueDependencyWireIds";
        "outputExpressionWireId";
      ]
  | Expr_unary_op ->
      [
        "operator";
        "operandInputWireId";
        "expressionType";
        "valueDependencyWireIds";
        "outputExpressionWireId";
      ]
  | Expr_conditional ->
      [
        "conditionInputWireId";
        "thenInputWireId";
        "elseInputWireId";
        "expressionType";
        "valueDependencyWireIds";
        "outputExpressionWireId";
      ]
  | Expr_slice ->
      [
        "sourceExpressionInputWireId";
        "sliceOffset";
        "sliceWidth";
        "expressionType";
        "valueDependencyWireIds";
        "outputExpressionWireId";
      ]
  | Expr_bytes_concat ->
      [
        "componentExpressionInputWireIds";
        "componentTypes";
        "expressionType";
        "valueDependencyWireIds";
        "outputExpressionWireId";
      ]
  | Expr_binary_op ->
      [
        "operator";
        "leftInputWireId";
        "rightInputWireId";
        "expressionType";
        "valueDependencyWireIds";
        "outputExpressionWireId";
      ]
  | Expr_boolean_literal | Expr_bytes_literal | Expr_uint_literal ->
      [ "literalValue"; "expressionType"; "outputExpressionWireId" ]
  | Expr_pad_bytes_literal ->
      [
        "literalValue";
        "literalWidth";
        "expressionType";
        "outputExpressionWireId";
      ]
  | Wire_assign ->
      [
        "target";
        "targetType";
        "sourceExpressionInputWireId";
        "targetValueOutputWireId";
        "disclosure";
      ]
  | Wire_branch ->
      [ "conditionExpressionInputWireId"; "thenOperationIds"; "elseOperationIds" ]
  | Wire_return -> [ "returnExpressionInputWireId"; "returnType" ]
  | Wire_return_unit -> []
  | Wire_map_insert ->
      [
        "mapName";
        "mapValueType";
        "keyExpressionId";
        "keyExpressionInputWireId";
        "valueExpressionId";
        "valueExpressionInputWireId";
        "mapWriteOperation";
        "mapWriteSourceOperation";
        "mapWriteSemantics";
        "mapReadModifyWrite";
        "disclosure";
      ]
  | Wire_host_call ->
      [
        "compactTarget";
        "argumentExpressionInputWireIds";
        "returning";
        "returningValueOutputWireId";
      ]
  | Wire_reject -> [ "code"; "reason" ]
  | Wire_display -> [ "messageExpressionInputWireId" ]
  | Expr_map_lookup ->
      [
        "mapExpressionId";
        "mapType";
        "mapInputWireId";
        "keyExpressionId";
        "keyType";
        "keyInputWireId";
        "expressionType";
        "valueDependencyWireIds";
        "outputExpressionWireId";
      ]
  | Unsupported_opcode _ -> []

let payload_missing_fields instruction =
  match instruction.encoder_payload with
  | None -> required_payload_fields instruction.opcode
  | Some (`Assoc fields) ->
      required_payload_fields instruction.opcode
      |> List.filter (fun field -> not (List.mem_assoc field fields))
  | Some _ -> required_payload_fields instruction.opcode

let payload_ready instruction =
  instruction.payload_present && payload_missing_fields instruction = []

let payload_validation_json instruction =
  let required_fields = required_payload_fields instruction.opcode in
  let missing_fields = payload_missing_fields instruction in
  let digest, digest_algorithm =
    match instruction.encoder_payload with
    | None -> (`Null, `Null)
    | Some payload -> digest_json payload
  in
  `Assoc
    [
      ("format", `String "cabol-official-direct-emitter-payload-validation");
      ("version", `Int 1);
      ("payloadKind", `String (payload_kind instruction.opcode));
      ("payloadPresent", `Bool instruction.payload_present);
      ("typedPayloadReady", `Bool (payload_ready instruction));
      ("requiredPayloadFields", string_list_json required_fields);
      ("missingPayloadFields", string_list_json missing_fields);
      ("payloadDigest", digest);
      ("payloadDigestAlgorithm", digest_algorithm);
    ]

let official_emitter_payload_json instruction =
  let digest, digest_algorithm =
    match instruction.encoder_payload with
    | None -> (`Null, `Null)
    | Some payload -> digest_json payload
  in
  `Assoc
    [
      ("payloadKind", `String (payload_kind instruction.opcode));
      ("typedPayloadReady", `Bool (payload_ready instruction));
      ("payloadDigest", digest);
      ("payloadDigestAlgorithm", digest_algorithm);
      ("encoderPayload", opt_json instruction.encoder_payload);
    ]

let wire_of_yojson json =
  {
    wire_id =
      Option.value (assoc_string "wireId" json) ~default:"<missing-wire-id>";
    source_kind =
      source_kind_of_string
        (Option.value (assoc_string "sourceKind" json) ~default:"unknown");
    role = Option.map role_of_string (assoc_string "role" json);
    typ = assoc_string "type" json;
    usage = assoc_string "usage" json;
    value_name = assoc_string "valueName" json;
    source_name = assoc_string "sourceName" json;
    occurs_count = assoc_int "occursCount" json;
    vector_element_type = assoc_string "vectorElementType" json;
    expression_id = assoc_string "expressionId" json;
    constant_value = assoc "constantValue" json;
  }

let instruction_of_yojson json =
  let raw_opcode =
    Option.value (assoc_string "wireOpcode" json)
      ~default:"<missing-wire-opcode>"
  in
  let encoder_payload = assoc "encoderPayload" json in
  {
    instruction_id =
      Option.value (assoc_string "instructionId" json)
        ~default:"<missing-instruction-id>";
    operation_id = assoc_string "operationId" json;
    operation_kind = assoc_string "operationKind" json;
    phase = assoc_string "phase" json;
    opcode = opcode_of_string raw_opcode;
    raw_opcode;
    input_wire_ids = assoc_string_list "inputWireIds" json;
    output_wire_ids = assoc_string_list "outputWireIds" json;
    expression_id = assoc_string "expressionId" json;
    expression_kind = assoc_string "expressionKind" json;
    payload_present = encoder_payload <> None;
    encoder_payload;
    source_instruction_ref = assoc "sourceInstructionRef" json;
  }

let wire_ids (wires : wire list) =
  List.map (fun (wire : wire) -> wire.wire_id) wires

let missing_wire_ids (wires : wire list) (instructions : instruction list) =
  let known = Hashtbl.create 32 in
  List.iter (fun id -> Hashtbl.replace known id ()) (wire_ids wires);
  instructions
  |> List.concat_map (fun (instruction : instruction) ->
         instruction.input_wire_ids @ instruction.output_wire_ids)
  |> List.filter (fun id -> not (Hashtbl.mem known id))
  |> unique_strings

let missing_payload_instruction_ids instructions =
  instructions
  |> List.filter_map (fun (instruction : instruction) ->
         if instruction.payload_present then None
         else Some instruction.instruction_id)

let wire_id_known (wires : wire list) id =
  List.exists (fun (wire : wire) -> wire.wire_id = id) wires

let wire_by_id (wires : wire list) id =
  List.find_opt (fun (wire : wire) -> wire.wire_id = id) wires

let all_instruction_output_wire_ids (instructions : instruction list) =
  List.concat_map
    (fun (instruction : instruction) -> instruction.output_wire_ids)
    instructions

let instruction_matches_id (instruction : instruction) instruction_id =
  instruction.instruction_id = instruction_id
  ||
  match instruction.operation_id with
  | Some operation_id -> operation_id = instruction_id
  | None -> false

let instruction_by_id instructions instruction_id =
  List.find_opt
    (fun (instruction : instruction) ->
      instruction_matches_id instruction instruction_id)
    instructions

let instruction_outputs_for_ids instructions instruction_ids =
  instruction_ids
  |> List.filter_map (instruction_by_id instructions)
  |> List.concat_map (fun (instruction : instruction) ->
         instruction.output_wire_ids)

let instruction_outputs_wire instructions wire_id =
  instructions
  |> List.filter (fun (instruction : instruction) ->
         List.mem wire_id instruction.output_wire_ids)

let initially_bound_wire (wire : wire) =
  match wire.role with
  | Some
      ( Public_input | Public_argument | Constant | Ledger | Ledger_read
      | Linkage | Witness | Working ) ->
      true
  | Some (Ledger_write | Unknown_role _) | None -> false

let input_binding_issues (wires : wire list) (instructions : instruction list) =
  let bound = Hashtbl.create 32 in
  wires
  |> List.filter initially_bound_wire
  |> List.iter (fun (wire : wire) -> Hashtbl.replace bound wire.wire_id ());
  instructions
  |> List.concat_map (fun (instruction : instruction) ->
         let issues =
           instruction.input_wire_ids
           |> List.filter_map (fun id ->
                  match wire_by_id wires id with
                  | None -> None
                  | Some _ when Hashtbl.mem bound id -> None
                  | Some _ ->
                      Some
                        (issue ~wire_id:id
                           ~instruction_id:instruction.instruction_id
                           ~field:"instructions[].inputWireIds"
                           ~category:"malformed-typed-model"
                           "official-input-wire-unbound"))
         in
         List.iter
           (fun id ->
             if wire_id_known wires id then Hashtbl.replace bound id ())
           instruction.output_wire_ids;
         issues)

let branch_arm_ids instruction =
  match (instruction.opcode, instruction.encoder_payload) with
  | Wire_branch, Some payload ->
      Some
        ( assoc_string_list "thenOperationIds" payload,
          assoc_string_list "elseOperationIds" payload )
  | _ -> None

let output_count_for_wire instructions instruction_ids wire_id =
  instruction_outputs_for_ids instructions instruction_ids
  |> List.filter (( = ) wire_id)
  |> List.length

let branch_guarded_duplicate_output_wire instructions wire_id =
  let producers = instruction_outputs_wire instructions wire_id in
  List.exists
    (fun branch ->
      match branch_arm_ids branch with
      | None -> false
      | Some (then_ids, else_ids) ->
          let branch_ids = then_ids @ else_ids in
          let then_count =
            output_count_for_wire instructions then_ids wire_id
          in
          let else_count =
            output_count_for_wire instructions else_ids wire_id
          in
          then_count = 1
          && else_count = 1
          && List.length producers = 2
          && List.for_all
               (fun (instruction : instruction) ->
                 List.exists (instruction_matches_id instruction) branch_ids)
               producers)
    instructions

let boundary_wire_id circuit wire_id =
  List.exists
    (List.mem wire_id)
    [
      circuit.public_input_wire_ids;
      circuit.ledger_read_wire_ids;
      circuit.ledger_write_wire_ids;
      circuit.witness_callback_argument_wire_ids;
      circuit.witness_callback_return_wire_ids;
      circuit.witness_storage_wire_ids;
      circuit.return_wire_ids;
    ]

let sequential_assignment_target_for_wire instruction wire_id =
  match (instruction.opcode, instruction.encoder_payload) with
  | Wire_assign, Some payload ->
      let target_output = assoc_string "targetValueOutputWireId" payload in
      let value_outputs = assoc_string_list "valueOutputWireIds" payload in
      let disclosure = bool_field_or_false "disclosure" payload in
      let target = assoc_string "target" payload in
      let target_is_named =
        match target with
        | Some value -> string_is_nonempty value
        | None -> false
      in
      if
        instruction.output_wire_ids = [ wire_id ]
        && target_output = Some wire_id
        && (value_outputs = [] || value_outputs = [ wire_id ])
        && (not disclosure) && target_is_named
      then target
      else None
  | _ -> None

let sequential_internal_assignment_duplicate_output_wire circuit wire_id =
  if boundary_wire_id circuit wire_id then false
  else
    let producers = wire_producers circuit wire_id in
    match producers with
    | [] | [ _ ] -> false
    | _ ->
        let targets =
          producers
          |> List.filter_map (fun instruction ->
                 sequential_assignment_target_for_wire instruction wire_id)
        in
        (match targets with
        | first :: rest when List.length targets = List.length producers ->
            List.for_all (String.equal first) rest
        | _ -> false)

let boundary_wire_reference_issues ~field ~reason wires ids =
  ids
  |> List.filter_map (fun id ->
         if wire_id_known wires id then None
         else
           Some
             (issue ~wire_id:id ~field ~category:"malformed-typed-model"
                reason))

let public_input_role_issues wires ids =
  ids
  |> List.filter_map (fun id ->
         match wire_by_id wires id with
         | Some { role = Some (Public_input | Public_argument | Linkage); _ }
         | None ->
             None
         | Some wire ->
             Some
               (issue ~wire_id:id ~field:"publicInputWireIds"
                  ~expected:"public-input|public-argument|linkage"
                  ~observed:
                    (match wire.role with
                    | None -> "<missing-role>"
                    | Some role -> role_to_string role)
                  ~category:"malformed-typed-model"
                  "official-public-input-role-mismatch"))

let private_return_wire_issues wires ids =
  ids
  |> List.filter_map (fun id ->
         match wire_by_id wires id with
         | Some { role = Some Witness; _ } ->
             Some
               (issue ~wire_id:id ~field:"returnWireIds" ~expected:"public-return"
                  ~observed:"witness"
                  ~category:"malformed-typed-model"
                  "official-private-return-wire")
         | _ -> None)

let vector_element_type_from_type_text = function
  | Some typ when string_has_prefix ~prefix:"Vector<" typ ->
      let prefix_len = String.length "Vector<" in
      let typ_len = String.length typ in
      if typ_len > prefix_len && typ.[typ_len - 1] = '>' then
        let inner =
          String.sub typ prefix_len (typ_len - prefix_len - 1)
          |> String.trim
        in
        if inner = "" then None else Some inner
      else None
  | _ -> None

let vector_metadata_consistency_issues wires =
  wires
  |> List.filter_map (fun (wire : wire) ->
         match (vector_element_type_from_type_text wire.typ, wire.vector_element_type) with
         | Some type_element, Some metadata_element
           when not (String.equal type_element metadata_element) ->
             Some
               (issue ~wire_id:wire.wire_id ~field:"vectorElementType"
                  ~expected:type_element ~observed:metadata_element
                  ~category:"malformed-typed-model"
                  "official-vector-element-type-mismatch")
         | None, Some metadata_element when Option.is_some wire.typ ->
             Some
               (issue ~wire_id:wire.wire_id ~field:"vectorElementType"
                  ~expected:("Vector<" ^ metadata_element ^ ">")
                  ~observed:(Option.value wire.typ ~default:"<missing-type>")
                  ~category:"malformed-typed-model"
                  "official-vector-element-type-with-non-vector-type")
         | _ -> None)

let typed_payload_validation_issues (circuit : circuit) =
  circuit.instructions
  |> List.concat_map (fun (instruction : instruction) ->
         payload_missing_fields instruction
         |> List.map (fun field ->
                issue ~instruction_id:instruction.instruction_id
                  ~field:("encoderPayload." ^ field)
                  ~category:"malformed-typed-model"
                  "official-payload-field-missing"))

let typed_payload_validation_reasons circuit =
  typed_payload_validation_issues circuit
  |> List.map (fun (issue : validation_issue) -> issue.reason)
  |> unique_strings

let typed_model_validation_issues (circuit : circuit) =
  let duplicate_wire_issues =
    duplicate_strings (wire_ids circuit.wires)
    |> List.map (fun id ->
           issue ~wire_id:id ~field:"wires[].wireId"
             ~category:"malformed-typed-model" "official-duplicate-wire-id")
  in
  let duplicate_instruction_issues =
    duplicate_strings
      (List.map
         (fun (instruction : instruction) -> instruction.instruction_id)
         circuit.instructions)
    |> List.map (fun id ->
           issue ~instruction_id:id ~field:"instructions[].instructionId"
             ~category:"malformed-typed-model"
             "official-duplicate-instruction-id")
  in
  let duplicate_output_issues =
    duplicate_strings (all_instruction_output_wire_ids circuit.instructions)
    |> List.filter (fun id ->
           not
             (branch_guarded_duplicate_output_wire circuit.instructions id
             || sequential_internal_assignment_duplicate_output_wire circuit id))
    |> List.map (fun id ->
           issue ~wire_id:id ~field:"instructions[].outputWireIds"
             ~category:"malformed-typed-model"
             "official-duplicate-output-wire")
  in
  let unresolved_wire_issues =
    missing_wire_ids circuit.wires circuit.instructions
    |> List.map (fun id ->
           issue ~wire_id:id ~field:"instructions[].inputWireIds/outputWireIds"
             ~category:"malformed-typed-model"
             "official-wire-reference-unresolved")
  in
  let unbound_input_issues =
    input_binding_issues circuit.wires circuit.instructions
  in
  let missing_payload_issues =
    missing_payload_instruction_ids circuit.instructions
    |> List.map (fun id ->
           issue ~instruction_id:id ~field:"encoderPayload"
             ~category:"malformed-typed-model"
             "official-encoder-payload-missing")
  in
  let unknown_source_kind_issues =
    circuit.wires
    |> List.filter_map (fun wire ->
           match wire.source_kind with
           | Unknown_source_kind observed ->
               Some
                 (issue ~wire_id:wire.wire_id ~field:"sourceKind"
                    ~expected:"value|expression" ~observed
                    ~category:"malformed-typed-model"
                    "official-wire-source-kind-unknown")
           | Value | Expression -> None)
  in
  let unknown_role_issues =
    circuit.wires
    |> List.filter_map (fun wire ->
           match wire.role with
           | Some (Unknown_role observed) ->
               Some
                 (issue ~wire_id:wire.wire_id ~field:"role"
                    ~expected:
                      "public-input|public-argument|constant|working|ledger|ledger-read|ledger-write|linkage|witness"
                    ~observed ~category:"malformed-typed-model"
                    "official-wire-role-unknown")
           | Some
               ( Public_input | Public_argument | Constant | Working | Ledger
               | Ledger_read | Ledger_write | Linkage | Witness )
           | None ->
               None)
  in
  let unknown_opcode_issues =
    circuit.instructions
    |> List.filter_map (fun (instruction : instruction) ->
           match instruction.opcode with
           | Unsupported_opcode observed ->
               Some
                 (issue ~instruction_id:instruction.instruction_id
                    ~field:"wireOpcode" ~observed
                    ~category:"malformed-typed-model"
                    "official-wire-opcode-unknown")
           | _ -> None)
  in
  let missing_source_ref_issues =
    circuit.instructions
    |> List.filter_map (fun (instruction : instruction) ->
           match instruction.source_instruction_ref with
           | Some _ -> None
           | None ->
               Some
                 (issue ~instruction_id:instruction.instruction_id
                    ~field:"sourceInstructionRef"
                    ~category:"malformed-typed-model"
                    "official-source-instruction-ref-missing"))
  in
  duplicate_wire_issues @ duplicate_instruction_issues
  @ duplicate_output_issues @ unresolved_wire_issues @ unbound_input_issues
  @ missing_payload_issues
  @ unknown_source_kind_issues @ unknown_role_issues @ unknown_opcode_issues
  @ missing_source_ref_issues
  @ vector_metadata_consistency_issues circuit.wires
  @ boundary_wire_reference_issues ~field:"publicInputWireIds"
      ~reason:"official-public-input-wire-unresolved" circuit.wires
      circuit.public_input_wire_ids
  @ boundary_wire_reference_issues ~field:"ledgerReadWireIds"
      ~reason:"official-ledger-read-wire-unresolved" circuit.wires
      circuit.ledger_read_wire_ids
  @ boundary_wire_reference_issues ~field:"ledgerWriteWireIds"
      ~reason:"official-ledger-write-wire-unresolved" circuit.wires
      circuit.ledger_write_wire_ids
  @ boundary_wire_reference_issues ~field:"witnessCallbackArgumentWireIds"
      ~reason:"official-witness-callback-argument-wire-unresolved"
      circuit.wires circuit.witness_callback_argument_wire_ids
  @ boundary_wire_reference_issues ~field:"witnessCallbackReturnWireIds"
      ~reason:"official-witness-callback-return-wire-unresolved"
      circuit.wires circuit.witness_callback_return_wire_ids
  @ boundary_wire_reference_issues ~field:"witnessStorageWires"
      ~reason:"official-witness-storage-wire-unresolved" circuit.wires
      circuit.witness_storage_wire_ids
  @ boundary_wire_reference_issues ~field:"returnWireIds"
      ~reason:"official-return-wire-unresolved" circuit.wires
      circuit.return_wire_ids
  @ public_input_role_issues circuit.wires circuit.public_input_wire_ids
  @ private_return_wire_issues circuit.wires circuit.return_wire_ids

let typed_model_validation_reasons circuit =
  typed_model_validation_issues circuit
  |> List.map (fun (issue : validation_issue) -> issue.reason)
  |> unique_strings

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
  let partial_circuit =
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
      structural_blockers = [];
    }
  in
  let missing_wires = missing_wire_ids wires instructions in
  let missing_payloads = missing_payload_instruction_ids instructions in
  let non_payload_base =
    typed_model_validation_reasons partial_circuit
    @
    (if ready_for_raw_encoder row then [] else [ "encoder-input-not-ready" ])
    @ (if missing_wires = [] then []
       else [ "official-wire-reference-unresolved" ])
    @ (if missing_payloads = [] then []
       else [ "official-encoder-payload-missing" ])
    @ (if
         Option.value (assoc_string "returnType" row) ~default:"[]" <> "[]"
         && not (field_nonempty "returnWireIds" row)
       then [ "official-return-wire-missing" ]
       else [])
    @ opcode_blockers instructions
  in
  let payload_base =
    if non_payload_base = [] then
      typed_payload_validation_reasons partial_circuit
    else []
  in
  let base = non_payload_base @ payload_base in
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

let wire_to_yojson (wire : wire) =
  `Assoc
    [
      ("wireId", `String wire.wire_id);
      ("sourceKind", `String (source_kind_to_string wire.source_kind));
      ("role", opt_string_json (Option.map role_to_string wire.role));
      ("type", opt_string_json wire.typ);
      ("usage", opt_string_json wire.usage);
      ("valueName", opt_string_json wire.value_name);
      ("sourceName", opt_string_json wire.source_name);
      ( "occursCount",
        match wire.occurs_count with Some count -> `Int count | None -> `Null );
      ("vectorElementType", opt_string_json wire.vector_element_type);
      ("expressionId", opt_string_json wire.expression_id);
      ("constantValue", opt_json wire.constant_value);
    ]

let instruction_to_yojson (instruction : instruction) =
  `Assoc
    [
      ("instructionId", `String instruction.instruction_id);
      ("operationId", opt_string_json instruction.operation_id);
      ("operationKind", opt_string_json instruction.operation_kind);
      ("phase", opt_string_json instruction.phase);
      ("wireOpcode", `String (opcode_to_string instruction.opcode));
      ("rawWireOpcode", `String instruction.raw_opcode);
      ("inputWireIds", string_list_json instruction.input_wire_ids);
      ("outputWireIds", string_list_json instruction.output_wire_ids);
      ("expressionId", opt_string_json instruction.expression_id);
      ("expressionKind", opt_string_json instruction.expression_kind);
      ("encoderPayloadPresent", `Bool instruction.payload_present);
      ("payloadKind", `String (payload_kind instruction.opcode));
      ("typedPayloadReady", `Bool (payload_ready instruction));
      ( "typedPayloadValidation",
        payload_validation_json instruction );
      ( "officialEmitterPayload",
        official_emitter_payload_json instruction );
      ("sourceInstructionRef", opt_json instruction.source_instruction_ref);
      ( "officialScopeBlocker",
        match opcode_scope_blocker instruction.opcode with
        | None -> `Null
        | Some blocker -> `String blocker );
    ]

let circuit_official_blockers (circuit : circuit) =
  if circuit.structural_blockers = [] then [ official_format_unimplemented ]
  else circuit.structural_blockers

let circuit_validation_issues (circuit : circuit) =
  let base = typed_model_validation_issues circuit in
  let payload =
    if
      List.exists
        (( = ) "official-payload-field-missing")
        circuit.structural_blockers
    then typed_payload_validation_issues circuit
    else []
  in
  base @ payload

let circuit_validation_json (circuit : circuit) =
  let issues = circuit_validation_issues circuit in
  let name = circuit_name circuit in
  `Assoc
    [
      ("format", `String "cabol-official-direct-emitter-circuit-validation");
      ("version", `Int 1);
      ("phase", `String "official-emitter-validation");
      ("scope", `String "deterministic-boundary-circuit-v1");
      ("circuit", `String name);
      ("typedModelValid", `Bool (issues = []));
      ("scopeReady", `Bool (circuit.structural_blockers = []));
      ("officialTextEmissionImplemented", `Bool false);
      ("readyForOfficialTextEmission", `Bool false);
      ("issueCount", `Int (List.length issues));
      ( "issueReasons",
        string_list_json
          (issues
          |> List.map (fun (issue : validation_issue) -> issue.reason)
          |> unique_strings)
      );
      ("scopeBlockers", string_list_json circuit.structural_blockers);
      ( "officialEmissionBlockers",
        string_list_json (circuit_official_blockers circuit) );
      ( "issues",
        `List
          (List.map (validation_issue_to_yojson ~circuit:name) issues) );
    ]

let circuit_to_yojson (circuit : circuit) =
  let deterministic_boundary_candidate = circuit.structural_blockers = [] in
  `Assoc
    [
      ("sourceName", opt_string_json circuit.source_name);
      ("compactName", opt_string_json circuit.compact_name);
      ("returnType", opt_string_json circuit.return_type);
      ("officialScope", `String "deterministic-boundary-circuit-v1");
      ("typedModelReady", `Bool true);
      ("readyForRawEncoder", `Bool circuit.ready_for_raw_encoder);
      ( "deterministicBoundaryCandidate",
        `Bool deterministic_boundary_candidate );
      ("purePublicCandidate", `Bool deterministic_boundary_candidate);
      ("officialEmissionReady", `Bool false);
      ("officialEmitterValidation", circuit_validation_json circuit);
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
          (List.map
             (fun (instruction : instruction) -> instruction.instruction_id)
             circuit.instructions) );
      ( "typedInstructions",
        `List (List.map instruction_to_yojson circuit.instructions) );
    ]

let phase_scope_candidates circuits =
  List.filter (fun circuit -> circuit.structural_blockers = []) circuits

let scope_blocked circuits =
  List.filter (fun circuit -> circuit.structural_blockers <> []) circuits

let model_validation_issues model =
  model.circuits |> List.concat_map circuit_validation_issues

let model_validation_status model =
  let issues = model_validation_issues model in
  if model.circuits = [] then "no-official-emitter-circuits"
  else if issues <> [] then "blocked-by-malformed-typed-model"
  else if phase_scope_candidates model.circuits = [] then
    "blocked-by-official-scope"
  else "typed-model-valid-official-format-unimplemented"

let model_validation_json model =
  let issues = model_validation_issues model in
  let issue_reasons =
    issues |> List.map (fun (issue : validation_issue) -> issue.reason)
    |> unique_strings
  in
  let scope_blockers =
    model.circuits
    |> List.concat_map (fun circuit -> circuit.structural_blockers)
    |> unique_strings
  in
  `Assoc
    [
      ("format", `String "cabol-official-direct-emitter-validation");
      ("version", `Int 1);
      ("phase", `String "official-emitter-validation");
      ("scope", `String "deterministic-boundary-circuit-v1");
      ("status", `String (model_validation_status model));
      ("typedModelValid", `Bool (issues = []));
      ("officialScopeReady", `Bool (scope_blockers = []));
      ("officialTextEmissionImplemented", `Bool false);
      ("readyForOfficialTextEmission", `Bool false);
      ("validatedCircuitCount", `Int (List.length model.circuits));
      ("issueCount", `Int (List.length issues));
      ("issueReasons", string_list_json issue_reasons);
      ("scopeBlockers", string_list_json scope_blockers);
      ( "circuits",
        `List (List.map circuit_validation_json model.circuits) );
    ]

let model_status model =
  let validation_issues = model_validation_issues model in
  let candidates = phase_scope_candidates model.circuits in
  let blocked = scope_blocked model.circuits in
  match (model.circuits, candidates, blocked) with
  | [], _, _ -> "no-official-emitter-circuits"
  | _, _, _ when validation_issues <> [] -> "blocked-by-malformed-typed-model"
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

let to_yojson_from_encoder_input
    ?(source_encoder_input = "contract.direct-zkir-encoder-input.json")
    encoder_input =
  let model = model_of_encoder_input ~source_encoder_input encoder_input in
  let candidates = phase_scope_candidates model.circuits in
  let blocked = scope_blocked model.circuits in
  let validation = model_validation_json model in
  `Assoc
    [
      ("format", `String "cabol-direct-zkir-official-emitter");
      ("version", `Int 1);
      ("target", `String "MIDNIGHT-ZKIR-V1");
      ("status", `String (model_status model));
      ("artifactKind", `String "cabol-official-direct-emitter-model");
      ("officialScope", `String "deterministic-boundary-circuit-v1");
      ("officialZkir", `Bool false);
      ("rawZkirEmitted", `Bool false);
      ("officialEmitterAvailable", `Bool false);
      ("typedModelBuilt", `Bool (model.circuits <> []));
      ("officialEmissionReady", `Bool false);
      ("officialEmitterValidationStatus", field_or_null "status" validation);
      ("officialEmitterValidation", validation);
      ( "officialEmissionBlockers",
        string_list_json (model_blocking_reasons model) );
      ("sourceEncoderInput", `String model.source_encoder_input);
      ("contract", opt_string_json model.contract);
      ("typedCircuitCount", `Int (List.length model.circuits));
      ( "deterministicBoundaryCandidateCircuitCount",
        `Int (List.length candidates) );
      ( "deterministicBoundaryCandidateCircuits",
        string_list_json (List.map circuit_name candidates) );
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

let to_yojson ?source_encoder_input ir =
  let encoder_input = Direct_zkir_encoder_input.to_yojson ir in
  to_yojson_from_encoder_input ?source_encoder_input encoder_input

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
      ( "officialEmitterValidationStatus",
        field_or_null "officialEmitterValidationStatus" emitter );
      ( "officialEmitterValidation",
        field_or_null "officialEmitterValidation" emitter );
      ("typedCircuitCount", field_or_null "typedCircuitCount" emitter);
      ( "deterministicBoundaryCandidateCircuitCount",
        field_or_null "deterministicBoundaryCandidateCircuitCount" emitter );
      ( "deterministicBoundaryCandidateCircuits",
        field_or_null "deterministicBoundaryCandidateCircuits" emitter );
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

let wire_map_row ~circuit_name row_index (wire : wire) =
  `Assoc
    [
      ("row", `Int row_index);
      ("kind", `String "typed-wire");
      ("circuit", `String circuit_name);
      ("wireId", `String wire.wire_id);
      ("sourceKind", `String (source_kind_to_string wire.source_kind));
      ("role", opt_string_json (Option.map role_to_string wire.role));
      ("type", opt_string_json wire.typ);
      ("usage", opt_string_json wire.usage);
      ("valueName", opt_string_json wire.value_name);
      ("sourceName", opt_string_json wire.source_name);
      ("expressionId", opt_string_json wire.expression_id);
    ]

let instruction_map_row ~circuit_name row_index (instruction : instruction) =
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

let circuit_map_rows row_start (circuit : circuit) =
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
        ( "deterministicBoundaryCandidate",
          `Bool (circuit.structural_blockers = []) );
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

type official_text_wire_node = {
  ast_wire_index : int;
  ast_wire_id : string;
  ast_wire_type : string option;
  ast_wire_role : string;
  ast_wire_source : string;
}

type official_text_instruction_node = {
  ast_instruction_index : int;
  ast_instruction_id : string;
  ast_wire_opcode : opcode;
  ast_payload_kind : string;
  ast_input_wire_ids : string list;
  ast_output_wire_ids : string list;
  ast_payload_digest : string option;
  ast_source_instruction_ref : Yojson.Safe.t option;
  ast_official_emitter_payload : Yojson.Safe.t;
}

type official_text_circuit_ast = {
  ast_contract : string;
  ast_circuit : string;
  ast_return_type : string option;
  ast_wires : official_text_wire_node list;
  ast_instructions : official_text_instruction_node list;
}

let official_text_candidate_path compact_name =
  Printf.sprintf "direct-zkir/official-text/%s.zkir.candidate" compact_name

let official_text_candidate_map_path compact_name =
  official_text_candidate_path compact_name ^ ".map.json"

let bracketed values = "[" ^ String.concat ", " values ^ "]"

let role_label = function
  | None -> "expression"
  | Some role -> role_to_string role

let wire_source_label (wire : wire) =
  match (wire.value_name, wire.expression_id, wire.source_name) with
  | Some value_name, _, _ -> value_name
  | None, Some expression_id, _ -> expression_id
  | None, None, Some source_name -> source_name
  | None, None, None -> "<anonymous>"

let payload_digest_string (instruction : instruction) =
  match official_emitter_payload_json instruction with
  | `Assoc fields -> (
      match List.assoc_opt "payloadDigest" fields with
      | Some (`String value) -> Some value
      | _ -> None)
  | _ -> None

let official_text_wire_node index (wire : wire) =
  {
    ast_wire_index = index;
    ast_wire_id = wire.wire_id;
    ast_wire_type = wire.typ;
    ast_wire_role = role_label wire.role;
    ast_wire_source = wire_source_label wire;
  }

let official_text_instruction_node index (instruction : instruction) =
  {
    ast_instruction_index = index;
    ast_instruction_id = instruction.instruction_id;
    ast_wire_opcode = instruction.opcode;
    ast_payload_kind = payload_kind instruction.opcode;
    ast_input_wire_ids = instruction.input_wire_ids;
    ast_output_wire_ids = instruction.output_wire_ids;
    ast_payload_digest = payload_digest_string instruction;
    ast_source_instruction_ref = instruction.source_instruction_ref;
    ast_official_emitter_payload = official_emitter_payload_json instruction;
  }

let official_text_circuit_ast ~contract circuit =
  {
    ast_contract = contract;
    ast_circuit = circuit_name circuit;
    ast_return_type = circuit.return_type;
    ast_wires =
      List.mapi
        (fun index wire -> official_text_wire_node (index + 1) wire)
        circuit.wires;
    ast_instructions =
      List.mapi
        (fun index instruction ->
          official_text_instruction_node (index + 1) instruction)
        circuit.instructions;
  }

let official_text_ast_line_count ast =
  7 + List.length ast.ast_wires + List.length ast.ast_instructions + 1

let official_text_wire_node_json node =
  `Assoc
    [
      ("index", `Int node.ast_wire_index);
      ("wireId", `String node.ast_wire_id);
      ("type", opt_string_json node.ast_wire_type);
      ("role", `String node.ast_wire_role);
      ("source", `String node.ast_wire_source);
    ]

let official_text_instruction_node_json node =
  `Assoc
    [
      ("index", `Int node.ast_instruction_index);
      ("instructionId", `String node.ast_instruction_id);
      ("wireOpcode", `String (opcode_to_string node.ast_wire_opcode));
      ("payloadKind", `String node.ast_payload_kind);
      ("inputWireIds", string_list_json node.ast_input_wire_ids);
      ("outputWireIds", string_list_json node.ast_output_wire_ids);
      ("payloadDigest", opt_string_json node.ast_payload_digest);
      ("sourceInstructionRef", opt_json node.ast_source_instruction_ref);
      ("officialEmitterPayload", node.ast_official_emitter_payload);
    ]

let official_text_ast_json ast =
  `Assoc
    [
      ("format", `String "cabol-official-direct-zkir-text-ast");
      ("version", `Int 1);
      ("target", `String "MIDNIGHT-ZKIR-V1");
      ("artifactKind", `String "cabol-official-direct-text-ast");
      ("officialZkir", `Bool false);
      ("rawZkirEmitted", `Bool false);
      ("officialFormatFinalized", `Bool false);
      ("contract", `String ast.ast_contract);
      ("circuit", `String ast.ast_circuit);
      ("returnType", opt_string_json ast.ast_return_type);
      ("deterministicTraversal", `Bool true);
      ("lineCount", `Int (official_text_ast_line_count ast));
      ("wireCount", `Int (List.length ast.ast_wires));
      ("instructionCount", `Int (List.length ast.ast_instructions));
      ( "astWireOrder",
        string_list_json
          (List.map (fun node -> node.ast_wire_id) ast.ast_wires) );
      ( "astInstructionOrder",
        string_list_json
          (List.map
             (fun node -> node.ast_instruction_id)
             ast.ast_instructions) );
      ( "wires",
        `List (List.map official_text_wire_node_json ast.ast_wires) );
      ( "instructions",
        `List
          (List.map official_text_instruction_node_json ast.ast_instructions)
      );
    ]

let official_text_wire_line node =
  let typ = Option.value node.ast_wire_type ~default:"<unknown-type>" in
  Printf.sprintf "  wire %04d %s : %s role=%s source=%s"
    node.ast_wire_index node.ast_wire_id typ node.ast_wire_role
    node.ast_wire_source

let official_text_instruction_line node =
  let payload_digest =
    Option.value node.ast_payload_digest ~default:"<missing>"
  in
  Printf.sprintf
    "  instr %04d %s id=%s opcode=%s in=%s out=%s payload-digest=%s"
    node.ast_instruction_index node.ast_payload_kind node.ast_instruction_id
    (opcode_to_string node.ast_wire_opcode)
    (bracketed node.ast_input_wire_ids)
    (bracketed node.ast_output_wire_ids)
    payload_digest

let supported_official_text_opcodes =
  [
    Wire_assign;
    Wire_branch;
    Wire_return;
    Wire_return_unit;
    Wire_map_insert;
    Wire_host_call;
    Wire_reject;
    Wire_display;
    Expr_reference;
    Expr_persistent_hash;
    Expr_map_lookup;
    Expr_length_property;
    Expr_includes_call;
    Expr_index_access;
    Expr_function_call;
    Expr_data_constr_call;
    Expr_unary_op;
    Expr_conditional;
    Expr_slice;
    Expr_bytes_concat;
    Expr_binary_op;
    Expr_boolean_literal;
    Expr_bytes_literal;
    Expr_pad_bytes_literal;
    Expr_uint_literal;
  ]

let supported_official_text_opcode opcode =
  List.exists (( = ) opcode) supported_official_text_opcodes

let supported_official_text_opcode_rows () =
  `List
    (List.map
       (fun opcode ->
         `Assoc
           [
             ("wireOpcode", `String (opcode_to_string opcode));
             ("payloadKind", `String (payload_kind opcode));
           ])
       supported_official_text_opcodes)

let unsupported_official_text_opcode_rows circuit =
  circuit.instructions
  |> List.filter_map (fun (instruction : instruction) ->
         if supported_official_text_opcode instruction.opcode then None
         else
           Some
             (`Assoc
               [
                 ("instructionId", `String instruction.instruction_id);
                 ("wireOpcode", `String (opcode_to_string instruction.opcode));
                 ("payloadKind", `String (payload_kind instruction.opcode));
               ]))

let official_text_payloads_ready circuit =
  List.for_all payload_ready circuit.instructions

let official_text_candidate_text ast =
  let return_type = Option.value ast.ast_return_type ~default:"[]" in
  let header =
    [
      "; cabol-official-direct-zkir-text-candidate v1";
      "; official-zkir=false";
      "; raw-zkir-emitted=false";
      "; official-format-finalized=false";
      "; source-official-emitter=contract.direct-zkir-official-emitter.json";
      "contract " ^ ast.ast_contract;
      Printf.sprintf "circuit %s returns %s {" ast.ast_circuit return_type;
    ]
  in
  let wire_lines = List.map official_text_wire_line ast.ast_wires in
  let instruction_lines =
    List.map official_text_instruction_line ast.ast_instructions
  in
  String.concat "\n" (header @ wire_lines @ instruction_lines @ [ "}" ]) ^ "\n"

let official_text_candidate_validation_json circuit ast text =
  let unsupported_opcodes = unsupported_official_text_opcode_rows circuit in
  let typed_model_valid = circuit_validation_issues circuit = [] in
  let scope_ready = circuit.structural_blockers = [] in
  let payloads_ready = official_text_payloads_ready circuit in
  let ast_built = Option.is_some ast in
  let text_nonempty = text <> "" in
  let ready =
    typed_model_valid && scope_ready && payloads_ready && ast_built
    && unsupported_opcodes = [] && text_nonempty
  in
  `Assoc
    [
      ("validatorGated", `Bool true);
      ("typedModelValid", `Bool typed_model_valid);
      ("officialScopeReady", `Bool scope_ready);
      ("typedPayloadsReady", `Bool payloads_ready);
      ("officialTextAstBuilt", `Bool ast_built);
      ( "officialTextAstFormat",
        if ast_built then
          `String "cabol-official-direct-zkir-text-ast"
        else `Null );
      ("deterministicAstTraversal", `Bool ast_built);
      ("supportedOfficialTextOpcodes", `Bool (unsupported_opcodes = []));
      ("officialTextCandidateNonEmpty", `Bool text_nonempty);
      ("officialFormatFinalized", `Bool false);
      ("readyForOfficialTextCandidate", `Bool ready);
      ("readyForOfficialZkir", `Bool false);
      ("unsupportedOfficialTextOpcodes", `List unsupported_opcodes);
      ("scopeBlockers", string_list_json circuit.structural_blockers);
    ]

let official_text_candidate_line_mappings ast =
  let compact_name = ast.ast_circuit in
  let header_rows =
    [
      `Assoc [ ("line", `Int 1); ("kind", `String "header") ];
      `Assoc [ ("line", `Int 2); ("kind", `String "official-status") ];
      `Assoc [ ("line", `Int 3); ("kind", `String "raw-status") ];
      `Assoc [ ("line", `Int 4); ("kind", `String "format-status") ];
      `Assoc [ ("line", `Int 5); ("kind", `String "source-official-emitter") ];
      `Assoc
        [
          ("line", `Int 6);
          ("kind", `String "contract");
        ];
      `Assoc
        [
          ("line", `Int 7);
          ("kind", `String "circuit");
          ("circuit", `String compact_name);
          ("returnType", opt_string_json ast.ast_return_type);
        ];
    ]
  in
  let wire_start = 8 in
  let wire_rows =
    ast.ast_wires
    |> List.mapi (fun index node ->
           `Assoc
             [
               ("line", `Int (wire_start + index));
               ("kind", `String "wire");
               ("circuit", `String compact_name);
               ("wireId", `String node.ast_wire_id);
               ("role", `String node.ast_wire_role);
               ("type", opt_string_json node.ast_wire_type);
               ("astWireIndex", `Int node.ast_wire_index);
             ])
  in
  let instruction_start = wire_start + List.length ast.ast_wires in
  let instruction_rows =
    ast.ast_instructions
    |> List.mapi (fun index node ->
           `Assoc
             [
               ("line", `Int (instruction_start + index));
               ("kind", `String "instruction");
               ("circuit", `String compact_name);
               ("instructionId", `String node.ast_instruction_id);
               ("wireOpcode", `String (opcode_to_string node.ast_wire_opcode));
               ("payloadKind", `String node.ast_payload_kind);
               ("inputWireIds", string_list_json node.ast_input_wire_ids);
               ("outputWireIds", string_list_json node.ast_output_wire_ids);
               ("astInstructionIndex", `Int node.ast_instruction_index);
               ( "sourceInstructionRef",
                 opt_json node.ast_source_instruction_ref );
               ("officialEmitterPayload", node.ast_official_emitter_payload);
             ])
  in
  let close_row =
    `Assoc
      [
        ("line", `Int (instruction_start + List.length ast.ast_instructions));
        ("kind", `String "circuit-close");
        ("circuit", `String compact_name);
      ]
  in
  header_rows @ wire_rows @ instruction_rows @ [ close_row ]

let official_text_candidate_map_json ~source_official_emitter ast ast_digest =
  let compact_name = ast.ast_circuit in
  let path = official_text_candidate_path compact_name in
  let map_path = official_text_candidate_map_path compact_name in
  `Assoc
    [
      ("format", `String "cabol-official-direct-zkir-text-candidate-map");
      ("version", `Int 1);
      ("target", `String "MIDNIGHT-ZKIR-V1");
      ( "artifactKind",
        `String "cabol-official-direct-text-candidate-map" );
      ("officialZkir", `Bool false);
      ("rawZkirEmitted", `Bool false);
      ("officialFormatFinalized", `Bool false);
      ("contract", `String ast.ast_contract);
      ("circuit", `String compact_name);
      ("sourceOfficialEmitter", `String source_official_emitter);
      ("sourceOfficialTextAstFormat", `String "cabol-official-direct-zkir-text-ast");
      ("officialTextAstDigest", ast_digest);
      ("lineCount", `Int (official_text_ast_line_count ast));
      ("officialTextCandidatePath", `String path);
      ("officialTextCandidateMapPath", `String map_path);
      ("lineMappings", `List (official_text_candidate_line_mappings ast));
    ]

let official_ir_source_candidate_path ?ir_major compact_name =
  let ir_major =
    match ir_major with
    | Some (2 | 3 as major) -> major
    | Some _ -> invalid_arg "Unsupported ZKIR IR major (want 2 or 3)"
    | None -> ir_major_version_from_env ()
  in
  if ir_major = 3 then
    Printf.sprintf "direct-zkir/official-text/%s.ir-source-v3.zkir" compact_name
  else
    Printf.sprintf "direct-zkir/official-text/%s.ir-source-v2.zkir" compact_name

let official_ir_source_candidate_map_path ?ir_major compact_name =
  official_ir_source_candidate_path ?ir_major compact_name ^ ".map.json"

let string_has_suffix ~suffix value =
  let suffix_len = String.length suffix in
  let value_len = String.length value in
  value_len >= suffix_len
  && String.sub value (value_len - suffix_len) suffix_len = suffix

let top_level_comma text =
  let len = String.length text in
  let rec loop index depth =
    if index >= len then None
    else
      match text.[index] with
      | '<' -> loop (index + 1) (depth + 1)
      | '>' -> loop (index + 1) (max 0 (depth - 1))
      | ',' when depth = 0 -> Some index
      | _ -> loop (index + 1) depth
  in
  loop 0 0

let map_type_parts = function
  | Some typ
    when string_has_prefix ~prefix:"Map<" typ && string_has_suffix ~suffix:">" typ
    -> (
      let prefix_len = String.length "Map<" in
      let inner = String.sub typ prefix_len (String.length typ - prefix_len - 1) in
      match top_level_comma inner with
      | None -> None
      | Some comma ->
          let key_type = String.sub inner 0 comma |> String.trim in
          let value_type =
            String.sub inner (comma + 1) (String.length inner - comma - 1)
            |> String.trim
          in
          if key_type = "" || value_type = "" then None
          else Some (key_type, value_type))
  | _ -> None

let map_shaped_type typ = Option.is_some (map_type_parts typ)

let parse_int_opt text =
  try Some (int_of_string (String.trim text)) with Failure _ -> None

let bytes_width_of_type = function
  | Some typ when string_has_prefix ~prefix:"Bytes<" typ
                  && string_has_suffix ~suffix:">" typ -> (
      let prefix_len = String.length "Bytes<" in
      let width_text =
        String.sub typ prefix_len (String.length typ - prefix_len - 1)
      in
      match parse_int_opt width_text with
      | Some width when width > 0 -> Some width
      | _ -> None)
  | _ -> None

let bytes_width_of_type_allow_empty = function
  | Some typ when string_has_prefix ~prefix:"Bytes<" typ
                  && string_has_suffix ~suffix:">" typ -> (
      let prefix_len = String.length "Bytes<" in
      let width_text =
        String.sub typ prefix_len (String.length typ - prefix_len - 1)
      in
      match parse_int_opt width_text with
      | Some width when width >= 0 -> Some width
      | _ -> None)
  | _ -> None

let uint_bits_of_type = function
  | Some typ when string_has_prefix ~prefix:"Uint<" typ
                  && string_has_suffix ~suffix:">" typ -> (
      let prefix_len = String.length "Uint<" in
      let bits_text =
        String.sub typ prefix_len (String.length typ - prefix_len - 1)
      in
      match parse_int_opt bits_text with
      | Some bits when bits > 0 && bits mod 8 = 0 -> Some bits
      | _ -> None)
  | _ -> None

let vector_element_type = vector_element_type_from_type_text

let rec repeat_value count value =
  if count <= 0 then [] else value :: repeat_value (count - 1) value

let single_byte_field_widths count = repeat_value count 1

let rec repeat_list count values =
  if count <= 0 then [] else values @ repeat_list (count - 1) values

let field_byte_widths_for_bytes width =
  if width <= 0 then Error "official-irsource-byte-width-invalid"
  else if width <= 31 then Ok [ width ]
  else
    let full_chunks = width / 31 in
    let remainder = width mod 31 in
    Ok
      ((if remainder = 0 then [] else [ remainder ])
      @ repeat_value full_chunks 31)

let field_byte_widths_for_type typ =
  match bytes_width_of_type typ with
  | Some width -> field_byte_widths_for_bytes width
  | None -> (
      match uint_bits_of_type typ with
      | Some bits -> Ok [ bits / 8 ]
      | None -> (
          match typ with
          | Some "Boolean" -> Ok [ 1 ]
          | _ -> Error "official-irsource-type-unsupported"))

(* Field identity covers the native checked-copy path for both
   COMPUTATIONAL-X and general scalar USAGE DATA (Field) wires.
   Constructor extraction, arithmetic/ordering on DATA, and cross-type
   boundaries stay fail-closed via the native-receiver gates below. *)
let native_field_identity_byte_widths = [ 32 ]

let data_identity_semantics_blocker =
  "official-irsource-data-identity-semantics-not-lowered"

let data_boundary_semantics_blocker =
  "official-irsource-data-boundary-semantics-not-lowered"

let field_byte_widths_for_identity_type = function
  | Some "Field" -> Ok native_field_identity_byte_widths
  | typ -> field_byte_widths_for_type typ

let field_byte_widths_for_conditional_type = function
  | Some "Field" -> Ok native_field_identity_byte_widths
  | typ -> field_byte_widths_for_type typ

let scalarized_vector_element_field_byte_widths = function
  | "Field" -> Ok native_field_identity_byte_widths
  | element_type -> field_byte_widths_for_type (Some element_type)

let vector_field_byte_widths ~element_type ~count =
  if count <= 0 then Error "official-irsource-vector-length-invalid"
  else
    match scalarized_vector_element_field_byte_widths element_type with
    | Error _ -> Error "official-irsource-vector-element-type-unsupported"
    | Ok element_widths -> Ok (repeat_list count element_widths)

let wire_vector_element_type (wire : wire) =
  match wire.vector_element_type with
  | Some _ as typ -> typ
  | None -> vector_element_type wire.typ

let native_field_vector_wire (wire : wire) =
  wire_vector_element_type wire = Some "Field"
  && wire.usage = Some "COMPUTATIONAL-X"

let wire_vector_field_byte_widths (wire : wire) =
  match (wire_vector_element_type wire, wire.occurs_count) with
  | None, _ -> Error "official-irsource-vector-element-type-missing"
  | _, None -> Error "official-irsource-vector-length-missing"
  | Some "Field", Some _ when not (native_field_vector_wire wire) ->
      Error "official-irsource-vector-element-type-unsupported"
  | Some element_type, Some count ->
      vector_field_byte_widths ~element_type ~count

let rec field_bit_widths_for_wire_type typ widths =
  match vector_element_type typ with
  | Some element_type -> (
      match scalarized_vector_element_field_byte_widths element_type with
      | Ok element_widths when element_widths <> [] ->
          let element_field_count = List.length element_widths in
          if List.length widths mod element_field_count = 0 then
            let count = List.length widths / element_field_count in
            let expected_widths = repeat_list count element_widths in
            if widths = expected_widths then
              repeat_list count
                (field_bit_widths_for_wire_type (Some element_type)
                   element_widths)
            else List.map (( * ) 8) widths
          else List.map (( * ) 8) widths
      | _ -> List.map (( * ) 8) widths)
  | None -> (
      match uint_bits_of_type typ with
      | Some bits -> [ bits ]
      | None -> (
          match typ with Some "Boolean" -> [ 1 ] | _ -> List.map (( * ) 8) widths))

let field_bit_widths_for_wire (wire : wire) widths =
  match (wire_vector_element_type wire, wire.occurs_count) with
  | Some element_type, Some count -> (
      match scalarized_vector_element_field_byte_widths element_type with
      | Ok element_widths when element_widths <> [] ->
          let expected_widths = repeat_list count element_widths in
          if widths = expected_widths then
            repeat_list count
              (field_bit_widths_for_wire_type (Some element_type) element_widths)
          else field_bit_widths_for_wire_type wire.typ widths
      | _ -> field_bit_widths_for_wire_type wire.typ widths)
  | _ -> field_bit_widths_for_wire_type wire.typ widths

let json_int_list values = `List (List.map (fun value -> `Int value) values)

let json_string_value name json =
  match assoc name json with Some (`String value) -> Some value | _ -> None

let json_bool_value name json =
  match assoc name json with Some (`Bool value) -> Some value | _ -> None

let json_int_value name json =
  match assoc name json with
  | Some (`Int value) -> Some value
  | Some (`Intlit value) -> parse_int_opt value
  | _ -> None

let reference_input_output_wire_ids instruction =
  match (instruction.opcode, instruction.encoder_payload) with
  | Expr_reference, Some payload -> (
      match
        ( json_string_value "sourceValueWireId" payload,
          json_string_value "outputExpressionWireId" payload )
      with
      | Some source_wire_id, Some output_wire_id ->
          Some (source_wire_id, output_wire_id)
      | _ -> None)
  | _ -> None

let equivalent_reference_wire_ids circuit seed_wire_id =
  let rec loop seen frontier =
    match frontier with
    | [] -> seen
    | wire_id :: rest ->
        if List.mem wire_id seen then loop seen rest
        else
          let next =
            circuit.instructions
            |> List.filter_map reference_input_output_wire_ids
            |> List.filter_map (fun (source_wire_id, output_wire_id) ->
                   if String.equal wire_id source_wire_id then Some output_wire_id
                   else if String.equal wire_id output_wire_id then Some source_wire_id
                   else None)
          in
          loop (wire_id :: seen) (rest @ next)
  in
  loop [] [ seed_wire_id ] |> unique_strings

let length_property_static_vector_receiver instruction receiver_wire_id =
  match (instruction.opcode, instruction.encoder_payload) with
  | Expr_length_property, Some payload ->
      let payload_receiver =
        match json_string_value "receiverInputWireId" payload with
        | Some id -> id
        | None -> (
            match instruction.input_wire_ids with
            | [ id ] -> id
            | _ -> "")
      in
      String.equal payload_receiver receiver_wire_id
      && Option.is_some
           (vector_element_type (json_string_value "receiverType" payload))
      &&
      (match json_int_value "receiverVectorLength" payload with
      | Some count -> count >= 0
      | None -> false)
  | _ -> false

let length_property_static_fixed_bytes_receiver instruction receiver_wire_id =
  match (instruction.opcode, instruction.encoder_payload) with
  | Expr_length_property, Some payload ->
      let payload_receiver =
        match json_string_value "receiverInputWireId" payload with
        | Some id -> id
        | None -> (
            match instruction.input_wire_ids with
            | [ id ] -> id
            | _ -> "")
      in
      String.equal payload_receiver receiver_wire_id
      &&
      (match
         ( json_string_value "property" payload,
           json_string_value "receiverType" payload )
       with
      | Some "length", Some receiver_type ->
          Option.is_some (bytes_width_of_type (Some receiver_type))
      | _ -> false)
  | _ -> false

let vector_typed_wire circuit wire_id =
  match wire_by_id_tables (dependency_tables circuit) wire_id with
  | Some wire -> Option.is_some (wire_vector_element_type wire)
  | None -> false

let wire_consumers circuit wire_id =
  Hashtbl.find_opt (dependency_tables circuit).consumers_by_wire wire_id
  |> Option.value ~default:[]

let includes_call_static_vector_receiver instruction receiver_wire_id =
  match (instruction.opcode, instruction.encoder_payload) with
  | Expr_includes_call, Some payload ->
      let payload_receiver =
        match json_string_value "receiverInputWireId" payload with
        | Some id -> id
        | None -> (
            match instruction.input_wire_ids with
            | id :: _ -> id
            | _ -> "")
      in
      String.equal payload_receiver receiver_wire_id
      && Option.is_some
           (vector_element_type (json_string_value "receiverType" payload))
  | _ -> false

let index_access_static_vector_receiver instruction receiver_wire_id =
  match (instruction.opcode, instruction.encoder_payload) with
  | Expr_index_access, Some payload ->
      let payload_receiver =
        match json_string_value "receiverInputWireId" payload with
        | Some id -> id
        | None -> (
            match instruction.input_wire_ids with
            | id :: _ -> id
            | _ -> "")
      in
      String.equal payload_receiver receiver_wire_id
      && Option.is_some
           (vector_element_type (json_string_value "receiverType" payload))
  | _ -> false

let vector_wire_static_length_receiver circuit wire_id =
  vector_typed_wire circuit wire_id
  &&
  match wire_consumers circuit wire_id with
  | [] -> false
  | consumers ->
      List.for_all
        (fun instruction ->
          length_property_static_vector_receiver instruction wire_id)
        consumers

let vector_wire_supported_collection_receiver circuit wire_id =
  vector_typed_wire circuit wire_id
  &&
  match wire_consumers circuit wire_id with
  | [] -> false
  | consumers ->
      List.exists
        (fun instruction ->
          includes_call_static_vector_receiver instruction wire_id
          || index_access_static_vector_receiver instruction wire_id)
        consumers
      &&
      List.for_all
        (fun instruction ->
          length_property_static_vector_receiver instruction wire_id
          || includes_call_static_vector_receiver instruction wire_id
          || index_access_static_vector_receiver instruction wire_id)
        consumers

let reference_source_and_output instruction =
  match (instruction.opcode, instruction.encoder_payload) with
  | Expr_reference, Some payload ->
      let source_wire_id =
        match json_string_value "sourceValueWireId" payload with
        | Some id -> Some id
        | None -> List.nth_opt instruction.input_wire_ids 0
      in
      let output_wire_id =
        match json_string_value "outputExpressionWireId" payload with
        | Some id -> Some id
        | None -> List.nth_opt instruction.output_wire_ids 0
      in
      Some (source_wire_id, output_wire_id)
  | _ -> None

let vector_reference_static_length_only circuit instruction =
  match reference_source_and_output instruction with
  | Some (Some source_wire_id, Some output_wire_id) ->
      vector_typed_wire circuit source_wire_id
      && vector_typed_wire circuit output_wire_id
      && vector_wire_static_length_receiver circuit output_wire_id
  | _ -> false

let vector_reference_supported_collection_only circuit instruction =
  match reference_source_and_output instruction with
  | Some (Some source_wire_id, Some output_wire_id) ->
      vector_typed_wire circuit source_wire_id
      && vector_wire_supported_collection_receiver circuit output_wire_id
  | _ -> false

let assignment_bookkeeping_dependency instruction wire_id =
  match (instruction.opcode, instruction.encoder_payload) with
  | Wire_assign, Some payload -> (
      match json_string_value "sourceExpressionInputWireId" payload with
      | Some source_wire_id -> not (String.equal source_wire_id wire_id)
      | None -> false)
  | _ -> false

let branch_bookkeeping_dependency instruction wire_id =
  match (instruction.opcode, instruction.encoder_payload) with
  | Wire_branch, Some payload -> (
      match json_string_value "conditionExpressionInputWireId" payload with
      | Some condition_wire_id -> not (String.equal condition_wire_id wire_id)
      | None -> false)
  | _ -> false

let return_bookkeeping_dependency instruction wire_id =
  match (instruction.opcode, instruction.encoder_payload) with
  | Wire_return, Some payload -> (
      match json_string_value "returnExpressionInputWireId" payload with
      | Some return_wire_id -> not (String.equal return_wire_id wire_id)
      | None -> false)
  | _ -> false

let branch_return_source_wire = function
  | { opcode = Wire_return; encoder_payload = Some payload; _ } ->
      json_string_value "returnExpressionInputWireId" payload
  | _ -> None

(* General scalar DATA (Field) lowering: a direct return only counts as a
   native Field receiver when the declared return type is itself Field.
   Cross-type returns (Field wire returned as Uint/Bool) stay fail-closed:
   the wire is not native, so proof-input allocation blocks and the
   DATA boundary blocker is preserved. *)
let wire_return_declared_field_type instruction =
  match instruction.encoder_payload with
  | Some payload -> json_string_value "returnType" payload = Some "Field"
  | None -> false

let identity_type_argument name =
  let prefix = "identity<" in
  let prefix_len = String.length prefix in
  if
    String.length name > prefix_len
    && String.sub name 0 prefix_len = prefix
    && name.[String.length name - 1] = '>'
  then
    let typ =
      String.sub name prefix_len (String.length name - prefix_len - 1)
      |> String.trim
    in
    if typ = "" then None else Some typ
  else None

let normalized_helper_function_name name =
  String.lowercase_ascii name
  |> String.map (function '-' -> '_' | ch -> ch)

let crypto_helper_function_name function_name =
  match normalized_helper_function_name function_name with
  | "sha256" | "sha_256" | "sha2_256" | "sha3_256" | "blake2b_256"
  | "keccak_256" | "blake2b_224" | "verify_ed25519"
  | "verify_ed25519_signature" | "verify_ecdsa_secp256k1"
  | "verify_ecdsa_secp256k1_signature" | "verify_schnorr_secp256k1"
  | "verify_schnorr_secp256k1_signature" | "bls12_381_g1_add"
  | "bls12_381_g1_neg" | "bls12_381_g1_scalarmul"
  | "bls12_381_g1_scalar_mul" | "bls12_381_g1_equal"
  | "bls12_381_g1_hashtogroup" | "bls12_381_g1_hash_to_group"
  | "bls12_381_g1_compress" | "bls12_381_g1_uncompress"
  | "bls12_381_g2_add" | "bls12_381_g2_neg"
  | "bls12_381_g2_scalarmul" | "bls12_381_g2_scalar_mul"
  | "bls12_381_g2_equal" | "bls12_381_g2_hashtogroup"
  | "bls12_381_g2_hash_to_group" | "bls12_381_g2_compress"
  | "bls12_381_g2_uncompress" | "bls12_381_millerloop"
  | "bls12_381_miller_loop" | "bls12_381_mulmlresult"
  | "bls12_381_mul_ml_result" | "bls12_381_finalverify"
  | "bls12_381_final_verify" ->
      true
  | _ -> false

let ir_source_function_call_blocker function_name =
  if crypto_helper_function_name function_name then
    "official-irsource-crypto-helper-semantics-not-pinned:" ^ function_name
  else "official-irsource-function-call-unsupported:" ^ function_name

let slice_range_cuts_field ~offset ~width widths =
  if offset < 0 || width <= 0 then false
  else
    let slice_start = offset in
    let slice_end = offset + width in
    let rec loop byte_offset = function
      | [] -> false
      | field_width :: rest ->
          let field_start = byte_offset in
          let field_end = byte_offset + field_width in
          let overlaps = field_end > slice_start && field_start < slice_end in
          let fully_selected =
            field_start >= slice_start && field_end <= slice_end
          in
          (overlaps && not fully_selected) || loop field_end rest
    in
    loop 0 widths

let fixed_bytes_slice_receiver_payload instruction wire_id =
  match (instruction.opcode, instruction.encoder_payload) with
  | Expr_slice, Some payload -> (
      match
        ( json_string_value "sourceExpressionInputWireId" payload,
          json_int_value "sliceOffset" payload,
          json_int_value "sliceWidth" payload,
          json_string_value "sourceType" payload,
          json_string_value "expressionType" payload )
      with
      | Some source_wire_id, Some offset, Some width, Some source_type,
        Some expression_type -> (
          match
            ( bytes_width_of_type (Some source_type),
              bytes_width_of_type (Some expression_type) )
          with
          | Some source_width, Some output_width
            when String.equal source_wire_id wire_id
                 && width = output_width
                 && offset >= 0
                 && width > 0
                 && offset + width <= source_width ->
              Some (source_width, offset, width)
          | _ -> None)
      | _ -> None)
  | _ -> None

let fixed_bytes_slice_receiver instruction wire_id =
  Option.is_some (fixed_bytes_slice_receiver_payload instruction wire_id)

let fixed_bytes_slice_requires_byte_split instruction wire_id =
  match fixed_bytes_slice_receiver_payload instruction wire_id with
  | None -> false
  | Some (source_width, offset, width) -> (
      match field_byte_widths_for_bytes source_width with
      | Ok widths -> slice_range_cuts_field ~offset ~width widths
      | Error _ -> false)

let fixed_bytes_concat_receiver_payload instruction wire_id =
  match (instruction.opcode, instruction.encoder_payload) with
  | Expr_bytes_concat, Some payload -> (
      match
        ( assoc_string_list "componentExpressionInputWireIds" payload,
          assoc_string_list "componentTypes" payload,
          json_string_value "expressionType" payload )
      with
      | [], _, _ | _, [], _ -> None
      | component_wire_ids, component_types, Some expression_type -> (
          if List.length component_wire_ids <> List.length component_types
          then None
          else
            let rec collect ids types acc selected_width =
              match (ids, types) with
              | [], [] -> Some (List.rev acc, selected_width)
              | component_wire_id :: rest_ids, typ :: rest_types -> (
                  match bytes_width_of_type (Some typ) with
                  | None -> None
                  | Some width ->
                      let selected_width =
                        if String.equal component_wire_id wire_id then
                          Some width
                        else selected_width
                      in
                      collect rest_ids rest_types (width :: acc)
                        selected_width)
              | _ -> None
            in
            match
              ( collect component_wire_ids component_types [] None,
                bytes_width_of_type (Some expression_type) )
            with
            | Some (component_widths, Some selected_width), Some output_width ->
                let component_total =
                  List.fold_left ( + ) 0 component_widths
                in
                if component_total = output_width && selected_width > 0 then
                  Some (component_widths, output_width)
                else None
            | _ -> None)
      | _ -> None)
  | _ -> None

let fixed_bytes_concat_receiver instruction wire_id =
  Option.is_some (fixed_bytes_concat_receiver_payload instruction wire_id)

let fixed_bytes_concat_requires_byte_split instruction wire_id =
  match fixed_bytes_concat_receiver_payload instruction wire_id with
  | None -> false
  | Some (component_widths, output_width) -> (
      match field_byte_widths_for_bytes output_width with
      | Error _ -> false
      | Ok output_widths ->
          let rec collect = function
            | [] -> Ok []
            | width :: rest -> (
                match (field_byte_widths_for_bytes width, collect rest) with
                | Ok widths, Ok rest_widths -> Ok (widths @ rest_widths)
                | Error reason, _ | _, Error reason -> Error reason)
          in
          match collect component_widths with
          | Error _ -> false
          | Ok component_field_widths ->
              component_field_widths <> output_widths)

let single_byte_index_access_receiver instruction wire_id =
  match (instruction.opcode, instruction.encoder_payload) with
  | Expr_index_access, Some payload -> (
      match
        ( json_string_value "receiverInputWireId" payload,
          json_string_value "receiverType" payload,
          json_string_value "expressionType" payload )
      with
      | Some receiver_wire_id, Some receiver_type, Some expression_type ->
          String.equal receiver_wire_id wire_id
          && Option.is_some (bytes_width_of_type (Some receiver_type))
          && bytes_width_of_type (Some expression_type) = Some 1
      | _ -> false)
  | _ -> false

let fixed_bytes_return_receiver instruction wire_id =
  match (instruction.opcode, instruction.encoder_payload) with
  | Wire_return, Some payload -> (
      match json_string_value "returnExpressionInputWireId" payload with
      | Some return_wire_id -> String.equal return_wire_id wire_id
      | None -> List.mem wire_id instruction.input_wire_ids)
  | Wire_return, None -> List.mem wire_id instruction.input_wire_ids
  | _ -> false

let fixed_bytes_byte_split_receiver instruction wire_id =
  fixed_bytes_slice_requires_byte_split instruction wire_id
  || fixed_bytes_concat_requires_byte_split instruction wire_id
  || single_byte_index_access_receiver instruction wire_id

let fixed_bytes_supported_receiver instruction wire_id =
  fixed_bytes_slice_receiver instruction wire_id
  || fixed_bytes_concat_receiver instruction wire_id
  || single_byte_index_access_receiver instruction wire_id
  || fixed_bytes_return_receiver instruction wire_id

let fixed_bytes_typed_wire circuit wire_id =
  match wire_by_id_tables (dependency_tables circuit) wire_id with
  | Some wire -> Option.is_some (bytes_width_of_type wire.typ)
  | None -> false

let assignment_source_and_output instruction =
  match (instruction.opcode, instruction.encoder_payload) with
  | Wire_assign, Some payload -> (
      match
        ( json_string_value "sourceExpressionInputWireId" payload,
          json_string_value "targetValueOutputWireId" payload )
      with
      | Some source_wire_id, Some output_wire_id ->
          Some (source_wire_id, output_wire_id)
      | _ -> None)
  | _ -> None

let vector_return_receiver instruction wire_id =
  match (instruction.opcode, instruction.encoder_payload) with
  | Wire_return, Some payload -> (
      match json_string_value "returnExpressionInputWireId" payload with
      | Some return_wire_id -> String.equal return_wire_id wire_id
      | None -> List.mem wire_id instruction.input_wire_ids)
  | Wire_return, None -> List.mem wire_id instruction.input_wire_ids
  | _ -> false

let vector_wire_same_static_shape circuit source_wire_id output_wire_id =
  match
    (wire_by_id_tables (dependency_tables circuit) source_wire_id, wire_by_id_tables (dependency_tables circuit) output_wire_id)
  with
  | Some source_wire, Some output_wire -> (
      match
        ( wire_vector_element_type source_wire,
          source_wire.occurs_count,
          wire_vector_element_type output_wire,
          output_wire.occurs_count )
      with
      | Some source_element_type, Some source_count, Some output_element_type,
        output_count ->
          String.equal source_element_type output_element_type
          &&
          (match output_count with
          | None -> true
          | Some count -> count = source_count)
      | _ -> false)
  | _ -> false

let rec vector_wire_return_only_with_seen circuit seen wire_id =
  if List.mem wire_id seen || not (vector_typed_wire circuit wire_id) then false
  else
    let seen = wire_id :: seen in
    match wire_consumers circuit wire_id with
    | [] -> false
    | consumers ->
        List.exists
          (fun instruction ->
            vector_return_receiver instruction wire_id
            || vector_reference_return_only_with_seen circuit seen instruction
                 wire_id
            || vector_assignment_return_only_with_seen circuit seen instruction
                 wire_id)
          consumers
        && List.for_all
             (fun instruction ->
               vector_return_receiver instruction wire_id
               || vector_reference_return_only_with_seen circuit seen instruction
                    wire_id
               || vector_assignment_return_only_with_seen circuit seen instruction
                    wire_id
               || assignment_bookkeeping_dependency instruction wire_id
               || branch_bookkeeping_dependency instruction wire_id
               || return_bookkeeping_dependency instruction wire_id)
             consumers

and vector_reference_return_only_with_seen circuit seen instruction wire_id =
  match reference_source_and_output instruction with
  | Some (Some source_wire_id, Some output_wire_id) ->
      String.equal source_wire_id wire_id
      && vector_wire_same_static_shape circuit source_wire_id output_wire_id
      && vector_wire_return_only_with_seen circuit seen output_wire_id
  | _ -> false

and vector_assignment_return_only_with_seen circuit seen instruction wire_id =
  match assignment_source_and_output instruction with
  | Some (source_wire_id, output_wire_id) ->
      String.equal source_wire_id wire_id
      && vector_wire_same_static_shape circuit source_wire_id output_wire_id
      && vector_wire_return_only_with_seen circuit seen output_wire_id
  | _ -> false

let vector_public_input_return_only circuit wire_id =
  vector_wire_return_only_with_seen circuit [] wire_id

let supported_scalarized_vector_element_type element_type =
  Option.is_some (bytes_width_of_type (Some element_type))
  || String.equal element_type "Boolean"
  || String.equal element_type "Uint<64>"
  || String.equal element_type "Field"

let wire_vector_return_field_byte_widths (wire : wire) =
  match wire_vector_element_type wire with
  | None -> Error "official-irsource-vector-return-element-type-missing"
  | Some "Field" when not (native_field_vector_wire wire) ->
      Error "official-irsource-vector-return-element-type-unsupported"
  | Some element_type
    when not (supported_scalarized_vector_element_type element_type) ->
      Error "official-irsource-vector-return-element-type-unsupported"
  | Some element_type -> (
      match wire.occurs_count with
      | None -> Error "official-irsource-vector-return-length-missing"
      | Some count ->
          vector_field_byte_widths ~element_type ~count)

let vector_public_input_return_blocker circuit wire_id =
  match wire_by_id_tables (dependency_tables circuit) wire_id with
  | Some wire when vector_public_input_return_only circuit wire_id -> (
      match wire_vector_return_field_byte_widths wire with
      | Error reason -> Some reason
      | Ok _ -> None)
  | _ -> None

let identity_source_and_output instruction =
  match (instruction.opcode, instruction.encoder_payload) with
  | Expr_function_call, Some payload -> (
      match
        ( json_string_value "functionName" payload,
          assoc_string_list "argumentExpressionInputWireIds" payload,
          json_string_value "outputExpressionWireId" payload )
      with
      | Some function_name, [ source_wire_id ], Some output_wire_id -> (
          match identity_type_argument function_name with
          | Some identity_type
            when instruction.input_wire_ids = [ source_wire_id ]
                 && instruction.output_wire_ids = [ output_wire_id ] ->
              Some (identity_type, source_wire_id, output_wire_id)
          | _ -> None)
      | _ -> None)
  | _ -> None

let fixed_bytes_wire_type_equals circuit wire_id typ =
  match Hashtbl.find_opt (dependency_tables circuit).wires_by_id wire_id with
  | Some wire -> wire.typ = Some typ
  | None -> false

let field_typed_wire circuit wire_id =
  match Hashtbl.find_opt (dependency_tables circuit).wires_by_id wire_id with
  | Some wire -> wire.typ = Some "Field"
  | None -> false

let boolean_typed_wire circuit wire_id =
  match Hashtbl.find_opt (dependency_tables circuit).wires_by_id wire_id with
  | Some wire -> wire.typ = Some "Boolean"
  | None -> false

let raw_data_wire (wire : wire) =
  wire.typ = Some "Field" && wire.usage = Some "DATA"

let raw_data_wire_id circuit wire_id =
  match Hashtbl.find_opt (dependency_tables circuit).wires_by_id wire_id with
  | Some wire -> raw_data_wire wire
  | None -> false

let field_scalar_identity_source_wire circuit wire_id =
  match Hashtbl.find_opt (dependency_tables circuit).wires_by_id wire_id with
  | Some wire ->
      wire.typ = Some "Field"
      && (wire.usage = Some "COMPUTATIONAL-X" || wire.usage = Some "DATA")
  | None -> false

let native_field_identity_source_wire circuit wire_id =
  match Hashtbl.find_opt (dependency_tables circuit).wires_by_id wire_id with
  | Some wire ->
      wire.typ = Some "Field" && wire.usage = Some "COMPUTATIONAL-X"
  | None -> false

let field_identity_receiver instruction wire_id =
  match identity_source_and_output instruction with
  | Some (identity_type, source_wire_id, _output_wire_id) ->
      String.equal identity_type "Field" && String.equal source_wire_id wire_id
  | _ -> false

let raw_data_wire_id_tables tables wire_id =
  match wire_by_id_tables tables wire_id with
  | Some wire -> raw_data_wire wire
  | None -> false

let rec wire_depends_on_raw_data_wire_tables tables seen wire_id =
  if List.mem wire_id seen then false
  else
    match Hashtbl.find_opt tables.depends_on_raw_data_wire wire_id with
    | Some result -> result
    | None ->
        let result =
          if raw_data_wire_id_tables tables wire_id then true
          else
            let seen = wire_id :: seen in
            Hashtbl.find_opt tables.producers_by_wire wire_id
            |> Option.value ~default:[]
            |> List.exists (fun instruction ->
                   List.exists
                     (wire_depends_on_raw_data_wire_tables tables seen)
                     instruction.input_wire_ids)
        in
        Hashtbl.add tables.depends_on_raw_data_wire wire_id result;
        result

let wire_depends_on_raw_data_wire circuit seen wire_id =
  wire_depends_on_raw_data_wire_tables (dependency_tables circuit) seen
    wire_id

let raw_data_identity_instruction_tables tables instruction =
  match identity_source_and_output instruction with
  | Some (identity_type, source_wire_id, output_wire_id) ->
      String.equal identity_type "Field"
      && (wire_depends_on_raw_data_wire_tables tables [] source_wire_id
         || raw_data_wire_id_tables tables output_wire_id)
  | None -> false

let raw_data_identity_instruction circuit instruction =
  raw_data_identity_instruction_tables (dependency_tables circuit)
    instruction

let rec wire_depends_on_raw_data_identity_tables tables seen wire_id =
  if List.mem wire_id seen then false
  else
    match Hashtbl.find_opt tables.depends_on_raw_data_identity wire_id with
    | Some result -> result
    | None ->
        let seen = wire_id :: seen in
        let result =
          Hashtbl.find_opt tables.producers_by_wire wire_id
          |> Option.value ~default:[]
          |> List.exists (fun instruction ->
                 raw_data_identity_instruction_tables tables instruction
                 || List.exists
                      (wire_depends_on_raw_data_identity_tables tables seen)
                      instruction.input_wire_ids)
        in
        Hashtbl.add tables.depends_on_raw_data_identity wire_id result;
        result

let wire_depends_on_raw_data_identity circuit seen wire_id =
  wire_depends_on_raw_data_identity_tables (dependency_tables circuit) seen
    wire_id

let instruction_depends_on_raw_data_identity circuit instruction =
  raw_data_identity_instruction circuit instruction
  || List.exists
       (wire_depends_on_raw_data_identity circuit [])
       instruction.input_wire_ids

let raw_data_boundary_instruction circuit instruction =
  let tables = dependency_tables circuit in
  match instruction.opcode with
  | Wire_return ->
      instruction.input_wire_ids
      |> List.exists (wire_depends_on_raw_data_wire_tables tables [])
  | Wire_assign ->
      let writes_raw_ledger =
        instruction.output_wire_ids
        |> List.exists (fun wire_id ->
               List.mem wire_id circuit.ledger_write_wire_ids
               && raw_data_wire_id_tables tables wire_id)
      in
      writes_raw_ledger
      || (instruction.input_wire_ids
         |> List.exists (wire_depends_on_raw_data_wire_tables tables []))
  | _ ->
      instruction.input_wire_ids
      |> List.exists (wire_depends_on_raw_data_wire_tables tables [])

let field_conditional_branch_receiver circuit instruction wire_id =
  match (instruction.opcode, instruction.encoder_payload) with
  | Expr_conditional, Some payload -> (
      match
        ( json_string_value "thenInputWireId" payload,
          json_string_value "elseInputWireId" payload,
          json_string_value "expressionType" payload,
          json_string_value "outputExpressionWireId" payload )
      with
      | Some then_wire_id, Some else_wire_id, Some "Field",
        Some output_wire_id ->
          (String.equal then_wire_id wire_id
          || String.equal else_wire_id wire_id)
          && field_typed_wire circuit output_wire_id
      | _ -> false)
  | _ -> false

let field_branch_return_arm_wire circuit operation_id =
  match instruction_by_id circuit.instructions operation_id with
  | Some instruction -> branch_return_source_wire instruction
  | None -> None

let field_branch_return_receiver circuit instruction wire_id =
  match branch_return_source_wire instruction with
  | Some return_wire_id
    when String.equal return_wire_id wire_id
         && field_typed_wire circuit wire_id
         && wire_return_declared_field_type instruction ->
      circuit.instructions
      |> List.exists (fun (branch_instruction : instruction) ->
             match
               ( branch_instruction.opcode,
                 branch_instruction.encoder_payload )
             with
             | Wire_branch, Some payload -> (
                 match
                   ( json_string_value "conditionExpressionInputWireId" payload,
                     assoc_string_list "thenOperationIds" payload,
                     assoc_string_list "elseOperationIds" payload )
                 with
                 | Some condition_wire_id, [ then_id ], [ else_id ] ->
                     boolean_typed_wire circuit condition_wire_id
                     && (instruction_matches_id instruction then_id
                        || instruction_matches_id instruction else_id)
                     &&
                     (match
                        ( field_branch_return_arm_wire circuit then_id,
                          field_branch_return_arm_wire circuit else_id )
                      with
                     | Some then_wire_id, Some else_wire_id ->
                         field_typed_wire circuit then_wire_id
                         && field_typed_wire circuit else_wire_id
                     | _ -> false)
                 | _ -> false)
             | _ -> false)
  | _ -> false

let field_branch_return_reject_receiver circuit instruction wire_id =
  match branch_return_source_wire instruction with
  | Some return_wire_id
    when String.equal return_wire_id wire_id
         && field_typed_wire circuit wire_id
         && wire_return_declared_field_type instruction ->
      circuit.instructions
      |> List.exists (fun (branch_instruction : instruction) ->
             match
               ( branch_instruction.opcode,
                 branch_instruction.encoder_payload )
             with
             | Wire_branch, Some payload -> (
                 match
                   ( json_string_value "conditionExpressionInputWireId" payload,
                     assoc_string_list "thenOperationIds" payload,
                     assoc_string_list "elseOperationIds" payload )
                 with
                 | Some condition_wire_id, [ then_id ], [ else_id ] ->
                     boolean_typed_wire circuit condition_wire_id
                     && (instruction_matches_id instruction then_id
                        || instruction_matches_id instruction else_id)
                     &&
                     (match
                        ( instruction_by_id circuit.instructions then_id,
                          instruction_by_id circuit.instructions else_id )
                      with
                     | Some then_instruction, Some { opcode = Wire_reject; _ }
                       when instruction_matches_id instruction then_id -> (
                         match branch_return_source_wire then_instruction with
                         | Some return_wire_id ->
                             String.equal return_wire_id wire_id
                         | None -> false)
                     | Some { opcode = Wire_reject; _ }, Some else_instruction
                       when instruction_matches_id instruction else_id -> (
                         match branch_return_source_wire else_instruction with
                         | Some return_wire_id ->
                             String.equal return_wire_id wire_id
                         | None -> false)
                     | _ -> false)
                 | _ -> false)
             | _ -> false)
  | _ -> false

let instruction_is_branch_arm circuit instruction =
  circuit.instructions
  |> List.exists (fun (branch_instruction : instruction) ->
         match (branch_instruction.opcode, branch_instruction.encoder_payload) with
         | Wire_branch, Some payload ->
             let branch_ids =
               assoc_string_list "thenOperationIds" payload
               @ assoc_string_list "elseOperationIds" payload
             in
             List.exists (instruction_matches_id instruction) branch_ids
         | _ -> false)

let field_return_receiver circuit instruction wire_id =
  match branch_return_source_wire instruction with
  | Some return_wire_id
    when String.equal return_wire_id wire_id
         && field_typed_wire circuit wire_id
         && wire_return_declared_field_type instruction
         && not (instruction_is_branch_arm circuit instruction) ->
      true
  | _ -> false

let field_ledger_write_receiver circuit instruction wire_id =
  match assignment_source_and_output instruction with
  | Some (source_wire_id, output_wire_id)
    when String.equal source_wire_id wire_id
         && field_typed_wire circuit source_wire_id
         && field_typed_wire circuit output_wire_id
         && List.mem output_wire_id circuit.ledger_write_wire_ids
         && Option.value
              (Option.bind instruction.encoder_payload
                 (json_bool_value "disclosure"))
              ~default:false
         && not (instruction_is_branch_arm circuit instruction) ->
      true
  | _ -> false

let native_scalar_field_wire_id circuit wire_id =
  match wire_by_id_tables (dependency_tables circuit) wire_id with
  | Some wire ->
      wire.typ = Some "Field"
      && (wire.usage = Some "COMPUTATIONAL-X" || wire.usage = Some "DATA")
  | None -> false

let selected_branch_ledger_write_target_supported circuit output_wire_id =
  List.mem output_wire_id circuit.ledger_write_wire_ids
  &&
  match wire_by_id_tables (dependency_tables circuit) output_wire_id with
  | Some { typ = Some "Boolean"; _ } -> true
  | Some { typ = Some typ; _ } when String.starts_with ~prefix:"Uint<" typ ->
      true
  | Some wire when Option.is_some (bytes_width_of_type wire.typ) -> true
  | Some _ -> native_scalar_field_wire_id circuit output_wire_id
  | None -> false

let disclosed_ledger_assignment_for_operation circuit operation_id =
  match instruction_by_id circuit.instructions operation_id with
  | Some instruction -> (
      match assignment_source_and_output instruction with
      | Some (source_wire_id, output_wire_id)
        when List.mem output_wire_id circuit.ledger_write_wire_ids
             && Option.value
                  (Option.bind instruction.encoder_payload
                     (json_bool_value "disclosure"))
                  ~default:false ->
          Some (source_wire_id, output_wire_id)
      | _ -> None)
  | None -> None

let disclosed_ledger_assignments_for_operations circuit operation_ids =
  let rec loop acc = function
    | [] -> Some (List.rev acc)
    | operation_id :: rest -> (
        match disclosed_ledger_assignment_for_operation circuit operation_id with
        | Some row -> loop (row :: acc) rest
        | None -> None)
  in
  loop [] operation_ids

let selected_branch_assignment_targets assignments =
  List.map snd assignments

let selected_branch_targets_unique targets =
  List.length targets = List.length (List.sort_uniq String.compare targets)

let selected_branch_ledger_write_shape_supports_operation circuit operation_id =
  circuit.instructions
  |> List.exists (fun (branch_instruction : instruction) ->
         match (branch_instruction.opcode, branch_instruction.encoder_payload) with
         | Wire_branch, Some payload -> (
             let then_ids = assoc_string_list "thenOperationIds" payload in
             let else_ids = assoc_string_list "elseOperationIds" payload in
             if
               not
                 (List.exists (String.equal operation_id) (then_ids @ else_ids))
             then false
             else
               match
                 ( disclosed_ledger_assignments_for_operations circuit then_ids,
                   disclosed_ledger_assignments_for_operations circuit else_ids )
               with
               | Some then_assignments, Some else_assignments ->
                   let then_targets =
                     selected_branch_assignment_targets then_assignments
                   in
                   let else_targets =
                     selected_branch_assignment_targets else_assignments
                   in
                   then_targets <> []
                   && List.length then_targets = List.length else_targets
                   && selected_branch_targets_unique then_targets
                   && selected_branch_targets_unique else_targets
                   && List.sort String.compare then_targets
                      = List.sort String.compare else_targets
                   && List.for_all
                        (selected_branch_ledger_write_target_supported circuit)
                        then_targets
               | _ -> false)
         | _ -> false)

let field_selected_branch_ledger_write_receiver circuit instruction wire_id =
  match assignment_source_and_output instruction with
  | Some (source_wire_id, output_wire_id)
    when String.equal source_wire_id wire_id
         && field_typed_wire circuit source_wire_id
         && native_scalar_field_wire_id circuit output_wire_id
         && selected_branch_ledger_write_target_supported circuit output_wire_id
         && Option.value
              (Option.bind instruction.encoder_payload
                 (json_bool_value "disclosure"))
              ~default:false ->
      let operation_id =
        Option.value instruction.operation_id ~default:instruction.instruction_id
      in
      selected_branch_ledger_write_shape_supports_operation circuit operation_id
  | _ -> false

let field_scalar_equality_receiver circuit instruction wire_id =
  match (instruction.opcode, instruction.encoder_payload) with
  | Expr_binary_op, Some payload -> (
      match
        ( json_string_value "leftInputWireId" payload,
          json_string_value "rightInputWireId" payload,
          json_string_value "outputExpressionWireId" payload )
      with
      | Some left_wire_id, Some right_wire_id, Some output_wire_id ->
          let op =
            match json_string_value "operatorKind" payload with
            | Some value -> value
            | None -> Option.value (json_string_value "operator" payload) ~default:""
          in
          (String.equal op "equal" || String.equal op "=="
          || String.equal op "not-equal" || String.equal op "!=")
          && (String.equal wire_id left_wire_id
             || String.equal wire_id right_wire_id)
          && instruction.input_wire_ids = [ left_wire_id; right_wire_id ]
          && instruction.output_wire_ids = [ output_wire_id ]
          && field_typed_wire circuit left_wire_id
          && field_typed_wire circuit right_wire_id
          && boolean_typed_wire circuit output_wire_id
      | _ -> false)
  | _ -> false

let field_vector_includes_needle_receiver circuit instruction wire_id =
  match (instruction.opcode, instruction.encoder_payload) with
  | Expr_includes_call, Some payload -> (
      match
        ( json_string_value "receiverInputWireId" payload,
          json_string_value "needleInputWireId" payload,
          json_string_value "outputExpressionWireId" payload )
      with
      | Some receiver_wire_id, Some needle_wire_id, Some output_wire_id ->
          let receiver_element_type =
            match json_string_value "receiverVectorElementType" payload with
            | Some _ as typ -> typ
            | None -> (
                match json_string_value "receiverType" payload with
                | Some receiver_type -> vector_element_type (Some receiver_type)
                | None -> (
                    match wire_by_id_tables (dependency_tables circuit) receiver_wire_id with
                    | Some wire -> wire_vector_element_type wire
                    | None -> None))
          in
          let needle_type =
            match json_string_value "needleType" payload with
            | Some _ as typ -> typ
            | None -> (
                match wire_by_id_tables (dependency_tables circuit) needle_wire_id with
                | Some wire -> wire.typ
                | None -> None)
          in
          let vector_length_static =
            match json_int_value "receiverVectorLength" payload with
            | Some count -> count > 0
            | None -> (
                match wire_by_id_tables (dependency_tables circuit) receiver_wire_id with
                | Some wire -> (
                    match wire.occurs_count with
                    | Some count -> count > 0
                    | None -> false)
                | None -> false)
          in
          String.equal needle_wire_id wire_id
          && instruction.input_wire_ids = [ receiver_wire_id; needle_wire_id ]
          && instruction.output_wire_ids = [ output_wire_id ]
          && json_string_value "method" payload = Some "includes"
          && receiver_element_type = Some "Field"
          && needle_type = Some "Field"
          && vector_length_static
          && field_typed_wire circuit needle_wire_id
          &&
          (match wire_by_id_tables (dependency_tables circuit) output_wire_id with
          | Some wire -> wire.typ = Some "Boolean"
          | None -> false)
      | _ -> false)
  | _ -> false

(* Lane M2b DATA-value insert (map_data_insert): a disclosed Field-valued
   map insert whose value boundary is a USAGE DATA public input. The
   encoder payload for Wire_map_insert carries mapName/mapValueType (not
   the lookup-style mapType/mapInputWireId), so resolve the declared
   (key, value) types from the payload's mapType when present and
   otherwise from the ledger-backed map wire's Map<k, v> type. Accept
   both "disclosure" (emitted) and "disclosed" spellings for the
   disclosure flag, and both "valueType" and "mapValueType" for the value
   type. Defined here (before field_wire_native_receiver_with_seen) so
   the native receiver can use it as a leaf; only earlier helpers are
   used (no payload_type_or_wire_type / map_insert_* which are defined
   later). *)
let map_insert_supported_field_value_receiver circuit
    (instruction : instruction) wire_id =
  match (instruction.opcode, instruction.encoder_payload) with
  | Wire_map_insert, Some payload ->
      let disclosure_ok =
        json_bool_value "disclosure" payload = Some true
        || json_bool_value "disclosed" payload = Some true
      in
      if not disclosure_ok then false
      else
        (match json_string_value "valueExpressionInputWireId" payload with
        | Some value_wire_id when String.equal value_wire_id wire_id -> (
            match json_string_value "keyExpressionInputWireId" payload with
            | Some key_wire_id when not (String.equal key_wire_id wire_id) -> (
                let map_wire_id_opt =
                  match json_string_value "mapInputWireId" payload with
                  | Some _ as id -> id
                  | None -> (
                      match json_string_value "mapName" payload with
                      | Some map_name ->
                          let output_candidates =
                            instruction.output_wire_ids
                            |> List.filter_map
                                 (wire_by_id_tables
                                    (dependency_tables circuit))
                          in
                          (match
                             List.find_opt
                               (fun (w : wire) -> map_shaped_type w.typ)
                               output_candidates
                           with
                          | Some (w : wire) -> Some w.wire_id
                          | None ->
                              circuit.wires
                              |> List.find_opt (fun (w : wire) ->
                                     map_shaped_type w.typ
                                     &&
                                     (w.value_name = Some map_name
                                     || w.source_name = Some map_name))
                              |> Option.map (fun (w : wire) -> w.wire_id))
                      | None -> None)
                in
                (match map_wire_id_opt with
                | Some map_wire_id
                  when not (String.equal map_wire_id wire_id) -> (
                    match
                      wire_by_id_tables (dependency_tables circuit)
                        map_wire_id
                    with
                    | Some map_wire
                      when (map_wire.role = Some Ledger
                           || map_wire.role = Some Ledger_write
                           || List.mem map_wire_id
                                circuit.ledger_write_wire_ids)
                           && map_shaped_type map_wire.typ -> (
                        let declared_opt =
                          match json_string_value "mapType" payload with
                          | Some _ as mt -> map_type_parts mt
                          | None -> map_type_parts map_wire.typ
                        in
                        (match declared_opt with
                        | Some (declared_key_type, "Field") -> (
                            match
                              field_byte_widths_for_identity_type
                                (Some declared_key_type)
                            with
                            | Ok _ ->
                                let wire_typ target_wire_id =
                                  match
                                    wire_by_id_tables
                                      (dependency_tables circuit)
                                      target_wire_id
                                  with
                                  | Some (w : wire) -> w.typ
                                  | None -> None
                                in
                                let key_typ =
                                  match
                                    json_string_value "keyType" payload
                                  with
                                  | Some _ as typ -> typ
                                  | None -> wire_typ key_wire_id
                                in
                                let value_typ =
                                  match
                                    json_string_value "valueType" payload
                                  with
                                  | Some _ as typ -> typ
                                  | None -> (
                                      match
                                        json_string_value "mapValueType"
                                          payload
                                      with
                                      | Some _ as typ -> typ
                                      | None -> wire_typ wire_id)
                                in
                                key_typ = Some declared_key_type
                                && value_typ = Some "Field"
                            | Error _ -> false)
                        | _ -> false))
                    | _ -> false)
                | _ -> false))
            | _ -> false)
        | _ -> false)
  | _ -> false

let rec field_wire_native_receiver_with_seen circuit seen wire_id =
  if List.mem wire_id seen || not (field_typed_wire circuit wire_id) then false
  else
    let seen = wire_id :: seen in
    match wire_consumers circuit wire_id with
    | [] -> false
    | consumers ->
        List.exists
          (fun instruction ->
            field_identity_receiver instruction wire_id
            || field_conditional_branch_receiver circuit instruction wire_id
            || field_branch_return_receiver circuit instruction wire_id
            || field_branch_return_reject_receiver circuit instruction wire_id
            || field_return_receiver circuit instruction wire_id
            || field_ledger_write_receiver circuit instruction wire_id
            || field_selected_branch_ledger_write_receiver circuit instruction
                 wire_id
            || field_scalar_equality_receiver circuit instruction wire_id
            || field_vector_includes_needle_receiver circuit instruction wire_id
            || map_insert_supported_field_value_receiver circuit instruction
                 wire_id
            || field_reference_native_only_with_seen circuit seen instruction
                 wire_id
            || field_assignment_native_only_with_seen circuit seen instruction
                 wire_id)
          consumers
        && List.for_all
             (fun instruction ->
               field_identity_receiver instruction wire_id
               || field_conditional_branch_receiver circuit instruction wire_id
               || field_branch_return_receiver circuit instruction wire_id
               || field_branch_return_reject_receiver circuit instruction
                    wire_id
               || field_return_receiver circuit instruction wire_id
               || field_ledger_write_receiver circuit instruction wire_id
               || field_selected_branch_ledger_write_receiver circuit
                    instruction wire_id
               || field_scalar_equality_receiver circuit instruction wire_id
               || field_vector_includes_needle_receiver circuit instruction
                    wire_id
               || map_insert_supported_field_value_receiver circuit instruction
                    wire_id
               || field_reference_native_only_with_seen circuit seen instruction
                    wire_id
               || field_assignment_native_only_with_seen circuit seen instruction
                    wire_id
               || assignment_bookkeeping_dependency instruction wire_id
               || branch_bookkeeping_dependency instruction wire_id
               || return_bookkeeping_dependency instruction wire_id)
             consumers

and field_reference_native_only_with_seen circuit seen instruction wire_id =
  match reference_source_and_output instruction with
  | Some (Some source_wire_id, Some output_wire_id) ->
      String.equal source_wire_id wire_id
      && field_typed_wire circuit output_wire_id
      && field_wire_native_receiver_with_seen circuit seen output_wire_id
  | _ -> false

and field_assignment_native_only_with_seen circuit seen instruction wire_id =
  match assignment_source_and_output instruction with
  | Some (source_wire_id, output_wire_id) ->
      String.equal source_wire_id wire_id
      && field_typed_wire circuit output_wire_id
      && field_wire_native_receiver_with_seen circuit seen output_wire_id
  | _ -> false

let field_public_input_native_only circuit wire_id =
  (native_field_identity_source_wire circuit wire_id
  || field_scalar_identity_source_wire circuit wire_id)
  && field_wire_native_receiver_with_seen circuit [] wire_id

(* Lane M2b DATA-value insert: value-dependency bookkeeping on a map
   insert. The insert's inputWireIds concatenate expression wires and
   value-dependency wires, so a USAGE DATA public input appears both as
   the reference source (expression leg) and as a value-dependency input
   on the insert itself. The latter is benign bookkeeping, not a second
   value use: the value boundary is the reference output named by
   valueExpressionInputWireId. *)
let map_insert_value_dependency_instruction (instruction : instruction)
    wire_id =
  match (instruction.opcode, instruction.encoder_payload) with
  | Wire_map_insert, Some payload ->
      List.mem wire_id instruction.input_wire_ids
      && json_string_value "valueExpressionInputWireId" payload
         <> Some wire_id
      && json_string_value "keyExpressionInputWireId" payload
         <> Some wire_id
  | _ -> false

let rec raw_data_wire_map_insert_value_receiver_with_seen seen circuit
    wire_id =
  if List.mem wire_id seen || not (field_typed_wire circuit wire_id) then
    false
  else
    let seen = wire_id :: seen in
    match wire_consumers circuit wire_id with
    | [] -> false
    | consumers ->
        List.exists
          (fun instruction ->
            map_insert_supported_field_value_receiver circuit instruction
              wire_id
            || (match reference_source_and_output instruction with
               | Some (Some source_wire_id, Some output_wire_id) ->
                   String.equal source_wire_id wire_id
                   && raw_data_wire_map_insert_value_receiver_with_seen seen
                        circuit output_wire_id
               | _ -> false))
          consumers
        && List.for_all
             (fun instruction ->
               map_insert_supported_field_value_receiver circuit instruction
                 wire_id
               || (match reference_source_and_output instruction with
                  | Some (Some source_wire_id, Some output_wire_id) ->
                      String.equal source_wire_id wire_id
                      && raw_data_wire_map_insert_value_receiver_with_seen
                           seen circuit output_wire_id
                  | _ -> false)
               || map_insert_value_dependency_instruction instruction wire_id)
             consumers

let raw_data_public_input_map_insert_value_only circuit wire_id =
  match wire_by_id_tables (dependency_tables circuit) wire_id with
  | Some wire ->
      wire.source_kind = Value && wire.role = Some Public_input
      && raw_data_wire wire
      && raw_data_wire_map_insert_value_receiver_with_seen [] circuit wire_id
  | None -> false

let rec fixed_bytes_wire_supported_byte_split_receiver_with_seen circuit seen
    wire_id =
  if List.mem wire_id seen || not (fixed_bytes_typed_wire circuit wire_id)
  then false
  else
    let seen = wire_id :: seen in
    match wire_consumers circuit wire_id with
    | [] -> false
    | consumers ->
        List.exists
          (fun instruction ->
            fixed_bytes_byte_split_receiver instruction wire_id
            || fixed_bytes_reference_byte_split_only_with_seen circuit seen
                 instruction wire_id
            || fixed_bytes_assignment_byte_split_only_with_seen circuit seen
                 instruction wire_id
            || fixed_bytes_identity_byte_split_only_with_seen circuit seen
                 instruction wire_id)
          consumers
        && List.for_all
             (fun instruction ->
               fixed_bytes_supported_receiver instruction wire_id
               || fixed_bytes_reference_byte_split_only_with_seen circuit seen
                    instruction wire_id
               || fixed_bytes_assignment_byte_split_only_with_seen circuit seen
                    instruction wire_id
               || fixed_bytes_identity_byte_split_only_with_seen circuit seen
                    instruction wire_id
               || length_property_static_fixed_bytes_receiver instruction
                    wire_id
               || assignment_bookkeeping_dependency instruction wire_id
               || branch_bookkeeping_dependency instruction wire_id
               || return_bookkeeping_dependency instruction wire_id)
             consumers

and fixed_bytes_reference_byte_split_only_with_seen circuit seen instruction
    wire_id =
  match reference_source_and_output instruction with
  | Some (Some source_wire_id, Some output_wire_id) ->
      String.equal source_wire_id wire_id
      && fixed_bytes_typed_wire circuit source_wire_id
      && fixed_bytes_wire_supported_byte_split_receiver_with_seen circuit seen
           output_wire_id
  | _ -> false

and fixed_bytes_assignment_byte_split_only_with_seen circuit seen instruction
    wire_id =
  match assignment_source_and_output instruction with
  | Some (source_wire_id, output_wire_id) when String.equal source_wire_id wire_id
    -> (
      match wire_by_id_tables (dependency_tables circuit) source_wire_id with
      | Some source_wire -> (
          match source_wire.typ with
          | Some typ
            when fixed_bytes_wire_type_equals circuit output_wire_id typ ->
              fixed_bytes_wire_supported_byte_split_receiver_with_seen circuit
                seen output_wire_id
          | _ -> false)
      | None -> false)
  | _ -> false

and fixed_bytes_identity_byte_split_only_with_seen circuit seen instruction
    wire_id =
  match identity_source_and_output instruction with
  | Some (identity_type, source_wire_id, output_wire_id)
    when String.equal source_wire_id wire_id
         && Option.is_some (bytes_width_of_type (Some identity_type))
         && fixed_bytes_wire_type_equals circuit source_wire_id identity_type
         && fixed_bytes_wire_type_equals circuit output_wire_id identity_type ->
      fixed_bytes_wire_supported_byte_split_receiver_with_seen circuit seen
        output_wire_id
  | _ -> false

let fixed_bytes_wire_supported_byte_split_receiver circuit wire_id =
  fixed_bytes_wire_supported_byte_split_receiver_with_seen circuit [] wire_id

let fixed_bytes_reference_byte_split_only circuit instruction wire_id =
  fixed_bytes_reference_byte_split_only_with_seen circuit [] instruction wire_id

let fixed_bytes_public_input_byte_split_only circuit wire_id =
  match wire_by_id_tables (dependency_tables circuit) wire_id with
  | Some wire when Option.is_some (bytes_width_of_type wire.typ) -> (
      match wire_consumers circuit wire_id with
      | [] -> false
      | consumers ->
          let has_supported_byte_split_path =
            List.exists
              (fun instruction ->
                fixed_bytes_byte_split_receiver instruction wire_id)
              consumers
            || List.exists
                 (fun instruction ->
                   fixed_bytes_reference_byte_split_only circuit instruction
                     wire_id)
                 consumers
          in
          let all_consumers_supported =
            List.for_all
              (fun instruction ->
                fixed_bytes_supported_receiver instruction wire_id
                || fixed_bytes_reference_byte_split_only circuit instruction
                     wire_id
                || length_property_static_fixed_bytes_receiver instruction
                     wire_id
                || assignment_bookkeeping_dependency instruction wire_id
                || branch_bookkeeping_dependency instruction wire_id
                || return_bookkeeping_dependency instruction wire_id)
              consumers
          in
          has_supported_byte_split_path && all_consumers_supported)
  | _ -> false

let vector_public_input_static_length_only circuit wire_id =
  vector_typed_wire circuit wire_id
  &&
  match wire_consumers circuit wire_id with
  | [] -> false
  | consumers ->
      List.for_all
        (fun instruction ->
          length_property_static_vector_receiver instruction wire_id
          ||
          match reference_source_and_output instruction with
          | Some (Some source_wire_id, Some output_wire_id) ->
              String.equal source_wire_id wire_id
              && vector_typed_wire circuit output_wire_id
              && vector_wire_static_length_receiver circuit output_wire_id
          | _ -> assignment_bookkeeping_dependency instruction wire_id)
        consumers

let vector_public_input_supported_collection_only circuit wire_id =
  vector_typed_wire circuit wire_id
  &&
  match wire_consumers circuit wire_id with
  | [] -> false
  | consumers ->
      List.exists
        (fun instruction ->
          includes_call_static_vector_receiver instruction wire_id
          || index_access_static_vector_receiver instruction wire_id
          || vector_reference_supported_collection_only circuit instruction)
        consumers
      &&
      List.for_all
        (fun instruction ->
          length_property_static_vector_receiver instruction wire_id
          || includes_call_static_vector_receiver instruction wire_id
          || index_access_static_vector_receiver instruction wire_id
          ||
          (match reference_source_and_output instruction with
          | Some (Some source_wire_id, Some output_wire_id) ->
              String.equal source_wire_id wire_id
              && vector_wire_supported_collection_receiver circuit output_wire_id
          | _ -> false)
          || assignment_bookkeeping_dependency instruction wire_id
          || branch_bookkeeping_dependency instruction wire_id
          || return_bookkeeping_dependency instruction wire_id)
        consumers

let trim_ascii text = String.trim text

(* Decode one Compact string-literal body produced by
   [Midnight_ir.compact_string_escaped] (midnight_ir.ml:907): the only escapes
   the escaper emits are [\\], an escaped double quote, and [\xHH] (case-insensitive hex) for
   control / non-ASCII bytes. Anything else after a backslash, a trailing
   backslash, or [\x] not followed by two hex digits is malformed and fails
   closed — never silently kept or dropped. This mirrors the
   [Exec_ir_emit] decoder for the same escaper; the two copies are kept in
   sync by hand because a shared module would need a controller-owned Dune
   registration. Error codes follow this file's [official-irsource-*]
   vocabulary. *)
let decode_compact_literal_body body =
  let len = String.length body in
  let buf = Buffer.create len in
  let hex_value ch =
    match ch with
    | '0' .. '9' -> Some (Char.code ch - Char.code '0')
    | 'a' .. 'f' -> Some (Char.code ch - Char.code 'a' + 10)
    | 'A' .. 'F' -> Some (Char.code ch - Char.code 'A' + 10)
    | _ -> None
  in
  let rec loop index =
    if index >= len then Ok (Buffer.contents buf)
    else
      match body.[index] with
      | '\\' -> (
          if index + 1 >= len then
            Error "official-irsource-constant-escape-truncated"
          else
            match body.[index + 1] with
            | '\\' ->
                Buffer.add_char buf '\\';
                loop (index + 2)
            | '"' ->
                Buffer.add_char buf '"';
                loop (index + 2)
            | 'x' -> (
                if index + 3 >= len then
                  Error "official-irsource-constant-escape-truncated"
                else
                  match
                    ( hex_value body.[index + 2],
                      hex_value body.[index + 3] )
                  with
                  | Some high, Some low ->
                      Buffer.add_char buf (Char.chr ((high lsl 4) lor low));
                      loop (index + 4)
                  | _ -> Error "official-irsource-constant-escape-nonhex")
            | _ -> Error "official-irsource-constant-escape-malformed")
      | ch ->
          Buffer.add_char buf ch;
          loop (index + 1)
  in
  loop 0

let parse_simple_quoted_literal text =
  let text = trim_ascii text in
  let len = String.length text in
  if len >= 2 && text.[0] = '"' && text.[len - 1] = '"' then
    decode_compact_literal_body (String.sub text 1 (len - 2))
  else Error "official-irsource-constant-literal-unsupported"

let parse_pad_literal ~expected_width text =
  let text = trim_ascii text in
  let len = String.length text in
  if
    not
      (string_has_prefix ~prefix:"pad(" text
      && string_has_suffix ~suffix:")" text)
  then Error "official-irsource-constant-literal-unsupported"
  else
    let inner = String.sub text 4 (len - 5) in
    match String.index_opt inner ',' with
    | None -> Error "official-irsource-pad-literal-malformed"
    | Some comma -> (
        let width_text = String.sub inner 0 comma in
        let literal_text =
          String.sub inner (comma + 1) (String.length inner - comma - 1)
        in
        match parse_int_opt width_text with
        | None -> Error "official-irsource-pad-width-malformed"
        | Some declared_width when declared_width <> expected_width ->
            Error "official-irsource-pad-width-mismatch"
        | Some _ -> (
            match parse_simple_quoted_literal literal_text with
            | Error _ as err -> err
            | Ok literal ->
                let literal_len = String.length literal in
                if literal_len > expected_width then
                  Error "official-irsource-constant-overwide"
                else
                  Ok
                    (literal
                    ^ String.make (expected_width - literal_len) (Char.chr 0))
            ))

let parse_byte_constant ~expected_width = function
  | Some (`String text) when string_has_prefix ~prefix:"pad(" (trim_ascii text)
    -> parse_pad_literal ~expected_width text
  | Some (`String text) -> (
      match parse_simple_quoted_literal text with
      | Error _ as err -> err
      | Ok literal ->
          if String.length literal = expected_width then Ok literal
          else if String.length literal > expected_width then
            Error "official-irsource-constant-overwide"
          else Error "official-irsource-constant-width-mismatch")
  | Some _ -> Error "official-irsource-constant-json-unsupported"
  | None -> Error "official-irsource-constant-missing"

let parse_boolean_constant = function
  | Some (`Bool value) -> Ok value
  | Some (`String text) -> (
      match String.lowercase_ascii (String.trim text) with
      | "true" -> Ok true
      | "false" -> Ok false
      | "1" -> Ok true
      | "0" -> Ok false
      | _ -> Error "official-irsource-boolean-constant-malformed")
  | Some _ -> Error "official-irsource-boolean-constant-json-unsupported"
  | None -> Error "official-irsource-constant-missing"

let hex_of_bytes bytes =
  let buf = Buffer.create (String.length bytes * 2) in
  String.iter
    (fun ch -> Buffer.add_string buf (Printf.sprintf "%02X" (Char.code ch)))
    bytes;
  Buffer.contents buf

let all_decimal_digits text =
  let len = String.length text in
  len > 0
  &&
  let rec loop idx =
    idx = len
    ||
    let ch = text.[idx] in
    ch >= '0' && ch <= '9' && loop (idx + 1)
  in
  loop 0

let normalize_decimal_digits digits =
  let len = String.length digits in
  let rec first_nonzero idx =
    if idx >= len then None
    else if digits.[idx] = '0' then first_nonzero (idx + 1)
    else Some idx
  in
  match first_nonzero 0 with
  | None -> "0"
  | Some idx -> String.sub digits idx (len - idx)

let parse_uint_constant = function
  | Some (`Int value) when value >= 0 -> Ok (string_of_int value)
  | Some (`Int _) -> Error "official-irsource-uint-constant-negative"
  | Some (`Intlit text) | Some (`String text) ->
      let text = String.trim text in
      if string_has_prefix ~prefix:"-" text then
        Error "official-irsource-uint-constant-negative"
      else if all_decimal_digits text then Ok (normalize_decimal_digits text)
      else Error "official-irsource-uint-constant-malformed"
  | Some _ -> Error "official-irsource-uint-constant-json-unsupported"
  | None -> Error "official-irsource-constant-missing"

let parse_uint_literal_digits = function
  | Some (`Int value) when value >= 0 -> Ok (string_of_int value)
  | Some (`Int _) -> Error "official-irsource-uint-literal-negative"
  | Some (`Intlit text) | Some (`String text) ->
      let text = String.trim text in
      if string_has_prefix ~prefix:"-" text then
        Error "official-irsource-uint-literal-negative"
      else if all_decimal_digits text then Ok (normalize_decimal_digits text)
      else Error "official-irsource-uint-literal-malformed"
  | Some _ -> Error "official-irsource-uint-literal-json-unsupported"
  | None -> Error "official-irsource-literal-value-missing"

let parse_field_decimal ?(missing_reason = "official-irsource-constant-missing")
    ~negative_reason ~malformed_reason ~out_of_range_reason
    ~json_unsupported_reason = function
  | Some (`Int value) when value >= 0 -> Ok (string_of_int value)
  | Some (`Int _) -> Error negative_reason
  | Some (`Intlit text) | Some (`String text) ->
      let text = String.trim text in
      if string_has_prefix ~prefix:"-" text then Error negative_reason
      else (
        match Field_policy.normalized_decimal_string text with
        | None -> Error malformed_reason
        | Some digits ->
            if Field_policy.decimal_string_in_scalar_field_range digits then
              Ok digits
            else Error out_of_range_reason)
  | Some _ -> Error json_unsupported_reason
  | None -> Error missing_reason

let parse_field_constant =
  parse_field_decimal
    ~negative_reason:"official-irsource-field-constant-negative"
    ~malformed_reason:"official-irsource-field-constant-malformed"
    ~out_of_range_reason:"official-irsource-field-constant-out-of-range"
    ~json_unsupported_reason:"official-irsource-field-constant-json-unsupported"

let parse_field_literal =
  parse_field_decimal
    ~missing_reason:"official-irsource-literal-value-missing"
    ~negative_reason:"official-irsource-field-literal-negative"
    ~malformed_reason:"official-irsource-field-literal-malformed"
    ~out_of_range_reason:"official-irsource-field-literal-out-of-range"
    ~json_unsupported_reason:"official-irsource-field-literal-json-unsupported"

let decimal_divmod_small digits divisor =
  let quotient = Buffer.create (String.length digits) in
  let remainder = ref 0 in
  let started = ref false in
  String.iter
    (fun ch ->
      let value = (!remainder * 10) + (Char.code ch - Char.code '0') in
      let digit = value / divisor in
      remainder := value mod divisor;
      if digit <> 0 || !started then (
        Buffer.add_char quotient (Char.chr (Char.code '0' + digit));
        started := true))
    digits;
  let quotient =
    if Buffer.length quotient = 0 then "0" else Buffer.contents quotient
  in
  (quotient, !remainder)

(* Lane S: load_imm hex parses via Fr::from_le_bytes (zkir-wasm), so
   integer immediates must be little-endian. Big-endian here would
   misparse (e.g. u64 1 as 2^56) at every absolute boundary (transcript
   declares, input comparisons). *)
let decimal_to_fixed_width_bytes ~width digits =
  if width <= 0 then Error "official-irsource-uint-literal-width-invalid"
  else
    let digits = String.trim digits in
    if not (all_decimal_digits digits) then
      Error "official-irsource-uint-literal-malformed"
    else
      let rec loop quotient bytes =
        if quotient = "0" then Ok bytes
        else
          let next_quotient, byte = decimal_divmod_small quotient 256 in
          if List.length bytes >= width then
            Error "official-irsource-uint-literal-overwide"
          else loop next_quotient (bytes @ [ Char.chr byte ])
      in
      match loop (normalize_decimal_digits digits) [] with
      | Error _ as err -> err
      | Ok bytes ->
          let padding = width - List.length bytes in
          let buf = Buffer.create width in
          List.iter (Buffer.add_char buf) bytes;
          for _ = 1 to padding do
            Buffer.add_char buf (Char.chr 0)
          done;
          Ok (Buffer.contents buf)

let field_decimal_to_fixed_width_bytes ~context digits =
  match decimal_to_fixed_width_bytes ~width:32 digits with
  | Ok bytes -> Ok bytes
  | Error "official-irsource-uint-literal-malformed" ->
      Error ("official-irsource-field-" ^ context ^ "-malformed")
  | Error "official-irsource-uint-literal-overwide" ->
      Error ("official-irsource-field-" ^ context ^ "-overwide")
  | Error reason -> Error reason

let split_bytes_by_widths widths bytes =
  let total = List.fold_left ( + ) 0 widths in
  if total <> String.length bytes then
    Error "official-irsource-byte-scalarization-width-mismatch"
  else
    let _offset, chunks =
      List.fold_left
        (fun (offset, acc) width ->
          let chunk = String.sub bytes offset width in
          (offset + width, acc @ [ chunk ]))
        (0, []) widths
    in
    Ok chunks

type official_ir_source_candidate = {
  ir_source_ready : bool;
  ir_source_blockers : string list;
  ir_source_json : Yojson.Safe.t option;
  ir_source_text : string;
  ir_source_map : Yojson.Safe.t option;
  ir_source_path : string option;
  ir_source_map_path : string option;
  ir_source_instruction_count : int;
  ir_source_num_inputs : int;
}

let uint64_upper_bound = Z.shift_left Z.one 64

type uint_range = { uint_min : Z.t; uint_max : Z.t }

let uint_range_exact value = { uint_min = value; uint_max = value }

let uint_range_select left right =
  {
    uint_min = Z.min left.uint_min right.uint_min;
    uint_max = Z.max left.uint_max right.uint_max;
  }

let uint_range_intersect left right =
  let uint_min = Z.max left.uint_min right.uint_min in
  let uint_max = Z.min left.uint_max right.uint_max in
  if Z.gt uint_min uint_max then None else Some { uint_min; uint_max }

let uint_range_add left right =
  {
    uint_min = Z.add left.uint_min right.uint_min;
    uint_max = Z.add left.uint_max right.uint_max;
  }

let uint_range_add_delta range delta =
  { uint_min = Z.add range.uint_min delta; uint_max = Z.add range.uint_max delta }

let uint_range_subtract_delta range delta =
  { uint_min = Z.sub range.uint_min delta; uint_max = Z.sub range.uint_max delta }

let uint_range_subtract_one range =
  uint_range_subtract_delta range Z.one

let uint_range_positive_exact range =
  if Z.equal range.uint_min range.uint_max && Z.gt range.uint_min Z.zero then
    Some range.uint_min
  else None

let uint_range_is_uint64_safe range = Z.lt range.uint_max uint64_upper_bound

let uint_range_min_at_least value range = Z.geq range.uint_min value

let uint_range_cardinality_at_most limit range =
  let cardinality = Z.succ (Z.sub range.uint_max range.uint_min) in
  Z.leq cardinality (Z.of_int limit)

let uint_range_values range =
  let rec loop current acc =
    if Z.gt current range.uint_max then List.rev acc
    else loop (Z.succ current) (current :: acc)
  in
  loop range.uint_min []

type ir_source_emit_context = {
  mutable next_index : int;
  mutable instructions_rev : Yojson.Safe.t list;
  mutable instruction_mappings_rev : Yojson.Safe.t list;
  (* v3 destination log: per emitted instruction (same order as
     instructions_rev, newest first), the raw memory indices that
     instruction defines. Recorded at reserve/add time, read only on the
     explicit ir_major = 3 path for SSA naming and validation. The v2
     instruction and map JSON are untouched by this log. *)
  mutable pending_reserve_rev : int list list;
  mutable ir_source_dest_log_rev : int list list;
  mutable memory_layout_rev : Yojson.Safe.t list;
  mutable sequence : int;
  mutable skipped_operation_ids : string list;
  wire_indices : (string, int list) Hashtbl.t;
  wire_widths : (string, int list) Hashtbl.t;
  wire_uint_ranges : (string, uint_range) Hashtbl.t;
  wire_byte_constants : (string, string) Hashtbl.t;
  (* Lane S: transcript-binding model. When true, ledger reads bind via
     PublicInput ops, witness returns via PrivateInput ops, query programs
     are declared per transcript op, and num_inputs covers the input leg
     only (proof-server 8.0.3 binding rules; see collect_transcript_queries
     below). False preserves the legacy static-snapshot behavior
     bit-identically for pure/exotic circuits. *)
  mutable transcript_binding_model : bool;
  (* Lane S: assign instruction id -> written value memory indices, recorded
     at assign-lowering time so write-program declares pin each write's own
     values regardless of lowering order. *)
  write_value_indices : (string, int list) Hashtbl.t;
  (* Deferred scalar read id -> its transcript-provided result values. These
     bind the reference output directly after the preceding same-cell write,
     even when the ledger's write output has its own SSA wire. *)
  deferred_ledger_read_indices : (string, int list) Hashtbl.t;
  search_index_compacts : string list;
  mutable working_branch_selection_lowered : bool;
  mutable working_branch_search_selection_lowered : bool;
  mutable working_branch_unlowered_mutable_selection_seen : bool;
  (* R7 guard-range (M2): set when a reject-arm guard branch lowers to a
     genuine conditional assert (lower_branch_reject_guard_instruction or
     lower_branch_return_reject_instruction). Gates promotion of the
     perform-dynamic source-shape blockers: they lift only when the
     overflow trap was actually emitted, never by deletion. *)
  mutable reject_guard_assert_lowered : bool;
  mutable blockers : string list;
  (* MZK-O R9: dependency-driven worklist state. [wire_epochs] bumps on
     every per-wire fact write (indices/uint-range/byte-constant);
     [skipped_epoch] bumps on every effective skip-mark; [touched_rev]
     accumulates the wires read since the last clear. All internal;
     no schema surface. *)
  wire_epochs : (string, int) Hashtbl.t;
  mutable skipped_epoch : int;
  mutable touched_rev : string list;
  mutable ir_source_attempt_count : int;
  mutable ir_source_skip_count : int;
}

exception Ir_source_deferred

let make_ir_source_context ~num_inputs ~search_index_compacts =
  {
    next_index = num_inputs;
    instructions_rev = [];
    instruction_mappings_rev = [];
    pending_reserve_rev = [];
    ir_source_dest_log_rev = [];
    memory_layout_rev = [];
    sequence = 0;
    skipped_operation_ids = [];
    wire_indices = Hashtbl.create 32;
    wire_widths = Hashtbl.create 32;
    wire_uint_ranges = Hashtbl.create 32;
    wire_byte_constants = Hashtbl.create 32;
    transcript_binding_model = false;
    write_value_indices = Hashtbl.create 8;
    deferred_ledger_read_indices = Hashtbl.create 8;
    search_index_compacts;
    working_branch_selection_lowered = false;
    working_branch_search_selection_lowered = false;
    working_branch_unlowered_mutable_selection_seen = false;
    reject_guard_assert_lowered = false;
    blockers = [];
    wire_epochs = Hashtbl.create 32;
    skipped_epoch = 0;
    touched_rev = [];
    ir_source_attempt_count = 0;
    ir_source_skip_count = 0;
  }

let bump_wire_epoch ctx wire_id =
  let epoch =
    match Hashtbl.find_opt ctx.wire_epochs wire_id with
    | None -> 1
    | Some epoch -> epoch + 1
  in
  Hashtbl.replace ctx.wire_epochs wire_id epoch

let record_wire_touch ctx wire_id =
  ctx.touched_rev <- wire_id :: ctx.touched_rev

let add_ir_source_blocker ctx reason =
  if not (List.mem reason ctx.blockers) then
    ctx.blockers <- ctx.blockers @ [ reason ]

let add_ir_source_blocker_or_defer ctx = function
  | "official-irsource-wire-memory-unbound" -> raise Ir_source_deferred
  | reason -> add_ir_source_blocker ctx reason

let mark_operation_skipped ctx operation_id =
  if not (List.mem operation_id ctx.skipped_operation_ids) then (
    ctx.skipped_operation_ids <- ctx.skipped_operation_ids @ [ operation_id ];
    ctx.skipped_epoch <- ctx.skipped_epoch + 1)

let instruction_skipped ctx (instruction : instruction) =
  match instruction.operation_id with
  | Some operation_id -> List.mem operation_id ctx.skipped_operation_ids
  | None -> false

let reserve_memory_indices ctx count =
  let start = ctx.next_index in
  ctx.next_index <- ctx.next_index + count;
  let indices = List.init count (fun offset -> start + offset) in
  (* Stage the reservation for the destination log; the next emitted
     instruction drains it (see add_ir_source_instruction). *)
  ctx.pending_reserve_rev <- indices :: ctx.pending_reserve_rev;
  indices

let wire_layout_json ~binding_kind (wire : wire) widths indices =
  `Assoc
    [
      ("bindingKind", `String binding_kind);
      ("wireId", `String wire.wire_id);
      ("sourceKind", `String (source_kind_to_string wire.source_kind));
      ("role", opt_string_json (Option.map role_to_string wire.role));
      ("type", opt_string_json wire.typ);
      ("valueName", opt_string_json wire.value_name);
      ("sourceName", opt_string_json wire.source_name);
      ("expressionId", opt_string_json wire.expression_id);
      ("fieldIndices", json_int_list indices);
      ("fieldByteWidths", json_int_list widths);
      ("fieldBitWidths", json_int_list (field_bit_widths_for_wire wire widths));
    ]

let set_wire_memory ctx ~binding_kind circuit wire_id widths indices =
  bump_wire_epoch ctx wire_id;
  Hashtbl.replace ctx.wire_indices wire_id indices;
  Hashtbl.replace ctx.wire_widths wire_id widths;
  match wire_by_id_tables (dependency_tables circuit) wire_id with
  | None -> add_ir_source_blocker ctx "official-irsource-wire-unresolved"
  | Some wire ->
      ctx.memory_layout_rev <-
        wire_layout_json ~binding_kind wire widths indices
        :: ctx.memory_layout_rev

let set_wire_uint_range ctx wire_id range =
  bump_wire_epoch ctx wire_id;
  Hashtbl.replace ctx.wire_uint_ranges wire_id range

let set_wire_uint_exact ctx wire_id value =
  set_wire_uint_range ctx wire_id (uint_range_exact value)

let wire_uint_range ctx wire_id =
  record_wire_touch ctx wire_id;
  Hashtbl.find_opt ctx.wire_uint_ranges wire_id

let set_wire_byte_constant ctx wire_id bytes =
  bump_wire_epoch ctx wire_id;
  Hashtbl.replace ctx.wire_byte_constants wire_id bytes

let wire_byte_constant ctx wire_id =
  record_wire_touch ctx wire_id;
  Hashtbl.find_opt ctx.wire_byte_constants wire_id

let wire_memory ctx wire_id =
  record_wire_touch ctx wire_id;
  match Hashtbl.find_opt ctx.wire_indices wire_id with
  | Some indices -> Ok indices
  | None -> Error "official-irsource-wire-memory-unbound"

let wire_widths ctx circuit wire_id =
  record_wire_touch ctx wire_id;
  match Hashtbl.find_opt ctx.wire_widths wire_id with
  | Some widths -> Ok widths
  | None -> (
      match Hashtbl.find_opt (dependency_tables circuit).wires_by_id wire_id with
      | None -> Error "official-irsource-wire-unresolved"
      | Some wire -> (
          match field_byte_widths_for_type wire.typ with
          | Ok _ as ok -> ok
          | Error scalar_reason -> (
              (* Transcript-bound memo-miss vector fallback (Lane B fix for
                 the Lane S regression): under transcript binding, ledger
                 vector wires skip proof-input initialization, so no widths
                 are memoized; the scalar path reads only the (length-less)
                 type string and fails. Consult the wire record exactly as
                 the proof-input planner does. The fallback is gated on
                 vector-typed wires so scalar-typed wires — in particular
                 the Field-typed outputs owned by the scalarized-element /
                 Field-identity catches — observe byte-identical behavior.
                 Any fallback failure keeps the scalar reason, so
                 occurs-absent wires keep current errors and return-only
                 wires keep their dedicated blocker path untouched. *)
              match vector_element_type wire.typ with
              | None -> Error scalar_reason
              | Some _ -> (
                  match wire_vector_field_byte_widths wire with
                  | Ok _ as ok -> ok
                  | Error _ -> Error scalar_reason))))

let wire_widths_for_scalarized_vector_element_output ctx circuit wire_id
    element_type =
  match wire_widths ctx circuit wire_id with
  | Error "official-irsource-type-unsupported"
    when String.equal element_type "Field"
         && field_typed_wire circuit wire_id ->
      Ok native_field_identity_byte_widths
  | other -> other

let add_ir_source_instruction ?source_instruction ?output_kind ?output_wire_id
    ?output_value_name ?output_source_name ?output_type
    ?(mapping_fields = []) ctx instruction =
  ctx.sequence <- ctx.sequence + 1;
  ctx.instructions_rev <- instruction :: ctx.instructions_rev;
  (* Drain staged reservations into this instruction's destination slots,
     oldest first. Value ops reserve exactly once before emitting;
     annotation ops (constrain/assert/declare/skip/output) drain nothing. *)
  let dest =
    List.concat (List.rev ctx.pending_reserve_rev)
  in
  ctx.pending_reserve_rev <- [];
  ctx.ir_source_dest_log_rev <- dest :: ctx.ir_source_dest_log_rev;
  let source_instruction_id, wire_opcode, source_ref =
    match source_instruction with
    | None -> (`Null, `Null, `Null)
    | Some (source : instruction) ->
        ( opt_string_json (Some source.instruction_id),
          `String (opcode_to_string source.opcode),
          source_ref_field source )
  in
  ctx.instruction_mappings_rev <-
    `Assoc
      ([
         ("sequence", `Int ctx.sequence);
         ("irSourceInstructionIndex", `Int ctx.sequence);
         ("op", opt_string_json (json_string_value "op" instruction));
         ("sourceInstructionId", source_instruction_id);
         ("wireOpcode", wire_opcode);
         ("sourceInstructionRef", source_ref);
       ]
      @ opt_field "outputKind" output_kind
      @ opt_field "outputWireId" output_wire_id
      @ opt_field "outputValueName" output_value_name
      @ opt_field "outputSourceName" output_source_name
      @ opt_field "outputType" output_type
      @ mapping_fields
      @ [ ("irSourceInstruction", instruction) ])
    :: ctx.instruction_mappings_rev

let emit_load_imm ?source_instruction ctx imm =
  let index = reserve_memory_indices ctx 1 |> List.hd in
  add_ir_source_instruction ?source_instruction ctx
    (`Assoc [ ("op", `String "load_imm"); ("imm", `String imm) ]);
  index

let emit_uint64_imm ?source_instruction ctx value =
  match decimal_to_fixed_width_bytes ~width:8 (string_of_int value) with
  | Error reason -> Error reason
  | Ok bytes ->
      Ok (emit_load_imm ?source_instruction ctx (hex_of_bytes bytes))

let emit_uint64_z_imm ?source_instruction ctx value =
  match decimal_to_fixed_width_bytes ~width:8 (Z.to_string value) with
  | Error reason -> Error reason
  | Ok bytes ->
      Ok (emit_load_imm ?source_instruction ctx (hex_of_bytes bytes))

let emit_copy ?source_instruction ctx var =
  let index = reserve_memory_indices ctx 1 |> List.hd in
  add_ir_source_instruction ?source_instruction ctx
    (`Assoc [ ("op", `String "copy"); ("var", `Int var) ]);
  index

(* Lane S: transcript input ops. [guard] is None (JSON null) for
   unconditional consumption, matching compactc's emitted shape. *)
let emit_public_input ?source_instruction ctx guard =
  let index = reserve_memory_indices ctx 1 |> List.hd in
  add_ir_source_instruction ?source_instruction ctx
    (`Assoc
      [
        ("op", `String "public_input");
        ("guard", match guard with None -> `Null | Some var -> `Int var);
      ]);
  index

let emit_private_input ?source_instruction ctx guard =
  let index = reserve_memory_indices ctx 1 |> List.hd in
  add_ir_source_instruction ?source_instruction ctx
    (`Assoc
      [
        ("op", `String "private_input");
        ("guard", match guard with None -> `Null | Some var -> `Int var);
      ]);
  index

let emit_cond_select ?source_instruction ctx ~bit ~a ~b =
  let index = reserve_memory_indices ctx 1 |> List.hd in
  add_ir_source_instruction ?source_instruction ctx
    (`Assoc
      [
        ("op", `String "cond_select");
        ("bit", `Int bit);
        ("a", `Int a);
        ("b", `Int b);
      ]);
  index

let emit_test_eq ?source_instruction ctx ~a ~b =
  let index = reserve_memory_indices ctx 1 |> List.hd in
  add_ir_source_instruction ?source_instruction ctx
    (`Assoc [ ("op", `String "test_eq"); ("a", `Int a); ("b", `Int b) ]);
  index

let emit_not ?source_instruction ctx ~a =
  let index = reserve_memory_indices ctx 1 |> List.hd in
  add_ir_source_instruction ?source_instruction ctx
    (`Assoc [ ("op", `String "not"); ("a", `Int a) ]);
  index

(* R7 guard-range (M3): field arithmetic used ONLY under the exact-or-abort
   pin (lower_exact_uint_arithmetic_instruction): the result wire always
   gets constrain_bits to the declared Uint width, so overflow aborts. *)
let emit_add ?source_instruction ctx ~a ~b =
  let index = reserve_memory_indices ctx 1 |> List.hd in
  add_ir_source_instruction ?source_instruction ctx
    (`Assoc [ ("op", `String "add"); ("a", `Int a); ("b", `Int b) ]);
  index

let emit_neg ?source_instruction ctx ~a =
  let index = reserve_memory_indices ctx 1 |> List.hd in
  add_ir_source_instruction ?source_instruction ctx
    (`Assoc [ ("op", `String "neg"); ("a", `Int a) ]);
  index

let emit_mul ?source_instruction ctx ~a ~b =
  let index = reserve_memory_indices ctx 1 |> List.hd in
  add_ir_source_instruction ?source_instruction ctx
    (`Assoc [ ("op", `String "mul"); ("a", `Int a); ("b", `Int b) ]);
  index

let emit_boolean_and ?source_instruction ctx indices =
  match indices with
  | [] -> Error "official-irsource-boolean-and-empty"
  | [ index ] -> Ok index
  | first :: rest ->
      let zero = emit_load_imm ?source_instruction ctx "00" in
      Ok
        (List.fold_left
           (fun acc index ->
             emit_cond_select ?source_instruction ctx ~bit:acc ~a:index ~b:zero)
           first rest)

let emit_boolean_or ?source_instruction ctx indices =
  match indices with
  | [] -> Error "official-irsource-boolean-or-empty"
  | [ index ] -> Ok index
  | first :: rest ->
      let one = emit_load_imm ?source_instruction ctx "01" in
      Ok
        (List.fold_left
           (fun acc index ->
             emit_cond_select ?source_instruction ctx ~bit:acc ~a:one ~b:index)
           first rest)

let emit_less_than ?source_instruction ctx ~a ~b ~bits =
  let index = reserve_memory_indices ctx 1 |> List.hd in
  add_ir_source_instruction ?source_instruction ctx
    (`Assoc
      [
        ("op", `String "less_than");
        ("a", `Int a);
        ("b", `Int b);
        ("bits", `Int bits);
      ]);
  index

let emit_constrain_bits ctx var bits =
  add_ir_source_instruction ctx
    (`Assoc
      [ ("op", `String "constrain_bits"); ("var", `Int var); ("bits", `Int bits) ])

let emit_wire_constrain_bits ctx (wire : wire) widths indices =
  let bit_widths = field_bit_widths_for_wire wire widths in
  if List.length indices <> List.length bit_widths then
    add_ir_source_blocker ctx
      "official-irsource-wire-bit-width-cardinality-mismatch"
  else
    List.iter2
      (fun index bits -> emit_constrain_bits ctx index bits)
      indices bit_widths

let emit_assert ?source_instruction ctx cond =
  add_ir_source_instruction ?source_instruction ctx
    (`Assoc [ ("op", `String "assert"); ("cond", `Int cond) ])

let emit_declare_pub_input ctx var =
  add_ir_source_instruction ctx
    (`Assoc [ ("op", `String "declare_pub_input"); ("var", `Int var) ])

let emit_pi_skip ctx guard count =
  add_ir_source_instruction ctx
    (`Assoc
      [
        ("op", `String "pi_skip");
        ("guard", `Int guard);
        ("count", `Int count);
      ])

let emit_persistent_hash ?source_instruction ctx ~alignment ~inputs
    ~output_count =
  let outputs = reserve_memory_indices ctx output_count in
  add_ir_source_instruction ?source_instruction ctx
    (`Assoc
      [
        ("op", `String "persistent_hash");
        ("alignment", `List alignment);
        ("inputs", json_int_list inputs);
      ]);
  outputs

let emit_output ?source_instruction ?output_kind ?output_wire_id
    ?output_value_name ?output_source_name ?output_type ?mapping_fields ctx
    var =
  add_ir_source_instruction ?source_instruction ?output_kind ?output_wire_id
    ?output_value_name ?output_source_name ?output_type ?mapping_fields ctx
    (`Assoc [ ("op", `String "output"); ("var", `Int var) ])

let emit_output_for_wire ?source_instruction ~output_kind ctx (wire : wire) var
    =
  emit_output ?source_instruction ~output_kind ~output_wire_id:wire.wire_id
    ?output_value_name:wire.value_name ?output_source_name:wire.source_name
    ?output_type:wire.typ ctx var

let alignment_json_for_type typ =
  match bytes_width_of_type (Some typ) with
  | Some width ->
      Ok
        (`Assoc
          [
            ("tag", `String "atom");
            ( "value",
              `Assoc [ ("tag", `String "bytes"); ("length", `Int width) ] );
          ])
  | None -> Error "official-irsource-alignment-type-unsupported"

let hash_alignment_json_for_type typ =
  let width =
    match bytes_width_of_type typ with
    | Some width -> Some width
    | None -> (
        match uint_bits_of_type typ with
        | Some bits -> Some (bits / 8)
        | None -> ( match typ with Some "Boolean" -> Some 1 | _ -> None))
  in
  match width with
  | Some width ->
      Ok
        (`Assoc
          [
            ("tag", `String "atom");
            ( "value",
              `Assoc [ ("tag", `String "bytes"); ("length", `Int width) ] );
          ])
  | None -> Error "official-irsource-hash-alignment-type-unsupported"

let map_snapshot_commitment_binding_kind =
  "map-lookup-snapshot-commitment-proof-input"

let map_snapshot_commitment_digest_algorithm =
  "sha256-adapter-map-snapshot-commitment-v1"

let map_snapshot_commitment_type = "Bytes<32>"

let map_snapshot_commitment_widths = [ 1; 31 ]

let map_selected_entry_commitment_binding_kind =
  "map-lookup-selected-entry-commitment-proof-input"

let map_selected_entry_commitment_digest_algorithm =
  "persistent-hash-selected-key-value-v1"

let map_selected_entry_commitment_type = "Bytes<32>"

let map_selected_entry_commitment_widths = [ 1; 31 ]

let map_membership_proof_binding_kind = "map-lookup-membership-proof"

let map_membership_proof_status =
  "adapter-membership-proof-witness-input-materialized"

let map_membership_proof_semantic_blocker =
  "official-irsource-map-lookup-membership-proof-constraints-not-lowered"

let map_membership_proof_semantic_status =
  "blocked-official-map-membership-proof-constraints-not-lowered"

let map_membership_proof_contract_status =
  "adapter-derived-membership-proof-witness-awaiting-replay"

let map_membership_proof_type = "Bytes<32>"

let map_membership_proof_widths = [ 1; 31 ]

let map_selected_value_membership_binding_kind =
  "map-lookup-selected-value-membership-binding"

let map_selected_value_membership_binding_status =
  "adapter-selected-value-membership-binding-witness-input-materialized"

let map_selected_value_membership_binding_contract_status =
  "adapter-derived-selected-value-membership-binding-witness-awaiting-replay"

let map_selected_value_membership_binding_semantic_blocker =
  "official-irsource-map-lookup-selected-value-membership-binding-constraints-not-lowered"

let map_selected_value_membership_binding_semantic_status =
  "blocked-official-selected-value-membership-binding-constraints-not-lowered"

let map_selected_value_membership_binding_hash_algorithm =
  "persistent-hash-selected-value-entry-membership-v1"

let map_selected_value_membership_binding_hash_status =
  "selected-value-entry-membership-hash-asserted-against-binding-witness"

let map_selected_value_membership_binding_assertion_failure_code =
  "official-irsource-map-lookup-selected-value-membership-binding-assertion-failed"

let map_selected_value_membership_binding_type = "Bytes<32>"

let map_selected_value_membership_binding_widths = [ 1; 31 ]

let data_constr_extraction_binding_kind =
  "data-constr-extraction-proof-input"

let data_constr_semantic_blocker =
  "official-irsource-data-constr-semantics-not-lowered"

let data_constr_semantic_blockers = [ data_constr_semantic_blocker ]

let data_constr_expected_argument_types = function
  | "data_constr_tag" -> Some [ "Field" ]
  | "data_constr_field_int" -> Some [ "Field"; "Uint<64>" ]
  | "data_constr_field_bytes" -> Some [ "Field"; "Uint<64>" ]
  | "data_constr_field_data" -> Some [ "Field"; "Uint<64>" ]
  | _ -> None

let data_constr_wire_type circuit wire_id =
  match wire_by_id_tables (dependency_tables circuit) wire_id with
  | None -> None
  | Some wire -> wire.typ

let data_constr_payload_argument_wire_ids payload =
  assoc_string_list "argumentExpressionInputWireIds" payload

let data_constr_result_type payload circuit output_wire_id =
  match json_string_value "expressionType" payload with
  | Some _ as typ -> typ
  | None -> data_constr_wire_type circuit output_wire_id

let data_constr_result_widths function_name result_type =
  match (function_name, result_type) with
  | ("data_constr_tag" | "data_constr_field_int"), Some "Uint<64>" ->
      field_byte_widths_for_type result_type
  | "data_constr_field_bytes", Some typ
    when Option.is_some (bytes_width_of_type (Some typ)) ->
      field_byte_widths_for_type result_type
  | "data_constr_field_data", Some "Field" ->
      Error "official-irsource-data-constr-result-type-unsupported"
  | _, None -> Error "official-irsource-data-constr-result-type-missing"
  | _ -> Error "official-irsource-data-constr-result-type-mismatch"

let data_constr_argument_types_match circuit argument_wire_ids
    expected_argument_types =
  List.length argument_wire_ids = List.length expected_argument_types
  &&
  try
    List.for_all2
      (fun wire_id expected_type ->
        data_constr_wire_type circuit wire_id = Some expected_type)
      argument_wire_ids expected_argument_types
  with Invalid_argument _ -> false

let raw_data_wire_is_data_constr_extraction_input circuit wire_id =
  raw_data_wire_id circuit wire_id
  &&
  (circuit.instructions
  |> List.exists (fun (instruction : instruction) ->
         match (instruction.opcode, instruction.encoder_payload) with
         | Expr_data_constr_call, Some payload ->
             data_constr_payload_argument_wire_ids payload
             |> List.exists (String.equal wire_id)
         | _ -> false))

let data_constr_extraction_inputs circuit =
  circuit.instructions
  |> List.filter_map (fun (instruction : instruction) ->
         match (instruction.opcode, instruction.encoder_payload) with
         | Expr_data_constr_call, Some payload -> (
             match
               ( json_string_value "functionName" payload,
                 json_string_value "outputExpressionWireId" payload )
             with
             | Some function_name, Some output_wire_id -> (
                 match data_constr_expected_argument_types function_name with
                 | None -> None
                 | Some expected_argument_types ->
                     let argument_wire_ids =
                       data_constr_payload_argument_wire_ids payload
                     in
                     let result_type =
                       data_constr_result_type payload circuit output_wire_id
                     in
                     let output_type = data_constr_wire_type circuit output_wire_id in
                     let output_type_matches =
                       match output_type with
                       | None -> true
                       | Some _ -> output_type = result_type
                     in
                     if
                       argument_wire_ids = instruction.input_wire_ids
                       && instruction.output_wire_ids = [ output_wire_id ]
                       && data_constr_argument_types_match circuit
                            argument_wire_ids expected_argument_types
                       && output_type_matches
                     then
                       match data_constr_result_widths function_name result_type with
                       | Ok widths ->
                           Some
                             ( instruction.instruction_id,
                               function_name,
                               output_wire_id,
                               result_type,
                               widths )
                       | Error _ -> None
                     else None)
             | _ -> None)
         | _ -> None)

let host_call_callback_name payload =
  match json_string_value "compactTarget" payload with
  | Some _ as value -> value
  | None -> (
      match json_string_value "callbackName" payload with
      | Some _ as value -> value
      | None -> json_string_value "target" payload)

let witness_callback_return_inputs circuit =
  circuit.instructions
  |> List.filter_map (fun (instruction : instruction) ->
         match (instruction.opcode, instruction.encoder_payload) with
         | Wire_host_call, Some payload -> (
             match json_string_value "returningValueOutputWireId" payload with
             | None -> None
             | Some output_wire_id
               when not
                      (List.mem output_wire_id
                         circuit.witness_callback_return_wire_ids) ->
                 None
             | Some output_wire_id ->
                 let return_type =
                   match assoc "returning" payload with
                   | Some (`Assoc fields) -> (
                       match List.assoc_opt "type" fields with
                       | Some (`String typ) -> Some typ
                       | _ -> (
                           match wire_by_id_tables (dependency_tables circuit) output_wire_id with
                           | Some wire -> wire.typ
                           | None -> None))
                   | _ -> (
                       match wire_by_id_tables (dependency_tables circuit) output_wire_id with
                       | Some wire -> wire.typ
                       | None -> None)
                 in
                 match field_byte_widths_for_type return_type with
                 | Ok widths ->
                     Some
                       ( instruction.instruction_id,
                         host_call_callback_name payload,
                         output_wire_id,
                         return_type,
                         widths )
                 | Error _ -> None)
         | _ -> None)

let map_lookup_selected_value_inputs circuit =
  circuit.instructions
  |> List.filter_map (fun (instruction : instruction) ->
         match (instruction.opcode, instruction.encoder_payload) with
         | Expr_map_lookup, Some payload -> (
             match json_string_value "outputExpressionWireId" payload with
             | None -> None
             | Some output_wire_id ->
                 let value_type =
                   match json_string_value "expressionType" payload with
                   | Some _ as typ -> typ
                   | None -> (
                       match wire_by_id_tables (dependency_tables circuit) output_wire_id with
                       | Some wire -> wire.typ
                       | None -> None)
                 in
                 match field_byte_widths_for_type value_type with
                 | Ok widths ->
                     Some
                       (instruction.instruction_id, output_wire_id, value_type, widths)
                 | Error _ -> None)
         | _ -> None)

let map_lookup_snapshot_commitment_inputs circuit =
  circuit.instructions
  |> List.filter_map (fun (instruction : instruction) ->
         match (instruction.opcode, instruction.encoder_payload) with
         | Expr_map_lookup, Some payload -> (
             match
               ( json_string_value "mapInputWireId" payload,
                 json_string_value "keyInputWireId" payload,
                 json_string_value "outputExpressionWireId" payload )
             with
             | Some map_wire_id, Some key_wire_id, Some output_wire_id -> (
                 let map_type = json_string_value "mapType" payload in
                 let key_type =
                   match json_string_value "keyType" payload with
                   | Some _ as typ -> typ
                   | None -> (
                       match wire_by_id_tables (dependency_tables circuit) key_wire_id with
                       | Some wire -> wire.typ
                       | None -> None)
                 in
                 let expression_type =
                   match json_string_value "expressionType" payload with
                   | Some _ as typ -> typ
                   | None -> (
                       match wire_by_id_tables (dependency_tables circuit) output_wire_id with
                       | Some wire -> wire.typ
                       | None -> None)
                 in
                 match map_type_parts map_type with
                 | Some (declared_key_type, declared_value_type)
                   when Some declared_key_type = key_type
                        && Some declared_value_type = expression_type -> (
                     match wire_by_id_tables (dependency_tables circuit) map_wire_id with
                     | Some wire when map_shaped_type wire.typ -> (
                         match
                           ( field_byte_widths_for_type key_type,
                             field_byte_widths_for_type expression_type )
                         with
                         | Ok _, Ok _ ->
                             Some
                               ( instruction.instruction_id,
                                 map_wire_id,
                                 map_snapshot_commitment_widths )
                         | _ -> None)
                     | _ -> None)
                 | _ -> None)
             | _ -> None)
         | _ -> None)

let map_lookup_selected_entry_commitment_inputs circuit =
  circuit.instructions
  |> List.filter_map (fun (instruction : instruction) ->
         match (instruction.opcode, instruction.encoder_payload) with
         | Expr_map_lookup, Some payload -> (
             match
               ( json_string_value "mapInputWireId" payload,
                 json_string_value "keyInputWireId" payload,
                 json_string_value "outputExpressionWireId" payload )
             with
             | Some map_wire_id, Some key_wire_id, Some output_wire_id -> (
                 let map_type = json_string_value "mapType" payload in
                 let key_type =
                   match json_string_value "keyType" payload with
                   | Some _ as typ -> typ
                   | None -> (
                       match wire_by_id_tables (dependency_tables circuit) key_wire_id with
                       | Some wire -> wire.typ
                       | None -> None)
                 in
                 let expression_type =
                   match json_string_value "expressionType" payload with
                   | Some _ as typ -> typ
                   | None -> (
                       match wire_by_id_tables (dependency_tables circuit) output_wire_id with
                       | Some wire -> wire.typ
                       | None -> None)
                 in
                 match map_type_parts map_type with
                 | Some (declared_key_type, declared_value_type)
                   when Some declared_key_type = key_type
                        && Some declared_value_type = expression_type -> (
                     match wire_by_id_tables (dependency_tables circuit) map_wire_id with
                     | Some wire when map_shaped_type wire.typ -> (
                         match
                           ( field_byte_widths_for_type key_type,
                             field_byte_widths_for_type expression_type )
                         with
                         | Ok key_widths, Ok value_widths ->
                             Some
                               ( instruction.instruction_id,
                                 map_wire_id,
                                 key_wire_id,
                                 output_wire_id,
                                 key_type,
                                 expression_type,
                                 key_widths,
                                 value_widths,
                                 map_selected_entry_commitment_widths )
                         | _ -> None)
                     | _ -> None)
                 | _ -> None)
             | _ -> None)
         | _ -> None)

let map_lookup_membership_proof_inputs circuit =
  map_lookup_selected_entry_commitment_inputs circuit
  |> List.map
       (fun
         ( instruction_id,
           map_wire_id,
           key_wire_id,
           output_wire_id,
           _key_type,
           _value_type,
           _key_widths,
           _value_widths,
           _commitment_widths )
       ->
       ( instruction_id,
         map_wire_id,
         key_wire_id,
         output_wire_id,
         map_membership_proof_widths ))

let map_lookup_selected_value_membership_binding_inputs circuit =
  map_lookup_selected_entry_commitment_inputs circuit
  |> List.map
       (fun
         ( instruction_id,
           map_wire_id,
           key_wire_id,
           output_wire_id,
           _key_type,
           _value_type,
           _key_widths,
           _value_widths,
           _commitment_widths )
       ->
       ( instruction_id,
         map_wire_id,
         key_wire_id,
         output_wire_id,
         map_selected_value_membership_binding_widths ))

(* DEF-E-20: the proof-input slot plan for a wire must be computed exactly
   once. The count side (num_inputs) and the allocation side
   (initialize_wire) used to mirror these arms in two hand-written lists
   that drifted: for a host call returning Bytes<N> consumed only via
   byte-split receivers the count charged the chunked widths while the
   allocator charged per-byte widths, so ctx.next_index was seeded low and
   later allocations aliased live inputs. *)
type wire_proof_input_plan =
  | Wire_no_slots
  | Wire_blocked of string
  | Wire_widths of int list * string option

let wire_proof_input_plan ~public circuit (wire : wire) : wire_proof_input_plan =
  if vector_public_input_static_length_only circuit wire.wire_id then Wire_no_slots
  else if fixed_bytes_public_input_byte_split_only circuit wire.wire_id then
    (match bytes_width_of_type wire.typ with
    | None -> Wire_blocked "official-irsource-byte-split-source-type-unsupported"
    | Some width ->
        Wire_widths
          ( single_byte_field_widths width,
            Some "public-input-byte-split" ))
  else if vector_public_input_supported_collection_only circuit wire.wire_id then
    (match wire_vector_field_byte_widths wire with
    | Error reason -> Wire_blocked reason
    | Ok widths -> Wire_widths (widths, None))
  else if vector_public_input_return_only circuit wire.wire_id then
    (match wire_vector_return_field_byte_widths wire with
    | Error reason -> Wire_blocked reason
    | Ok widths -> Wire_widths (widths, None))
  else if map_shaped_type wire.typ then
    (* MAP-OF boundaries are non-scalar proof objects. They never take
       scalar public-input slots: map reads/inserts wire through the
       transcript op programs (Lane M2b/E3), which address the map by
       ledger cell index. *)
    Wire_no_slots
  else if
    public
    && (field_public_input_native_only circuit wire.wire_id
       || raw_data_public_input_map_insert_value_only circuit wire.wire_id)
  then
    Wire_widths (native_field_identity_byte_widths, None)
  else if raw_data_wire wire then
    if raw_data_wire_is_data_constr_extraction_input circuit wire.wire_id then
      Wire_no_slots
    else Wire_blocked data_boundary_semantics_blocker
  else
    (match field_byte_widths_for_type wire.typ with
    | Error reason -> Wire_blocked reason
    | Ok widths -> Wire_widths (widths, None))

let wire_proof_input_plan_widths ~public circuit wire_id =
  match wire_by_id_tables (dependency_tables circuit) wire_id with
  | None -> None
  | Some wire -> (
      match wire_proof_input_plan ~public circuit wire with
      | Wire_widths (widths, _binding) -> Some widths
      | Wire_no_slots | Wire_blocked _ -> None)

let initialize_proof_inputs ctx circuit =
  let next_input_index = ref 0 in
  let public_input_indices = ref [] in
  let allocate_input_indices widths =
    List.map
      (fun _ ->
        let index = !next_input_index in
        incr next_input_index;
        index)
      widths
  in
  let initialize_wire ~binding_kind ~public wire_id =
    match wire_by_id_tables (dependency_tables circuit) wire_id with
    | None -> add_ir_source_blocker ctx "official-irsource-proof-input-unresolved"
    | Some wire -> (
        match wire_proof_input_plan ~public circuit wire with
        | Wire_blocked reason -> add_ir_source_blocker ctx reason
        | Wire_no_slots -> ()
        | Wire_widths (widths, binding_override) ->
            let binding_kind =
              Option.value binding_override ~default:binding_kind
            in
            let indices = allocate_input_indices widths in
            set_wire_memory ctx ~binding_kind circuit wire_id widths indices;
            emit_wire_constrain_bits ctx wire widths indices;
            if public then
              public_input_indices := !public_input_indices @ indices)
  in
  let initialize_witness_callback_return
      (_instruction_id, _callback_name, output_wire_id, _return_type, _widths) =
    initialize_wire ~binding_kind:"witness-callback-return-private-input"
      ~public:false output_wire_id
  in
  let initialize_data_constr_extraction
      (_instruction_id, _function_name, output_wire_id, _result_type, widths)
      =
    let indices = allocate_input_indices widths in
    set_wire_memory ctx ~binding_kind:data_constr_extraction_binding_kind
      circuit output_wire_id widths indices;
    List.iter2
      (fun index width -> emit_constrain_bits ctx index (width * 8))
      indices widths
  in
  List.iter
    (initialize_wire ~binding_kind:"public-input" ~public:true)
    circuit.public_input_wire_ids;
  (* Lane S: under transcript binding, ledger reads bind via PublicInput
     ops and witness returns via PrivateInput ops in the skeleton
     prologue — never as static input slots (the preimage carries them
     in transcript vectors, not in the input leg). *)
  if not ctx.transcript_binding_model then (
    List.iter
      (initialize_wire ~binding_kind:"ledger-snapshot" ~public:true)
      circuit.ledger_read_wire_ids;
    List.iter initialize_witness_callback_return
      (witness_callback_return_inputs circuit));
  List.iter initialize_data_constr_extraction
    (data_constr_extraction_inputs circuit);
  (* Lane S: the legacy snapshot declare block is replaced by the
     transcript skeleton (prologue + epilogue) under transcript binding. *)
  if (not ctx.transcript_binding_model) && !public_input_indices <> [] then (
    let guard = emit_load_imm ctx "01" in
    List.iter (fun index -> emit_declare_pub_input ctx index) !public_input_indices;
    emit_pi_skip ctx guard (List.length !public_input_indices));
  !next_input_index

(* R7 guard-range (M4 seed fix): a working-role wire carrying a VALUE-clause
   constant with NO producer (the R7 unroller's loop seeds, e.g. IDX VALUE 0)
   is bound at init exactly like a Constant wire. Both oracles agree this is
   the wire's value: Lane E initializes working storage from declarations,
   and the compact route declares the VALUE as the initializer. The
   producer-less gate is load-bearing: a produced wire's binding belongs to
   its producer (pre-binding would alias it). Working wires without a
   constant, or with a producer, are untouched and still fail closed.
   Seed binding NEVER blocks: if the seed constant is unparseable (e.g. a
   structured OCCURS default), binding is skipped and the wire stays
   unbound — exactly the pre-fix behavior (refused only if read). This is
   sound because every error path below is emission-free (bind_* and
   set_wire_memory run only under Ok); dropping seed-induced blockers
   therefore restores the old state precisely. *)
type constant_wire_mode = Bind_constant | Bind_seed | Bind_skip

let constant_wire_mode circuit (wire : wire) =
  match wire.role with
  (* Wave 1B D3: a Constant-role wire with a producer must never be
     bound to its VALUE initializer — the producer's value wins.
     Producer-less constants bind as before. *)
  | Some Constant ->
      if wire_producers circuit wire.wire_id = [] then Bind_constant
      else Bind_skip
  | Some Working -> (
      match wire.constant_value with
      | None -> Bind_skip
      | Some _ ->
          if wire_producers circuit wire.wire_id = [] then Bind_seed
          else Bind_skip)
  | _ -> Bind_skip

let initialize_constant_wire ctx circuit (wire : wire) =
  let bind () =
    (
      let bind_scalar_bytes width bytes =
        let index = emit_load_imm ctx (hex_of_bytes bytes) in
        set_wire_memory ctx ~binding_kind:"constant" circuit wire.wire_id
          [ width ] [ index ]
      in
      let bind_chunked_bytes widths bytes =
        match split_bytes_by_widths widths bytes with
        | Error reason -> add_ir_source_blocker ctx reason
        | Ok chunks ->
            let indices =
              List.map
                (fun chunk -> emit_load_imm ctx (hex_of_bytes chunk))
                chunks
            in
            set_wire_memory ctx ~binding_kind:"constant" circuit wire.wire_id
              widths indices
      in
      match wire.typ with
      | Some "Boolean" -> (
          match parse_boolean_constant wire.constant_value with
          | Error reason -> add_ir_source_blocker ctx reason
          | Ok value ->
              bind_scalar_bytes 1
                (String.make 1 (Char.chr (if value then 1 else 0))))
      | Some "Field" when raw_data_wire wire ->
          add_ir_source_blocker ctx data_boundary_semantics_blocker
      | Some "Field" -> (
          match parse_field_constant wire.constant_value with
          | Error reason -> add_ir_source_blocker ctx reason
          | Ok digits -> (
              match field_decimal_to_fixed_width_bytes ~context:"constant" digits with
              | Error reason -> add_ir_source_blocker ctx reason
              | Ok bytes -> bind_scalar_bytes 32 bytes))
      | Some typ -> (
          match uint_bits_of_type (Some typ) with
          | Some bits -> (
              let width = bits / 8 in
              match parse_uint_constant wire.constant_value with
              | Error reason -> add_ir_source_blocker ctx reason
              | Ok digits -> (
                  match decimal_to_fixed_width_bytes ~width digits with
                  | Error "official-irsource-uint-literal-width-invalid" ->
                      add_ir_source_blocker ctx
                        "official-irsource-uint-constant-width-invalid"
                  | Error "official-irsource-uint-literal-malformed" ->
                      add_ir_source_blocker ctx
                        "official-irsource-uint-constant-malformed"
                  | Error "official-irsource-uint-literal-overwide" ->
                      add_ir_source_blocker ctx
                        "official-irsource-uint-constant-overwide"
                  | Error reason -> add_ir_source_blocker ctx reason
                  | Ok bytes ->
                      bind_scalar_bytes width bytes;
                      set_wire_uint_exact ctx wire.wire_id (Z.of_string digits)))
          | None -> (
              match bytes_width_of_type (Some typ) with
              | None ->
                  add_ir_source_blocker ctx
                    "official-irsource-constant-type-unsupported"
              | Some width -> (
                  match field_byte_widths_for_bytes width with
                  | Error reason -> add_ir_source_blocker ctx reason
                  | Ok widths -> (
                      match
                        parse_byte_constant ~expected_width:width
                          wire.constant_value
                      with
                      | Error reason -> add_ir_source_blocker ctx reason
                      | Ok bytes ->
                          bind_chunked_bytes widths bytes;
                          set_wire_byte_constant ctx wire.wire_id bytes))))
      | None ->
          add_ir_source_blocker ctx
            "official-irsource-constant-type-unsupported")
  in
  match constant_wire_mode circuit wire with
  | Bind_skip -> ()
  | Bind_constant -> bind ()
  | Bind_seed ->
      let blockers_before = List.length ctx.blockers in
      bind ();
      if List.length ctx.blockers > blockers_before then
        ctx.blockers <-
          List.filteri
            (fun index _ -> index < blockers_before)
            ctx.blockers

let initialize_constants ctx circuit =
  List.iter (initialize_constant_wire ctx circuit) circuit.wires

let lower_reference_instruction ctx circuit instruction =
  match instruction.encoder_payload with
  | Some _ when vector_reference_static_length_only circuit instruction -> ()
  | Some _
    when Hashtbl.mem ctx.deferred_ledger_read_indices
           instruction.instruction_id -> ()
  | Some payload -> (
      let source_wire_id =
        match json_string_value "sourceValueWireId" payload with
        | Some id -> Some id
        | None -> List.nth_opt instruction.input_wire_ids 0
      in
      let output_wire_id =
        match json_string_value "outputExpressionWireId" payload with
        | Some id -> Some id
        | None -> List.nth_opt instruction.output_wire_ids 0
      in
      match (source_wire_id, output_wire_id) with
      | Some source_wire_id, Some output_wire_id -> (
          (* Lane M2b/E3: a reference to a map-shaped wire aliases the
             ledger map for a map read/insert. Maps carry no scalar
             memory (Wire_no_slots) — the transcript op programs address
             the map by ledger cell index — so there is nothing to
             copy; skipping keeps the alias wire unbound by design. *)
          match wire_by_id_tables (dependency_tables circuit) source_wire_id with
          | Some wire when map_shaped_type wire.typ -> ()
          | _ -> (
          match
            ( wire_memory ctx source_wire_id,
              wire_widths ctx circuit source_wire_id )
          with
          | Ok source_indices, Ok widths ->
              let output_indices =
                List.map
                  (fun source_index ->
                    emit_copy ~source_instruction:instruction ctx source_index)
                  source_indices
              in
              set_wire_memory ctx ~binding_kind:"expression-reference" circuit
                output_wire_id widths output_indices;
              (match wire_uint_range ctx source_wire_id with
              | Some range -> set_wire_uint_range ctx output_wire_id range
              | None -> ());
              (match wire_byte_constant ctx source_wire_id with
              | Some bytes -> set_wire_byte_constant ctx output_wire_id bytes
              | None -> ())
          | Error reason, _ | _, Error reason -> (
              match vector_public_input_return_blocker circuit source_wire_id with
              | Some blocker -> add_ir_source_blocker ctx blocker
              | None -> add_ir_source_blocker_or_defer ctx reason)))
      | _ -> add_ir_source_blocker ctx "official-irsource-reference-payload-missing")
  | None -> add_ir_source_blocker ctx "official-irsource-reference-payload-missing"

let lower_persistent_hash_instruction ctx circuit instruction =
  match instruction.encoder_payload with
  | Some payload -> (
      let type_arguments = assoc_string_list "typeArguments" payload in
      let input_wire_ids =
        assoc_string_list "argumentExpressionInputWireIds" payload
      in
      let output_wire_id =
        json_string_value "outputExpressionWireId" payload
      in
      let expression_type = json_string_value "expressionType" payload in
      match output_wire_id with
      | None ->
          add_ir_source_blocker ctx
            "official-irsource-persistent-hash-output-missing"
      | Some output_wire_id -> (
          let alignment_results = List.map alignment_json_for_type type_arguments in
          let alignment_blockers =
            alignment_results
            |> List.filter_map (function Error reason -> Some reason | _ -> None)
            |> unique_strings
          in
          List.iter (add_ir_source_blocker ctx) alignment_blockers;
          let alignment =
            alignment_results
            |> List.filter_map (function Ok json -> Some json | _ -> None)
          in
          let input_indices_results =
            List.map (wire_memory ctx) input_wire_ids
          in
          let input_blockers =
            input_indices_results
            |> List.filter_map (function Error reason -> Some reason | _ -> None)
            |> unique_strings
          in
          if List.mem "official-irsource-wire-memory-unbound" input_blockers
          then raise Ir_source_deferred;
          List.iter (add_ir_source_blocker ctx) input_blockers;
          match field_byte_widths_for_type expression_type with
          | Error reason -> add_ir_source_blocker ctx reason
          | Ok output_widths ->
              if alignment_blockers <> [] || input_blockers <> [] then ()
              else
                let input_indices =
                  input_indices_results
                  |> List.concat_map (function Ok indices -> indices | Error _ -> [])
                in
                let output_indices =
                  emit_persistent_hash ~source_instruction:instruction ctx
                    ~alignment ~inputs:input_indices
                    ~output_count:(List.length output_widths)
                in
                set_wire_memory ctx ~binding_kind:"persistent-hash-output"
                  circuit output_wire_id output_widths output_indices))
  | None ->
      add_ir_source_blocker ctx "official-irsource-persistent-hash-payload-missing"

let wire_type circuit wire_id =
  match wire_by_id_tables (dependency_tables circuit) wire_id with
  | None -> None
  | Some wire -> wire.typ

let lower_function_call_instruction ctx circuit instruction =
  match instruction.encoder_payload with
  | None ->
      add_ir_source_blocker ctx "official-irsource-function-call-payload-missing"
  | Some payload -> (
      match
        ( json_string_value "functionName" payload,
          assoc_string_list "argumentExpressionInputWireIds" payload,
          assoc_string_list "valueDependencyWireIds" payload,
          json_string_value "expressionType" payload,
          json_string_value "outputExpressionWireId" payload )
      with
      | None, _, _, _, _ ->
          add_ir_source_blocker ctx "official-irsource-function-call-name-missing"
      | _, _, _, _, None ->
          add_ir_source_blocker ctx "official-irsource-function-call-output-missing"
      | Some function_name, argument_wire_ids, _value_dependency_wire_ids,
        expression_type,
        Some output_wire_id -> (
          match identity_type_argument function_name with
          | None ->
              add_ir_source_blocker ctx
                (ir_source_function_call_blocker function_name)
          | Some identity_type -> (
              let input_wire_mismatch =
                argument_wire_ids <> instruction.input_wire_ids
              in
              let output_wire_mismatch =
                instruction.output_wire_ids <> [ output_wire_id ]
              in
              if input_wire_mismatch then
                add_ir_source_blocker ctx
                  "official-irsource-function-call-input-wire-mismatch";
              if output_wire_mismatch then
                add_ir_source_blocker ctx
                  "official-irsource-function-call-output-wire-mismatch";
              match argument_wire_ids with
              | [ argument_wire_id ] -> (
                  let expected_type = Some identity_type in
                  let expression_type =
                    match expression_type with
                    | Some _ as typ -> typ
                    | None -> wire_type circuit output_wire_id
                  in
                  let argument_type = wire_type circuit argument_wire_id in
                  let output_type = wire_type circuit output_wire_id in
                  let expression_type_mismatch =
                    expression_type <> expected_type
                  in
                  let argument_type_mismatch = argument_type <> expected_type in
                  let output_type_mismatch =
                    Option.is_some output_type && output_type <> expected_type
                  in
                  if expression_type_mismatch then
                    add_ir_source_blocker ctx
                      "official-irsource-function-call-expression-type-mismatch";
                  if argument_type_mismatch then
                    add_ir_source_blocker ctx
                      "official-irsource-function-call-argument-type-mismatch";
                  if output_type_mismatch then
                    add_ir_source_blocker ctx
                      "official-irsource-function-call-output-type-mismatch";
                  match
                    ( field_byte_widths_for_identity_type expected_type,
                      wire_memory ctx argument_wire_id,
                      wire_widths ctx circuit argument_wire_id,
                      match wire_widths ctx circuit output_wire_id with
                      | Error "official-irsource-type-unsupported"
                        when expected_type = Some "Field" ->
                          Ok native_field_identity_byte_widths
                      | other -> other )
                  with
                  | Error reason, _, _, _
                  | _, Error reason, _, _
                  | _, _, Error reason, _
                  | _, _, _, Error reason ->
                      add_ir_source_blocker_or_defer ctx reason
                  | Ok expected_widths, Ok argument_indices, Ok argument_widths,
                    Ok output_widths ->
                      let byte_split_identity_widths =
                        match bytes_width_of_type expected_type with
                        | Some width -> Some (single_byte_field_widths width)
                        | None -> None
                      in
                      let preserve_byte_split =
                        match byte_split_identity_widths with
                        | Some widths ->
                            argument_widths = widths
                            && fixed_bytes_wire_supported_byte_split_receiver
                                 circuit output_wire_id
                        | None -> false
                      in
                      let effective_output_widths =
                        if preserve_byte_split then argument_widths
                        else expected_widths
                      in
                      if
                        expected_widths <> argument_widths
                        && not preserve_byte_split
                      then
                        add_ir_source_blocker ctx
                          "official-irsource-function-call-argument-width-mismatch"
                      else if
                        output_widths <> expected_widths
                        && output_widths <> effective_output_widths
                      then
                        add_ir_source_blocker ctx
                          "official-irsource-function-call-width-mismatch"
                      else if
                        List.length argument_indices
                        <> List.length effective_output_widths
                      then
                        add_ir_source_blocker ctx
                          "official-irsource-function-call-input-width-mismatch"
                      else if
                        expression_type_mismatch || argument_type_mismatch
                        || output_type_mismatch || input_wire_mismatch
                        || output_wire_mismatch
                      then ()
                      else
                        let output_indices =
                          List.map
                            (fun argument_index ->
                              emit_copy ~source_instruction:instruction ctx
                                argument_index)
                            argument_indices
                        in
                        set_wire_memory ctx
                          ~binding_kind:"identity-function-call-output" circuit
                          output_wire_id effective_output_widths output_indices)
              | _ ->
                  add_ir_source_blocker ctx
                    "official-irsource-function-call-arity-unsupported")))

let scalar_wire_memory ctx wire_id =
  match wire_memory ctx wire_id with
  | Ok [ index ] -> Ok index
  | Ok _ -> Error "official-irsource-scalar-wire-width-unsupported"
  | Error reason -> Error reason

let payload_type_or_wire_type payload field_name circuit wire_id =
  match json_string_value field_name payload with
  | Some typ -> Some typ
  | None -> wire_type circuit wire_id

let lower_conditional_instruction ctx circuit instruction =
  match instruction.encoder_payload with
  | None ->
      add_ir_source_blocker ctx "official-irsource-conditional-payload-missing"
  | Some payload -> (
      match
        ( json_string_value "conditionInputWireId" payload,
          json_string_value "thenInputWireId" payload,
          json_string_value "elseInputWireId" payload,
          json_string_value "expressionType" payload,
          json_string_value "outputExpressionWireId" payload )
      with
      | None, _, _, _, _ ->
          add_ir_source_blocker ctx
            "official-irsource-conditional-condition-input-missing"
      | _, None, _, _, _ ->
          add_ir_source_blocker ctx
            "official-irsource-conditional-then-input-missing"
      | _, _, None, _, _ ->
          add_ir_source_blocker ctx
            "official-irsource-conditional-else-input-missing"
      | _, _, _, _, None ->
          add_ir_source_blocker ctx "official-irsource-conditional-output-missing"
      | Some condition_wire_id, Some then_wire_id, Some else_wire_id,
        expression_type,
        Some output_wire_id -> (
          let expected_input_wire_ids =
            [ condition_wire_id; then_wire_id; else_wire_id ]
          in
          let input_wire_mismatch =
            instruction.input_wire_ids <> expected_input_wire_ids
          in
          let output_wire_mismatch =
            instruction.output_wire_ids <> [ output_wire_id ]
          in
          if input_wire_mismatch then
            add_ir_source_blocker ctx
              "official-irsource-conditional-input-wire-mismatch";
          if output_wire_mismatch then
            add_ir_source_blocker ctx
              "official-irsource-conditional-output-wire-mismatch";
          let result_type =
            match expression_type with
            | Some _ as typ -> typ
            | None -> wire_type circuit output_wire_id
          in
          let condition_type = wire_type circuit condition_wire_id in
          let then_type = wire_type circuit then_wire_id in
          let else_type = wire_type circuit else_wire_id in
          let output_type = wire_type circuit output_wire_id in
          let condition_type_mismatch = condition_type <> Some "Boolean" in
          let then_type_mismatch = then_type <> result_type in
          let else_type_mismatch = else_type <> result_type in
          let output_type_mismatch =
            Option.is_some output_type && output_type <> result_type
          in
          if condition_type_mismatch then
            add_ir_source_blocker ctx
              "official-irsource-conditional-condition-type-mismatch";
          if then_type_mismatch then
            add_ir_source_blocker ctx
              "official-irsource-conditional-then-type-mismatch";
          if else_type_mismatch then
            add_ir_source_blocker ctx
              "official-irsource-conditional-else-type-mismatch";
          if output_type_mismatch then
            add_ir_source_blocker ctx
              "official-irsource-conditional-output-type-mismatch";
          match
            ( scalar_wire_memory ctx condition_wire_id,
              wire_memory ctx then_wire_id,
              wire_memory ctx else_wire_id,
              field_byte_widths_for_conditional_type result_type,
              wire_widths ctx circuit then_wire_id,
              wire_widths ctx circuit else_wire_id,
              (match wire_widths ctx circuit output_wire_id with
              | Error "official-irsource-type-unsupported"
                when result_type = Some "Field" ->
                  Ok native_field_identity_byte_widths
              | other -> other) )
          with
          | Error reason, _, _, _, _, _, _
          | _, Error reason, _, _, _, _, _
          | _, _, Error reason, _, _, _, _
          | _, _, _, Error reason, _, _, _
          | _, _, _, _, Error reason, _, _
          | _, _, _, _, _, Error reason, _
          | _, _, _, _, _, _, Error reason ->
              add_ir_source_blocker_or_defer ctx reason
          | Ok condition_index, Ok then_indices, Ok else_indices,
            Ok expected_widths, Ok then_widths, Ok else_widths,
            Ok output_widths ->
              let instruction_for_output = first_producer_for_wire circuit in
              let rec constant_bytes seen wire_id typ =
                if List.mem wire_id seen then
                  Error "official-irsource-conditional-constant-cycle"
                else
                  match bytes_width_of_type (Some typ) with
                  | None ->
                      Error
                        "official-irsource-conditional-constant-type-unsupported"
                  | Some width -> (
                      match wire_byte_constant ctx wire_id with
                      | Some bytes when String.length bytes = width -> Ok bytes
                      | Some _ ->
                          Error
                            "official-irsource-conditional-constant-width-mismatch"
                      | None -> (
                          match wire_by_id_tables (dependency_tables circuit) wire_id with
                          | Some wire
                            when wire.role = Some Constant
                                 && wire.typ = Some typ
                                 && wire_producers circuit wire.wire_id = [] ->
                              parse_byte_constant ~expected_width:width
                                wire.constant_value
                          | _ -> (
                              match instruction_for_output wire_id with
                              | Some
                                  {
                                    opcode = Expr_reference;
                                    encoder_payload = Some payload;
                                    input_wire_ids;
                                    _;
                                  } -> (
                                  match
                                    ( json_string_value "sourceValueWireId"
                                        payload,
                                      List.nth_opt input_wire_ids 0 )
                                  with
                                  | Some source_wire_id, _
                                  | None, Some source_wire_id ->
                                      constant_bytes (wire_id :: seen)
                                        source_wire_id typ
                                  | None, None ->
                                      Error
                                        "official-irsource-conditional-constant-unsupported"
                                  )
                              | Some
                                  {
                                    opcode = Expr_slice;
                                    encoder_payload = Some payload;
                                    _;
                                  } -> (
                                  match
                                    ( json_string_value
                                        "sourceExpressionInputWireId" payload,
                                      json_string_value "sourceType" payload,
                                      json_int_value "sliceOffset" payload,
                                      json_int_value "sliceWidth" payload,
                                      json_string_value "expressionType" payload
                                    )
                                  with
                                  | Some source_wire_id, Some source_type,
                                    Some offset, Some slice_width,
                                    Some expression_type
                                    when expression_type = typ
                                         && slice_width = width -> (
                                      match
                                        constant_bytes (wire_id :: seen)
                                          source_wire_id source_type
                                      with
                                      | Ok bytes
                                        when offset >= 0
                                             && offset + slice_width
                                                <= String.length bytes ->
                                          Ok
                                            (String.sub bytes offset
                                               slice_width)
                                      | Ok _ ->
                                          Error
                                            "official-irsource-slice-bounds-unsupported"
                                      | Error reason -> Error reason)
                                  | _ ->
                                      Error
                                        "official-irsource-conditional-constant-unsupported"
                                  )
                              | Some
                                  {
                                    opcode = Expr_bytes_concat;
                                    encoder_payload = Some payload;
                                    _;
                                  } ->
                                  let component_wire_ids =
                                    assoc_string_list
                                      "componentExpressionInputWireIds" payload
                                  in
                                  let component_types =
                                    assoc_string_list "componentTypes" payload
                                  in
                                  let rec collect ids types acc =
                                    match (ids, types) with
                                    | [], [] -> Ok (List.rev acc)
                                    | component_wire_id :: rest_ids,
                                      component_type :: rest_types -> (
                                        match
                                          constant_bytes (wire_id :: seen)
                                            component_wire_id component_type
                                        with
                                        | Ok bytes ->
                                            collect rest_ids rest_types
                                              (bytes :: acc)
                                        | Error reason -> Error reason)
                                    | _ ->
                                        Error
                                          "official-irsource-conditional-constant-component-count-mismatch"
                                  in
                                  (match collect component_wire_ids component_types [] with
                                  | Ok chunks ->
                                      let bytes = String.concat "" chunks in
                                      if String.length bytes = width then
                                        Ok bytes
                                      else
                                        Error
                                          "official-irsource-conditional-constant-width-mismatch"
                                  | Error reason -> Error reason)
                              | _ ->
                                  Error
                                    "official-irsource-conditional-constant-unsupported"
                              )))
              in
              let then_constant_bytes =
                match result_type with
                | Some typ -> constant_bytes [] then_wire_id typ
                | None ->
                    Error "official-irsource-conditional-constant-type-missing"
              in
              let else_constant_bytes =
                match result_type with
                | Some typ -> constant_bytes [] else_wire_id typ
                | None ->
                    Error "official-irsource-conditional-constant-type-missing"
              in
              let effective_widths =
                match bytes_width_of_type result_type with
                | Some result_width
                  when then_widths = else_widths
                       && List.fold_left ( + ) 0 then_widths = result_width ->
                    then_widths
                | _ -> expected_widths
              in
              if
                (then_widths <> effective_widths
                || else_widths <> effective_widths)
                && not
                     (input_wire_mismatch || output_wire_mismatch
                    || condition_type_mismatch || then_type_mismatch
                    || else_type_mismatch || output_type_mismatch)
              then
                let canonical_indices widths indices constant_result =
                  if widths = expected_widths then Ok indices
                  else
                    match constant_result with
                    | Error reason -> Error reason
                    | Ok bytes -> (
                        match split_bytes_by_widths expected_widths bytes with
                        | Error reason -> Error reason
                        | Ok chunks ->
                            Ok
                              (List.map
                                 (fun chunk ->
                                   emit_load_imm
                                     ~source_instruction:instruction ctx
                                     (hex_of_bytes chunk))
                                 chunks))
                in
                match
                  ( output_widths = expected_widths
                    || output_widths = effective_widths,
                    canonical_indices then_widths then_indices
                      then_constant_bytes,
                    canonical_indices else_widths else_indices
                      else_constant_bytes )
                with
                | true, Ok then_indices, Ok else_indices ->
                    let output_indices =
                      List.map2
                        (fun then_index else_index ->
                          emit_cond_select ~source_instruction:instruction ctx
                            ~bit:condition_index ~a:then_index ~b:else_index)
                        then_indices else_indices
                    in
                    set_wire_memory ctx ~binding_kind:"conditional-output"
                      circuit output_wire_id expected_widths output_indices
                | false, _, _ ->
                    add_ir_source_blocker ctx
                      "official-irsource-conditional-output-width-mismatch"
                | _, Error reason, _ | _, _, Error reason ->
                    add_ir_source_blocker ctx reason
              else if effective_widths <> then_widths then
                add_ir_source_blocker ctx
                  "official-irsource-conditional-then-width-mismatch"
              else if effective_widths <> else_widths then
                add_ir_source_blocker ctx
                  "official-irsource-conditional-else-width-mismatch"
              else if
                output_widths <> expected_widths
                && output_widths <> effective_widths
              then
                add_ir_source_blocker ctx
                  "official-irsource-conditional-output-width-mismatch"
              else if
                List.length then_indices <> List.length else_indices
                || List.length then_indices <> List.length effective_widths
              then
                add_ir_source_blocker ctx
                  "official-irsource-conditional-field-count-mismatch"
              else if
                input_wire_mismatch || output_wire_mismatch
                || condition_type_mismatch || then_type_mismatch
                || else_type_mismatch || output_type_mismatch
              then ()
              else
                let output_indices =
                  List.map2
                    (fun then_index else_index ->
                      emit_cond_select ~source_instruction:instruction ctx
                        ~bit:condition_index ~a:then_index ~b:else_index)
                    then_indices else_indices
                in
                set_wire_memory ctx ~binding_kind:"conditional-output" circuit
                  output_wire_id effective_widths output_indices;
                (match
                   ( wire_uint_range ctx then_wire_id,
                     wire_uint_range ctx else_wire_id )
                 with
                | Some then_range, Some else_range ->
                    set_wire_uint_range ctx output_wire_id
                      (uint_range_select then_range else_range)
                | _ -> ())))

let lower_length_property_instruction ctx circuit instruction =
  match instruction.encoder_payload with
  | None ->
      add_ir_source_blocker ctx
        "official-irsource-length-property-payload-missing"
  | Some payload -> (
      match
        ( json_string_value "receiverInputWireId" payload,
          json_string_value "outputExpressionWireId" payload )
      with
      | None, _ ->
          add_ir_source_blocker ctx
            "official-irsource-length-property-receiver-missing"
      | _, None ->
          add_ir_source_blocker ctx
            "official-irsource-length-property-output-missing"
      | Some receiver_wire_id, Some output_wire_id ->
          let property_mismatch =
            match json_string_value "property" payload with
            | Some "length" -> false
            | Some property ->
                add_ir_source_blocker ctx
                  ("official-irsource-length-property-property-unsupported:"
                 ^ property);
                true
            | None ->
                add_ir_source_blocker ctx
                  "official-irsource-length-property-property-missing";
                true
          in
          let input_wire_mismatch =
            instruction.input_wire_ids <> [ receiver_wire_id ]
          in
          let output_wire_mismatch =
            instruction.output_wire_ids <> [ output_wire_id ]
          in
          if input_wire_mismatch then
            add_ir_source_blocker ctx
              "official-irsource-length-property-input-wire-mismatch";
          if output_wire_mismatch then
            add_ir_source_blocker ctx
              "official-irsource-length-property-output-wire-mismatch";
          let receiver_payload_type =
            json_string_value "receiverType" payload
          in
          let receiver_wire_type = wire_type circuit receiver_wire_id in
          let receiver_type =
            match receiver_payload_type with
            | Some _ as typ -> typ
            | None -> receiver_wire_type
          in
          let receiver_type_mismatch =
            match (receiver_payload_type, receiver_wire_type) with
            | Some payload_type, Some wire_type ->
                not (String.equal payload_type wire_type)
            | _ -> false
          in
          if receiver_type_mismatch then
            add_ir_source_blocker ctx
              "official-irsource-length-property-receiver-type-mismatch";
          let expression_type =
            match json_string_value "expressionType" payload with
            | Some _ as typ -> typ
            | None -> wire_type circuit output_wire_id
          in
          let output_type = wire_type circuit output_wire_id in
          let expression_type_mismatch =
            expression_type <> Some "Uint<64>"
          in
          let output_type_mismatch =
            Option.is_some output_type && output_type <> Some "Uint<64>"
          in
          if expression_type_mismatch then
            add_ir_source_blocker ctx
              "official-irsource-length-property-expression-type-mismatch";
          if output_type_mismatch then
            add_ir_source_blocker ctx
              "official-irsource-length-property-output-type-mismatch";
          let emit_length_constant ~length_value output_widths =
            if output_widths <> [ 8 ] then
              add_ir_source_blocker ctx
                "official-irsource-length-property-output-width-mismatch"
            else if
              property_mismatch || input_wire_mismatch || output_wire_mismatch
              || receiver_type_mismatch || expression_type_mismatch
              || output_type_mismatch
            then ()
            else
              match
                decimal_to_fixed_width_bytes ~width:8
                  (string_of_int length_value)
              with
              | Error reason -> add_ir_source_blocker ctx reason
              | Ok bytes -> (
                  match split_bytes_by_widths output_widths bytes with
                  | Error reason -> add_ir_source_blocker ctx reason
                  | Ok chunks ->
                      let output_indices =
                        List.map
                          (fun chunk ->
                            emit_load_imm ~source_instruction:instruction ctx
                              (hex_of_bytes chunk))
                          chunks
                      in
                      set_wire_memory ctx ~binding_kind:"length-property-output"
                        circuit output_wire_id output_widths output_indices)
          in
          match
            (bytes_width_of_type receiver_type, vector_element_type receiver_type)
          with
          | None, Some _ -> (
              match
                ( json_int_value "receiverVectorLength" payload,
                  wire_widths ctx circuit output_wire_id )
              with
              | _, Error reason -> add_ir_source_blocker_or_defer ctx reason
              | None, Ok _ ->
                  add_ir_source_blocker ctx
                    "official-irsource-length-property-vector-length-missing"
              | Some count, Ok _ when count < 0 ->
                  add_ir_source_blocker ctx
                    "official-irsource-length-property-vector-length-invalid"
              | Some count, Ok output_widths ->
                  emit_length_constant ~length_value:count output_widths)
          | None, None ->
              add_ir_source_blocker ctx
                "official-irsource-length-property-receiver-type-unsupported"
          | Some receiver_width, _ -> (
              match
                ( wire_memory ctx receiver_wire_id,
                  wire_widths ctx circuit output_wire_id )
              with
              | Error reason, _ | _, Error reason ->
                  add_ir_source_blocker_or_defer ctx reason
              | Ok _receiver_indices, Ok output_widths ->
                  emit_length_constant ~length_value:receiver_width output_widths))

let split_vector_field_indices ~element_widths ~count indices widths =
  let expected_widths = repeat_list count element_widths in
  if widths <> expected_widths then
    Error "official-irsource-includes-call-receiver-width-mismatch"
  else
    let field_count = List.length element_widths in
    if field_count = 0 || List.length indices <> field_count * count then
      Error "official-irsource-includes-call-receiver-field-count-mismatch"
    else
      let rec take n values acc =
        if n = 0 then (List.rev acc, values)
        else
          match values with
          | [] -> (List.rev acc, [])
          | value :: rest -> take (n - 1) rest (value :: acc)
      in
      let rec loop remaining values acc =
        if remaining = 0 then Ok (List.rev acc)
        else
          let chunk, rest = take field_count values [] in
          if List.length chunk <> field_count then
            Error "official-irsource-includes-call-receiver-field-count-mismatch"
          else loop (remaining - 1) rest (chunk :: acc)
      in
      loop count indices []

let lower_includes_call_instruction ctx circuit instruction =
  match instruction.encoder_payload with
  | None ->
      add_ir_source_blocker ctx
        "official-irsource-includes-call-payload-missing"
  | Some payload -> (
      match
        ( json_string_value "receiverInputWireId" payload,
          json_string_value "needleInputWireId" payload,
          json_string_value "outputExpressionWireId" payload )
      with
      | None, _, _ ->
          add_ir_source_blocker ctx
            "official-irsource-includes-call-receiver-missing"
      | _, None, _ ->
          add_ir_source_blocker ctx
            "official-irsource-includes-call-needle-missing"
      | _, _, None ->
          add_ir_source_blocker ctx
            "official-irsource-includes-call-output-missing"
      | Some receiver_wire_id, Some needle_wire_id, Some output_wire_id -> (
          let method_mismatch =
            match json_string_value "method" payload with
            | Some "includes" -> false
            | Some method_name ->
                add_ir_source_blocker ctx
                  ("official-irsource-includes-call-method-unsupported:"
                 ^ method_name);
                true
            | None ->
                add_ir_source_blocker ctx
                  "official-irsource-includes-call-method-missing";
                true
          in
          let input_wire_mismatch =
            instruction.input_wire_ids <> [ receiver_wire_id; needle_wire_id ]
          in
          let output_wire_mismatch =
            instruction.output_wire_ids <> [ output_wire_id ]
          in
          if input_wire_mismatch then
            add_ir_source_blocker ctx
              "official-irsource-includes-call-input-wire-mismatch";
          if output_wire_mismatch then
            add_ir_source_blocker ctx
              "official-irsource-includes-call-output-wire-mismatch";
          let receiver_payload_type =
            json_string_value "receiverType" payload
          in
          let receiver_wire_type = wire_type circuit receiver_wire_id in
          let receiver_type =
            match receiver_payload_type with
            | Some _ as typ -> typ
            | None -> receiver_wire_type
          in
          let payload_element_type =
            json_string_value "receiverVectorElementType" payload
          in
          let receiver_element_type_from_type =
            vector_element_type receiver_type
          in
          let receiver_element_type =
            match payload_element_type with
            | Some _ as typ -> typ
            | None -> receiver_element_type_from_type
          in
          let receiver_type_mismatch =
            (match (receiver_payload_type, receiver_wire_type) with
            | Some payload_type, Some wire_type ->
                not (String.equal payload_type wire_type)
            | _ -> false)
            ||
            match (payload_element_type, receiver_element_type_from_type) with
            | Some payload_type, Some type_element ->
                not (String.equal payload_type type_element)
            | _ -> false
          in
          if receiver_type_mismatch then
            add_ir_source_blocker ctx
              "official-irsource-includes-call-receiver-type-mismatch";
          let receiver_type_unsupported =
            match receiver_element_type with
            | Some element_type ->
                (not (supported_scalarized_vector_element_type element_type))
                || (String.equal element_type "Field"
                   && wire_depends_on_raw_data_wire circuit [] receiver_wire_id)
            | None -> true
          in
          if receiver_type_unsupported then
            add_ir_source_blocker ctx
              "official-irsource-includes-call-receiver-type-unsupported";
          let vector_length = json_int_value "receiverVectorLength" payload in
          let vector_length_invalid =
            match vector_length with
            | Some count when count > 0 -> false
            | Some _ ->
                add_ir_source_blocker ctx
                  "official-irsource-includes-call-vector-length-invalid";
                true
            | None ->
                add_ir_source_blocker ctx
                  "official-irsource-includes-call-vector-length-missing";
                true
          in
          let needle_type =
            payload_type_or_wire_type payload "needleType" circuit needle_wire_id
          in
          let needle_type_mismatch =
            match (receiver_element_type, needle_type) with
            | Some element_type, Some needle_type ->
                not (String.equal element_type needle_type)
            | _ -> true
          in
          if needle_type_mismatch then
            add_ir_source_blocker ctx
              "official-irsource-includes-call-needle-type-mismatch";
          let expression_type =
            match json_string_value "expressionType" payload with
            | Some _ as typ -> typ
            | None -> wire_type circuit output_wire_id
          in
          let output_type = wire_type circuit output_wire_id in
          let output_type_mismatch =
            expression_type <> Some "Boolean"
            || (Option.is_some output_type && output_type <> Some "Boolean")
          in
          if output_type_mismatch then
            add_ir_source_blocker ctx
              "official-irsource-includes-call-output-type-mismatch";
          match (receiver_element_type, vector_length) with
          | Some element_type, Some count
            when (not receiver_type_unsupported)
                 && (not vector_length_invalid)
                 && not needle_type_mismatch -> (
              match
                ( scalarized_vector_element_field_byte_widths element_type,
                  wire_memory ctx receiver_wire_id,
                  wire_memory ctx needle_wire_id,
                  wire_widths ctx circuit receiver_wire_id,
                  wire_widths ctx circuit needle_wire_id,
                  wire_widths ctx circuit output_wire_id )
              with
              | Error reason, _, _, _, _, _
              | _, Error reason, _, _, _, _
              | _, _, Error reason, _, _, _
              | _, _, _, Error reason, _, _
              | _, _, _, _, Error reason, _
              | _, _, _, _, _, Error reason ->
                  add_ir_source_blocker_or_defer ctx reason
              | Ok element_widths, Ok receiver_indices, Ok needle_indices,
                Ok receiver_widths, Ok needle_widths, Ok output_widths -> (
                  if output_widths <> [ 1 ] then
                    add_ir_source_blocker ctx
                      "official-irsource-includes-call-output-width-mismatch"
                  else if needle_widths <> element_widths then
                    add_ir_source_blocker ctx
                      "official-irsource-includes-call-needle-width-mismatch"
                  else if List.length needle_indices <> List.length element_widths
                  then
                    add_ir_source_blocker ctx
                      "official-irsource-includes-call-needle-width-mismatch"
                  else
                    match
                      split_vector_field_indices ~element_widths ~count
                        receiver_indices receiver_widths
                    with
                    | Error reason -> add_ir_source_blocker ctx reason
                    | Ok element_indices ->
                        if
                          method_mismatch || input_wire_mismatch
                          || output_wire_mismatch || receiver_type_mismatch
                          || output_type_mismatch
                        then ()
                        else
                          let equality_indices =
                            element_indices
                            |> List.filter_map (fun indices ->
                                   let field_equalities =
                                     List.map2
                                       (fun element_index needle_index ->
                                         emit_test_eq
                                           ~source_instruction:instruction ctx
                                           ~a:element_index ~b:needle_index)
                                       indices needle_indices
                                   in
                                   match
                                     emit_boolean_and
                                       ~source_instruction:instruction ctx
                                       field_equalities
                                   with
                                   | Ok equality_index -> Some equality_index
                                   | Error reason ->
                                       add_ir_source_blocker ctx reason;
                                       None)
                          in
                          match
                            emit_boolean_or ~source_instruction:instruction ctx
                              equality_indices
                          with
                          | Error reason -> add_ir_source_blocker ctx reason
                          | Ok output_index ->
                              set_wire_memory ctx
                                ~binding_kind:"includes-call-output" circuit
                                output_wire_id output_widths [ output_index ]))
          | _ -> ()))

let index_access_consumes_index_wire instruction wire_id =
  match (instruction.opcode, instruction.encoder_payload) with
  | Expr_index_access, Some payload -> (
      match json_string_value "indexInputWireId" payload with
      | Some index_wire_id -> String.equal index_wire_id wire_id
      | None -> false)
  | _ -> false

let wire_consumers_all_index_access circuit wire_id =
  match wire_consumers circuit wire_id with
  | [] -> false
  | consumers ->
      List.for_all
        (fun instruction -> index_access_consumes_index_wire instruction wire_id)
        consumers

let uint_literal_wire_value circuit wire_id =
  wire_producers circuit wire_id
  |> List.find_map (fun instruction ->
         match (instruction.opcode, instruction.encoder_payload) with
         | Expr_uint_literal, Some payload -> (
             match assoc "literalValue" payload with
             | Some (`Int value) -> Some value
             | Some (`Intlit text) | Some (`String text) ->
                 parse_int_opt (String.trim text)
             | _ -> None)
         | _ -> None)

let uint_literal_wire_digits circuit wire_id =
  wire_producers circuit wire_id
  |> List.find_map (fun instruction ->
         match (instruction.opcode, instruction.encoder_payload) with
         | Expr_uint_literal, Some payload ->
             Some (parse_uint_literal_digits (assoc "literalValue" payload))
         | _ -> None)

let uint_positive_literal_delta circuit wire_id range =
  match (uint_range_positive_exact range, uint_literal_wire_digits circuit wire_id) with
  | Some delta, Some (Ok digits) -> (
      match (try Some (Z.of_string digits) with Invalid_argument _ -> None) with
      | Some literal when Z.equal literal delta -> Some delta
      | _ -> None)
  | _ -> None

let binary_subtract_one_index_adapter circuit instruction payload
    ~left_wire_id ~right_wire_id ~output_wire_id =
  let op =
    match json_string_value "operatorKind" payload with
    | Some value -> value
    | None -> Option.value (json_string_value "operator" payload) ~default:""
  in
  (String.equal op "subtract" || String.equal op "-")
  && payload_type_or_wire_type payload "leftType" circuit left_wire_id
     = Some "Uint<64>"
  && payload_type_or_wire_type payload "rightType" circuit right_wire_id
     = Some "Uint<64>"
  && payload_type_or_wire_type payload "expressionType" circuit output_wire_id
     = Some "Uint<64>"
  && uint_literal_wire_value circuit right_wire_id = Some 1
  && instruction.output_wire_ids = [ output_wire_id ]
  && wire_consumers_all_index_access circuit output_wire_id

let index_access_one_based_source_wire circuit index_wire_id =
  wire_producers circuit index_wire_id
  |> List.find_map (fun instruction ->
         match
           ( instruction.opcode,
             instruction.encoder_payload,
             List.nth_opt instruction.input_wire_ids 0,
             List.nth_opt instruction.input_wire_ids 1 )
         with
         | Expr_binary_op, Some payload, Some left_wire_id, Some right_wire_id
           when binary_subtract_one_index_adapter circuit instruction payload
                  ~left_wire_id ~right_wire_id
                  ~output_wire_id:index_wire_id ->
             Some left_wire_id
         | _ -> None)

let emit_index_range_assertions ctx instruction ~index ~count ~one_based =
  let upper = if one_based then count + 1 else count in
  match emit_uint64_imm ~source_instruction:instruction ctx upper with
  | Error reason -> add_ir_source_blocker ctx reason
  | Ok upper_index ->
      let below_upper =
        emit_less_than ~source_instruction:instruction ctx ~a:index
          ~b:upper_index ~bits:64
      in
      emit_assert ~source_instruction:instruction ctx below_upper;
      if one_based then
        match emit_uint64_imm ~source_instruction:instruction ctx 1 with
        | Error reason -> add_ir_source_blocker ctx reason
        | Ok lower_index ->
            let below_lower =
              emit_less_than ~source_instruction:instruction ctx ~a:index
                ~b:lower_index ~bits:64
            in
            let at_or_above_lower =
              emit_not ~source_instruction:instruction ctx ~a:below_lower
            in
            emit_assert ~source_instruction:instruction ctx at_or_above_lower

let index_positions ~count ~one_based =
  List.init count (fun offset -> if one_based then offset + 1 else offset)

let select_indexed_field ctx instruction ~conditions values =
  let rec loop conditions values =
    match (conditions, values) with
    | [], [ value ] -> Ok value
    | condition :: rest_conditions, value :: rest_values ->
        let fallback = loop rest_conditions rest_values in
        Result.map
          (fun fallback ->
            emit_cond_select ~source_instruction:instruction ctx
              ~bit:condition ~a:value ~b:fallback)
          fallback
    | _ -> Error "official-irsource-index-access-selection-shape-mismatch"
  in
  match values with
  | [] -> Error "official-irsource-index-access-selection-empty"
  | [ value ] -> Ok value
  | _ ->
      let condition_count = List.length values - 1 in
      let conditions =
        List.filteri (fun index _ -> index < condition_count) conditions
      in
      loop conditions values

let lower_index_access_instruction ctx circuit instruction =
  match instruction.encoder_payload with
  | None ->
      add_ir_source_blocker ctx
        "official-irsource-index-access-payload-missing"
  | Some payload -> (
      match
        ( json_string_value "receiverInputWireId" payload,
          json_string_value "indexInputWireId" payload,
          json_string_value "outputExpressionWireId" payload )
      with
      | None, _, _ ->
          add_ir_source_blocker ctx
            "official-irsource-index-access-receiver-missing"
      | _, None, _ ->
          add_ir_source_blocker ctx
            "official-irsource-index-access-index-missing"
      | _, _, None ->
          add_ir_source_blocker ctx
            "official-irsource-index-access-output-missing"
      | Some receiver_wire_id, Some index_wire_id, Some output_wire_id -> (
          let input_wire_mismatch =
            instruction.input_wire_ids <> [ receiver_wire_id; index_wire_id ]
          in
          let output_wire_mismatch =
            instruction.output_wire_ids <> [ output_wire_id ]
          in
          if input_wire_mismatch then
            add_ir_source_blocker ctx
              "official-irsource-index-access-input-wire-mismatch";
          if output_wire_mismatch then
            add_ir_source_blocker ctx
              "official-irsource-index-access-output-wire-mismatch";
          let receiver_payload_type =
            json_string_value "receiverType" payload
          in
          let receiver_wire_type = wire_type circuit receiver_wire_id in
          let receiver_type =
            match receiver_payload_type with
            | Some _ as typ -> typ
            | None -> receiver_wire_type
          in
          let payload_element_type =
            json_string_value "receiverVectorElementType" payload
          in
          let receiver_vector_element_type_from_type =
            vector_element_type receiver_type
          in
          let receiver_bytes_width = bytes_width_of_type receiver_type in
          let receiver_element_type_from_type =
            match receiver_vector_element_type_from_type with
            | Some _ as typ -> typ
            | None -> (
                match receiver_bytes_width with
                | Some _ -> Some "Bytes<1>"
                | None -> None)
          in
          let receiver_element_type =
            match payload_element_type with
            | Some _ as typ -> typ
            | None -> receiver_element_type_from_type
          in
          let receiver_type_mismatch =
            (match (receiver_payload_type, receiver_wire_type) with
            | Some payload_type, Some wire_type ->
                not (String.equal payload_type wire_type)
            | _ -> false)
            ||
            match (payload_element_type, receiver_element_type_from_type) with
            | Some payload_type, Some type_element ->
                not (String.equal payload_type type_element)
            | _ -> false
          in
          if receiver_type_mismatch then
            add_ir_source_blocker ctx
              "official-irsource-index-access-receiver-type-mismatch";
          let receiver_collection_supported =
            Option.is_some receiver_vector_element_type_from_type
            || Option.is_some receiver_bytes_width
          in
          let receiver_type_unsupported =
            (not receiver_collection_supported)
            ||
            match receiver_element_type with
            | Some element_type ->
                (not (supported_scalarized_vector_element_type element_type))
                || (String.equal element_type "Field"
                   && wire_depends_on_raw_data_wire circuit [] receiver_wire_id)
            | None -> true
          in
          if receiver_type_unsupported then
            add_ir_source_blocker ctx
              "official-irsource-index-access-receiver-type-unsupported";
          let collection_count, collection_count_invalid =
            match (receiver_vector_element_type_from_type, receiver_bytes_width) with
            | Some _, _ -> (
                match json_int_value "receiverVectorLength" payload with
                | Some count when count > 0 -> (Some count, false)
                | Some _ ->
                    add_ir_source_blocker ctx
                      "official-irsource-index-access-vector-length-invalid";
                    (None, true)
                | None ->
                    add_ir_source_blocker ctx
                      "official-irsource-index-access-vector-length-missing";
                    (None, true))
            | None, Some width when width > 0 -> (Some width, false)
            | None, Some _ ->
                add_ir_source_blocker ctx
                  "official-irsource-index-access-bytes-width-invalid";
                (None, true)
            | None, None -> (None, true)
          in
          let index_type =
            payload_type_or_wire_type payload "indexType" circuit index_wire_id
          in
          let index_type_mismatch = index_type <> Some "Uint<64>" in
          if index_type_mismatch then
            add_ir_source_blocker ctx
              "official-irsource-index-access-index-type-mismatch";
          let expression_type =
            match json_string_value "expressionType" payload with
            | Some _ as typ -> typ
            | None -> wire_type circuit output_wire_id
          in
          let output_type = wire_type circuit output_wire_id in
          let output_type_mismatch =
            expression_type <> receiver_element_type
            || (Option.is_some output_type && output_type <> receiver_element_type)
          in
          if output_type_mismatch then
            add_ir_source_blocker ctx
              "official-irsource-index-access-output-type-mismatch";
          match (receiver_element_type, collection_count) with
          | Some element_type, Some count
            when (not receiver_type_unsupported)
                 && (not collection_count_invalid)
                 && (not index_type_mismatch)
                 && not output_type_mismatch -> (
              let effective_index_wire_id, one_based =
                match
                  index_access_one_based_source_wire circuit index_wire_id
                with
                | Some source_wire_id -> (source_wire_id, true)
                | None -> (index_wire_id, false)
              in
              match
                ( scalarized_vector_element_field_byte_widths element_type,
                  wire_memory ctx receiver_wire_id,
                  wire_widths ctx circuit receiver_wire_id,
                  scalar_wire_memory ctx effective_index_wire_id,
                  wire_widths ctx circuit effective_index_wire_id,
                  wire_widths_for_scalarized_vector_element_output ctx circuit
                    output_wire_id element_type )
              with
              | Error reason, _, _, _, _, _
              | _, Error reason, _, _, _, _
              | _, _, Error reason, _, _, _
              | _, _, _, Error reason, _, _
              | _, _, _, _, Error reason, _
              | _, _, _, _, _, Error reason ->
                  add_ir_source_blocker_or_defer ctx reason
              | Ok element_widths, Ok receiver_indices, Ok receiver_widths,
                Ok index_index, Ok index_widths, Ok output_widths -> (
                  if index_widths <> [ 8 ] then
                    add_ir_source_blocker ctx
                      "official-irsource-index-access-index-width-mismatch"
                  else if output_widths <> element_widths then
                    add_ir_source_blocker ctx
                      "official-irsource-index-access-output-width-mismatch"
                  else
                    match
                      split_vector_field_indices ~element_widths ~count
                        receiver_indices receiver_widths
                    with
                    | Error "official-irsource-includes-call-receiver-width-mismatch" ->
                        add_ir_source_blocker ctx
                          "official-irsource-index-access-receiver-width-mismatch"
                    | Error
                        "official-irsource-includes-call-receiver-field-count-mismatch" ->
                        add_ir_source_blocker ctx
                          "official-irsource-index-access-receiver-field-count-mismatch"
                    | Error reason -> add_ir_source_blocker ctx reason
                    | Ok element_indices ->
                        if input_wire_mismatch || output_wire_mismatch
                           || receiver_type_mismatch
                        then ()
                        else (
                          emit_index_range_assertions ctx instruction
                            ~index:index_index ~count ~one_based;
                          let positions = index_positions ~count ~one_based in
                          let condition_positions =
                            positions
                            |> List.filteri (fun index _ ->
                                   index < List.length positions - 1)
                          in
                          let condition_indices =
                            condition_positions
                            |> List.filter_map (fun position ->
                                   match
                                     emit_uint64_imm
                                       ~source_instruction:instruction ctx
                                       position
                                   with
                                   | Error reason ->
                                       add_ir_source_blocker ctx reason;
                                       None
                                   | Ok position_index ->
                                       Some
                                         (emit_test_eq
                                            ~source_instruction:instruction ctx
                                            ~a:index_index ~b:position_index))
                          in
                          if
                            List.length condition_indices
                            <> List.length condition_positions
                          then ()
                          else
                            let field_count = List.length element_widths in
                            let rec field_loop field_index acc =
                              if field_index = field_count then
                                Ok (List.rev acc)
                              else
                                let values =
                                  element_indices
                                  |> List.map (fun element ->
                                         List.nth element field_index)
                                in
                                match
                                  select_indexed_field ctx instruction
                                    ~conditions:condition_indices values
                                with
                                | Error reason -> Error reason
                                | Ok selected_index ->
                                    field_loop (field_index + 1)
                                      (selected_index :: acc)
                            in
                            match field_loop 0 [] with
                            | Error reason -> add_ir_source_blocker ctx reason
                            | Ok output_indices ->
                                set_wire_memory ctx
                                  ~binding_kind:"index-access-output" circuit
                                  output_wire_id output_widths output_indices)))
          | _ -> ()))

let field_aligned_slice_fields ~indices ~widths ~offset ~width =
  if width <= 0 then Error "official-irsource-slice-width-unsupported"
  else if offset < 0 then Error "official-irsource-slice-offset-unsupported"
  else
    let slice_start = offset in
    let slice_end = offset + width in
    let rec loop byte_offset indices widths selected_indices selected_widths =
      match (indices, widths) with
      | [], [] ->
          Ok (List.rev selected_indices, List.rev selected_widths)
      | index :: rest_indices, field_width :: rest_widths ->
          let field_start = byte_offset in
          let field_end = byte_offset + field_width in
          if field_end <= slice_start || field_start >= slice_end then
            loop field_end rest_indices rest_widths selected_indices
              selected_widths
          else if field_start >= slice_start && field_end <= slice_end then
            loop field_end rest_indices rest_widths (index :: selected_indices)
              (field_width :: selected_widths)
          else Error "official-irsource-slice-field-alignment-unsupported"
      | _ -> Error "official-irsource-slice-field-count-mismatch"
    in
    loop 0 indices widths [] []

let emit_constant_fixed_bytes_slice ctx circuit instruction ~source_wire_id
    ~source_width ~offset ~width ~output_wire_id ~output_widths =
  match wire_byte_constant ctx source_wire_id with
  | Some bytes when String.length bytes = source_width ->
      let sliced = String.sub bytes offset width in
      (match split_bytes_by_widths output_widths sliced with
      | Error reason -> add_ir_source_blocker ctx reason
      | Ok chunks ->
          let indices =
            List.map
              (fun chunk ->
                emit_load_imm ~source_instruction:instruction ctx
                  (hex_of_bytes chunk))
              chunks
          in
          set_wire_memory ctx ~binding_kind:"slice-output" circuit
            output_wire_id output_widths indices;
          set_wire_byte_constant ctx output_wire_id sliced);
      true
  | _ -> false

let emit_constant_fixed_bytes_slice_from_decl ctx circuit instruction
    ~source_wire_id ~source_type ~source_width ~offset ~width ~output_wire_id
    ~output_widths =
  match source_type with
  | None -> false
  | Some source_type -> (
      match wire_by_id_tables (dependency_tables circuit) source_wire_id with
      | Some wire
        when wire.role = Some Constant && wire.typ = Some source_type
             && wire_producers circuit wire.wire_id = [] -> (
          match parse_byte_constant ~expected_width:source_width wire.constant_value with
          | Error _ -> false
          | Ok bytes ->
              let sliced = String.sub bytes offset width in
              (match split_bytes_by_widths output_widths sliced with
              | Error reason -> add_ir_source_blocker ctx reason
              | Ok chunks ->
                  let indices =
                    List.map
                      (fun chunk ->
                        emit_load_imm ~source_instruction:instruction ctx
                          (hex_of_bytes chunk))
                      chunks
                  in
                  set_wire_memory ctx ~binding_kind:"slice-output" circuit
                    output_wire_id output_widths indices);
              set_wire_byte_constant ctx output_wire_id sliced;
              true)
      | _ -> false)

let lower_slice_instruction ctx circuit instruction =
  match instruction.encoder_payload with
  | None -> add_ir_source_blocker ctx "official-irsource-slice-payload-missing"
  | Some payload -> (
      match
        ( json_string_value "sourceExpressionInputWireId" payload,
          json_int_value "sliceOffset" payload,
          json_int_value "sliceWidth" payload,
          json_string_value "outputExpressionWireId" payload )
      with
      | None, _, _, _ ->
          add_ir_source_blocker ctx "official-irsource-slice-source-missing"
      | _, None, _, _ ->
          add_ir_source_blocker ctx "official-irsource-slice-offset-missing"
      | _, _, None, _ ->
          add_ir_source_blocker ctx "official-irsource-slice-width-missing"
      | _, _, _, None ->
          add_ir_source_blocker ctx "official-irsource-slice-output-missing"
      | Some source_wire_id, Some offset, Some width, Some output_wire_id -> (
          let source_type =
            payload_type_or_wire_type payload "sourceType" circuit
              source_wire_id
          in
          let expression_type =
            match json_string_value "expressionType" payload with
            | Some _ as typ -> typ
            | None -> wire_type circuit output_wire_id
          in
          let output_type = wire_type circuit output_wire_id in
          let input_wire_mismatch =
            instruction.input_wire_ids <> [ source_wire_id ]
          in
          let output_wire_mismatch =
            instruction.output_wire_ids <> [ output_wire_id ]
          in
          let output_type_mismatch =
            Option.is_some output_type && output_type <> expression_type
          in
          if input_wire_mismatch then
            add_ir_source_blocker ctx
              "official-irsource-slice-input-wire-mismatch";
          if output_wire_mismatch then
            add_ir_source_blocker ctx
              "official-irsource-slice-output-wire-mismatch";
          if output_type_mismatch then
            add_ir_source_blocker ctx
              "official-irsource-slice-output-type-mismatch";
          match
            ( bytes_width_of_type source_type,
              bytes_width_of_type expression_type,
              wire_memory ctx source_wire_id,
              wire_widths ctx circuit source_wire_id,
              wire_widths ctx circuit output_wire_id,
              (match bytes_width_of_type source_type with
              | Some source_width -> field_byte_widths_for_bytes source_width
              | None ->
                  Error "official-irsource-slice-source-type-unsupported"),
              field_byte_widths_for_type expression_type )
          with
          | None, _, _, _, _, _, _ ->
              add_ir_source_blocker ctx
                "official-irsource-slice-source-type-unsupported"
          | Some _, None, _, _, _, _, _ ->
              add_ir_source_blocker ctx
                "official-irsource-slice-output-type-unsupported"
          | _, _, Error reason, _, _, _, _
          | _, _, _, Error reason, _, _, _
          | _, _, _, _, Error reason, _, _
          | _, _, _, _, _, Error reason, _
          | _, _, _, _, _, _, Error reason ->
              add_ir_source_blocker_or_defer ctx reason
          | Some source_width, Some output_width, Ok source_indices,
            Ok source_widths, Ok output_widths, Ok expected_source_widths,
            Ok expected_output_widths ->
              let source_uses_byte_split =
                source_widths = single_byte_field_widths source_width
              in
              let byte_split_output_widths =
                single_byte_field_widths output_width
              in
              let effective_output_widths =
                if source_uses_byte_split then byte_split_output_widths
                else expected_output_widths
              in
              if offset < 0 then
                add_ir_source_blocker ctx
                  "official-irsource-slice-offset-unsupported"
              else if width <= 0 then
                add_ir_source_blocker ctx
                  "official-irsource-slice-width-unsupported"
              else if width <> output_width then
                add_ir_source_blocker ctx
                  "official-irsource-slice-output-type-width-mismatch"
              else if offset + width > source_width then
                add_ir_source_blocker ctx
                  "official-irsource-slice-bounds-unsupported"
              else if
                source_widths <> expected_source_widths
                && not source_uses_byte_split
              then
                add_ir_source_blocker ctx
                  "official-irsource-slice-source-width-mismatch"
              else if
                output_widths <> expected_output_widths
                && output_widths <> effective_output_widths
              then
                add_ir_source_blocker ctx
                  "official-irsource-slice-output-width-mismatch"
              else if
                List.length source_indices <> List.length source_widths
              then
                add_ir_source_blocker ctx
                  "official-irsource-slice-field-count-mismatch"
              else if
                input_wire_mismatch || output_wire_mismatch
                || output_type_mismatch
              then ()
              else
                match
                  field_aligned_slice_fields ~indices:source_indices
                    ~widths:source_widths ~offset ~width
                with
                | Error "official-irsource-slice-field-alignment-unsupported"
                  when emit_constant_fixed_bytes_slice ctx circuit instruction
                         ~source_wire_id ~source_width ~offset ~width
                         ~output_wire_id ~output_widths:effective_output_widths
                       || emit_constant_fixed_bytes_slice_from_decl ctx circuit
                            instruction ~source_wire_id ~source_type
                            ~source_width ~offset ~width ~output_wire_id
                         ~output_widths:effective_output_widths ->
                    ()
                | Error reason -> add_ir_source_blocker ctx reason
                | Ok (selected_indices, selected_widths) ->
                    if selected_widths <> effective_output_widths then
                      add_ir_source_blocker ctx
                        "official-irsource-slice-output-width-mismatch"
                    else
                      let output_indices =
                        List.map
                          (fun source_index ->
                            emit_copy ~source_instruction:instruction ctx
                              source_index)
                          selected_indices
                      in
                      set_wire_memory ctx ~binding_kind:"slice-output" circuit
                        output_wire_id effective_output_widths output_indices))

let emit_bytes_binding ?source_instruction ctx circuit ~binding_kind
    output_wire_id widths bytes =
  match split_bytes_by_widths widths bytes with
  | Error reason -> add_ir_source_blocker ctx reason
  | Ok chunks ->
      let indices =
        List.map
          (fun chunk ->
            emit_load_imm ?source_instruction ctx (hex_of_bytes chunk))
          chunks
      in
      set_wire_memory ctx ~binding_kind circuit output_wire_id widths indices;
      set_wire_byte_constant ctx output_wire_id bytes

let literal_instruction_for_output circuit wire_id =
  wire_producers circuit wire_id
  |> List.find_opt (fun (instruction : instruction) ->
         match instruction.opcode with
         | Expr_bytes_literal | Expr_pad_bytes_literal -> true
         | _ -> false)

let string_literal_payload_value payload =
  match assoc "literalValue" payload with
  | Some (`String value) -> Ok value
  | Some _ -> Error "official-irsource-bytes-literal-json-unsupported"
  | None -> Error "official-irsource-literal-value-missing"

let compile_time_fixed_bytes_for_wire ctx circuit wire_id typ =
  let instruction_for_output = first_producer_for_wire circuit in
  let rec resolve seen wire_id typ =
    if List.mem wire_id seen then
      Error "official-irsource-bytes-concat-constant-unsupported"
    else
      match bytes_width_of_type (Some typ) with
      | None -> Error "official-irsource-bytes-concat-component-type-mismatch"
      | Some width when width <= 0 ->
          Error "official-irsource-bytes-concat-constant-unsupported"
      | Some width -> (
          match wire_byte_constant ctx wire_id with
          | Some bytes when String.length bytes = width -> Ok bytes
          | Some _ ->
              Error "official-irsource-bytes-concat-component-width-mismatch"
          | None -> (
              match wire_by_id_tables (dependency_tables circuit) wire_id with
              | Some wire
                when wire.role = Some Constant && wire.typ = Some typ
                     && wire_producers circuit wire.wire_id = [] ->
                  parse_byte_constant ~expected_width:width wire.constant_value
              | _ -> (
                  match literal_instruction_for_output circuit wire_id with
                  | Some
                      {
                        opcode = Expr_bytes_literal;
                        encoder_payload = Some payload;
                        _;
                      } -> (
                      match
                        ( string_literal_payload_value payload,
                          json_string_value "expressionType" payload )
                      with
                      | Ok bytes, Some payload_type
                        when payload_type = typ
                             && String.length bytes = width ->
                          Ok bytes
                      | Ok _, Some _ ->
                          Error
                            "official-irsource-bytes-concat-component-type-mismatch"
                      | Ok _, None ->
                          Error "official-irsource-literal-type-missing"
                      | Error reason, _ -> Error reason)
                  | Some
                      {
                        opcode = Expr_pad_bytes_literal;
                        encoder_payload = Some payload;
                        _;
                      } -> (
                      match
                        ( string_literal_payload_value payload,
                          json_string_value "expressionType" payload,
                          json_int_value "literalWidth" payload )
                      with
                      | Ok bytes, Some payload_type, Some literal_width
                        when payload_type = typ && literal_width = width
                             && String.length bytes <= width ->
                          Ok
                            (bytes
                            ^ String.make (width - String.length bytes) '\000')
                      | Ok bytes, Some payload_type, None
                        when payload_type = typ && String.length bytes <= width
                        ->
                          Ok
                            (bytes
                            ^ String.make (width - String.length bytes) '\000')
                      | Ok _, Some _, _ ->
                          Error
                            "official-irsource-bytes-concat-component-type-mismatch"
                      | Ok _, None, _ ->
                          Error "official-irsource-literal-type-missing"
                      | Error reason, _, _ -> Error reason)
                  | _ -> (
                      match instruction_for_output wire_id with
                      | Some
                          {
                            opcode = Expr_reference;
                            encoder_payload = Some payload;
                            input_wire_ids;
                            _;
                          } -> (
                          match
                            ( json_string_value "sourceValueWireId" payload,
                              List.nth_opt input_wire_ids 0 )
                          with
                          | Some source_wire_id, _ | None, Some source_wire_id
                            ->
                              resolve (wire_id :: seen) source_wire_id typ
                          | None, None ->
                              Error
                                "official-irsource-bytes-concat-constant-unsupported"
                          )
                      | Some
                          {
                            opcode = Expr_slice;
                            encoder_payload = Some payload;
                            _;
                          } -> (
                          match
                            ( json_string_value "sourceExpressionInputWireId"
                                payload,
                              json_string_value "sourceType" payload,
                              json_int_value "sliceOffset" payload,
                              json_int_value "sliceWidth" payload,
                              json_string_value "expressionType" payload )
                          with
                          | Some source_wire_id, Some source_type, Some offset,
                            Some slice_width, Some expression_type
                            when expression_type = typ && slice_width = width
                            -> (
                              match
                                resolve (wire_id :: seen) source_wire_id
                                  source_type
                              with
                              | Ok bytes
                                when offset >= 0
                                     && offset + slice_width
                                        <= String.length bytes ->
                                  Ok (String.sub bytes offset slice_width)
                              | Ok _ ->
                                  Error
                                    "official-irsource-slice-bounds-unsupported"
                              | Error reason -> Error reason)
                          | _ ->
                              Error
                                "official-irsource-bytes-concat-constant-unsupported"
                          )
                      | Some
                          {
                            opcode = Expr_bytes_concat;
                            encoder_payload = Some payload;
                            _;
                          } ->
                          let component_wire_ids =
                            assoc_string_list
                              "componentExpressionInputWireIds" payload
                          in
                          let component_types =
                            assoc_string_list "componentTypes" payload
                          in
                          let expression_type =
                            json_string_value "expressionType" payload
                          in
                          let rec collect ids types acc =
                            match (ids, types) with
                            | [], [] -> Ok (List.rev acc)
                            | component_wire_id :: rest_ids,
                              component_type :: rest_types -> (
                                match
                                  resolve (wire_id :: seen) component_wire_id
                                    component_type
                                with
                                | Ok bytes ->
                                    collect rest_ids rest_types (bytes :: acc)
                                | Error reason -> Error reason)
                            | _ ->
                                Error
                                  "official-irsource-bytes-concat-component-type-count-mismatch"
                          in
                          (match expression_type with
                          | Some expression_type
                            when expression_type = typ -> (
                              match
                                collect component_wire_ids component_types []
                              with
                              | Ok chunks ->
                                  let bytes = String.concat "" chunks in
                                  if String.length bytes = width then Ok bytes
                                  else
                                    Error
                                      "official-irsource-bytes-concat-output-width-mismatch"
                              | Error reason -> Error reason)
                          | _ ->
                              Error
                                "official-irsource-bytes-concat-component-type-mismatch")
                      | _ ->
                          Error
                            "official-irsource-bytes-concat-constant-unsupported"
                      ))))
  in
  resolve [] wire_id typ

let constant_bytes_concat_payload ctx circuit component_wire_ids component_types
    expression_type =
  let rec collect ids types acc =
    match (ids, types) with
    | [], [] -> Ok (List.rev acc)
    | wire_id :: rest_ids, typ :: rest_types -> (
        match compile_time_fixed_bytes_for_wire ctx circuit wire_id typ with
        | Ok bytes -> collect rest_ids rest_types (bytes :: acc)
        | Error reason -> Error reason)
    | _ ->
        Error "official-irsource-bytes-concat-component-type-count-mismatch"
  in
  match bytes_width_of_type expression_type with
  | Some output_width when output_width > 0 -> (
      match collect component_wire_ids component_types [] with
      | Error reason -> Error reason
      | Ok component_bytes ->
          let bytes = String.concat "" component_bytes in
          if String.length bytes = output_width then Ok bytes
          else Error "official-irsource-bytes-concat-output-width-mismatch")
  | _ -> Error "official-irsource-bytes-concat-output-type-mismatch"

type mixed_byte_split_concat_component =
  | Mixed_byte_split_copy of int list
  | Mixed_byte_split_constant of string

let mixed_byte_split_concat_components ctx circuit component_wire_ids component_types
    component_rows expression_type =
  let byte_width widths = List.fold_left ( + ) 0 widths in
  let rec collect ids types rows acc total_width =
    match (ids, types, rows) with
    | [], [], [] -> Ok (List.rev acc, total_width)
    | wire_id :: rest_ids, typ :: rest_types,
      (indices, wire_widths, type_widths) :: rest_rows ->
        let component_width = byte_width type_widths in
        let byte_split_widths = single_byte_field_widths component_width in
        if
          component_width > 0
          && wire_widths = byte_split_widths
          && List.length indices = List.length byte_split_widths
        then
          collect rest_ids rest_types rest_rows
            (Mixed_byte_split_copy indices :: acc)
            (total_width + component_width)
        else (
          match compile_time_fixed_bytes_for_wire ctx circuit wire_id typ with
          | Ok bytes when String.length bytes = component_width ->
              collect rest_ids rest_types rest_rows
                (Mixed_byte_split_constant bytes :: acc)
                (total_width + component_width)
          | Ok _ ->
              Error
                "official-irsource-bytes-concat-component-width-mismatch"
          | Error _ ->
              Error
                "official-irsource-bytes-concat-field-alignment-unsupported")
    | _ ->
        Error "official-irsource-bytes-concat-component-type-count-mismatch"
  in
  match bytes_width_of_type expression_type with
  | Some output_width when output_width > 0 -> (
      match collect component_wire_ids component_types component_rows [] 0 with
      | Error reason -> Error reason
      | Ok (components, total_width) ->
          if total_width = output_width then Ok components
          else Error "official-irsource-bytes-concat-output-width-mismatch")
  | _ -> Error "official-irsource-bytes-concat-output-type-mismatch"

let emit_mixed_byte_split_concat ?source_instruction ctx components =
  let emit_constant_byte byte =
    emit_load_imm ?source_instruction ctx (hex_of_bytes byte)
  in
  let rec emit_components acc = function
    | [] -> List.rev acc
    | Mixed_byte_split_copy indices :: rest ->
        let copied =
          List.map
            (fun index -> emit_copy ?source_instruction ctx index)
            indices
        in
        emit_components (List.rev_append copied acc) rest
    | Mixed_byte_split_constant bytes :: rest -> (
        match
          split_bytes_by_widths
            (single_byte_field_widths (String.length bytes))
            bytes
        with
        | Error reason ->
            add_ir_source_blocker ctx reason;
            emit_components acc rest
        | Ok chunks ->
            let indices = List.map emit_constant_byte chunks in
            emit_components (List.rev_append indices acc) rest)
  in
  emit_components [] components

let constant_bytes_from_mixed_components = function
  | None -> None
  | Some components ->
      let rec collect acc = function
        | [] -> Some (String.concat "" (List.rev acc))
        | Mixed_byte_split_constant bytes :: rest -> collect (bytes :: acc) rest
        | Mixed_byte_split_copy _ :: _ -> None
      in
      collect [] components

let lower_bytes_concat_instruction ctx circuit instruction =
  match instruction.encoder_payload with
  | None ->
      add_ir_source_blocker ctx
        "official-irsource-bytes-concat-payload-missing"
  | Some payload -> (
      let component_wire_ids =
        assoc_string_list "componentExpressionInputWireIds" payload
      in
      let component_types = assoc_string_list "componentTypes" payload in
      let output_wire_id =
        json_string_value "outputExpressionWireId" payload
      in
      match output_wire_id with
      | None ->
          add_ir_source_blocker ctx
            "official-irsource-bytes-concat-output-missing"
      | Some output_wire_id ->
          let expression_type =
            match json_string_value "expressionType" payload with
            | Some _ as typ -> typ
            | None -> wire_type circuit output_wire_id
          in
          let output_type = wire_type circuit output_wire_id in
          let input_wire_mismatch =
            instruction.input_wire_ids <> component_wire_ids
          in
          let output_wire_mismatch =
            instruction.output_wire_ids <> [ output_wire_id ]
          in
          let component_count_mismatch =
            List.length component_types <> List.length component_wire_ids
          in
          let output_type_mismatch =
            Option.is_some output_type && output_type <> expression_type
          in
          if component_wire_ids = [] then
            add_ir_source_blocker ctx
              "official-irsource-bytes-concat-components-missing";
          if component_count_mismatch then
            add_ir_source_blocker ctx
              "official-irsource-bytes-concat-component-type-count-mismatch";
          if input_wire_mismatch then
            add_ir_source_blocker ctx
              "official-irsource-bytes-concat-input-wire-mismatch";
          if output_wire_mismatch then
            add_ir_source_blocker ctx
              "official-irsource-bytes-concat-output-wire-mismatch";
          if output_type_mismatch then
            add_ir_source_blocker ctx
              "official-irsource-bytes-concat-output-type-mismatch";
          let component_rows =
            if component_count_mismatch then
              Error
                "official-irsource-bytes-concat-component-type-count-mismatch"
            else
              let rec loop ids types acc =
                match (ids, types) with
                | [], [] -> Ok (List.rev acc)
                | wire_id :: rest_ids, typ :: rest_types -> (
                    match
                      ( wire_memory ctx wire_id,
                        wire_widths ctx circuit wire_id,
                        field_byte_widths_for_type (Some typ),
                        wire_type circuit wire_id )
                    with
                    | Error reason, _, _, _
                    | _, Error reason, _, _
                    | _, _, Error reason, _ ->
                        Error reason
                    | Ok indices, Ok wire_widths, Ok type_widths, wire_typ ->
                        if
                          Option.is_some wire_typ && wire_typ <> Some typ
                        then
                          Error
                            "official-irsource-bytes-concat-component-type-mismatch"
                        else
                          loop rest_ids rest_types
                            ((indices, wire_widths, type_widths) :: acc))
                | _ ->
                    Error
                      "official-irsource-bytes-concat-component-type-count-mismatch"
              in
              loop component_wire_ids component_types []
          in
          match
            ( component_rows,
              field_byte_widths_for_type expression_type,
              wire_widths ctx circuit output_wire_id )
          with
          | Error reason, _, _ | _, Error reason, _ | _, _, Error reason ->
              add_ir_source_blocker_or_defer ctx reason
          | Ok component_rows, Ok expected_output_widths, Ok output_widths ->
              let component_indices =
                List.concat
                  (List.map
                     (fun (indices, _wire_widths, _type_widths) -> indices)
                     component_rows)
              in
              let actual_component_widths =
                List.concat
                  (List.map
                     (fun (_indices, wire_widths, _type_widths) -> wire_widths)
                     component_rows)
              in
              let canonical_component_widths =
                List.concat
                  (List.map
                     (fun (_indices, _wire_widths, type_widths) -> type_widths)
                     component_rows)
              in
              let byte_width widths = List.fold_left ( + ) 0 widths in
              let byte_split_component_widths =
                component_rows
                |> List.map (fun (_indices, _wire_widths, type_widths) ->
                       single_byte_field_widths (byte_width type_widths))
                |> List.concat
              in
              let byte_split_output_widths =
                single_byte_field_widths (byte_width expected_output_widths)
              in
              let constant_concat_bytes =
                match
                  constant_bytes_concat_payload ctx circuit component_wire_ids
                    component_types expression_type
                with
                | Ok bytes -> Some bytes
                | Error _ -> None
              in
              let mixed_byte_split_components =
                match
                  mixed_byte_split_concat_components ctx circuit
                    component_wire_ids component_types component_rows
                    expression_type
                with
                | Ok components -> Some components
                | Error _ -> None
              in
              let constant_concat_bytes =
                match constant_concat_bytes with
                | Some _ as bytes -> bytes
                | None ->
                    constant_bytes_from_mixed_components
                      mixed_byte_split_components
              in
              let canonical_concat =
                canonical_component_widths = expected_output_widths
              in
              let byte_split_concat =
                (not canonical_concat)
                && byte_width canonical_component_widths
                   = byte_width expected_output_widths
                && actual_component_widths = byte_split_component_widths
              in
              let component_layout_widths_match =
                List.for_all
                  (fun (_indices, wire_widths, type_widths) ->
                    byte_width wire_widths = byte_width type_widths)
                  component_rows
              in
              let constant_concat =
                (not canonical_concat) && Option.is_some constant_concat_bytes
              in
              let mixed_byte_split_concat =
                (not canonical_concat)
                && (not byte_split_concat)
                && Option.is_some mixed_byte_split_components
                && Option.is_none
                     (constant_bytes_from_mixed_components
                        mixed_byte_split_components)
              in
              let field_partition_concat =
                (not canonical_concat)
                && (not byte_split_concat)
                && (not constant_concat)
                && (not mixed_byte_split_concat)
                && component_layout_widths_match
                && byte_width actual_component_widths
                   = byte_width expected_output_widths
              in
              let effective_output_widths =
                if byte_split_concat || mixed_byte_split_concat then
                  byte_split_output_widths
                else if field_partition_concat then actual_component_widths
                else expected_output_widths
              in
              if
                canonical_concat
                && actual_component_widths <> canonical_component_widths
              then
                add_ir_source_blocker ctx
                  "official-irsource-bytes-concat-component-width-mismatch"
              else if
                (not canonical_concat) && not byte_split_concat
                && not constant_concat
                && not mixed_byte_split_concat
                && not field_partition_concat
              then
                add_ir_source_blocker ctx
                  "official-irsource-bytes-concat-field-alignment-unsupported"
              else if
                output_widths <> expected_output_widths
                && output_widths <> effective_output_widths
              then
                add_ir_source_blocker ctx
                  "official-irsource-bytes-concat-output-width-mismatch"
              else if
                component_wire_ids = [] || component_count_mismatch
                || input_wire_mismatch || output_wire_mismatch
                || output_type_mismatch
              then ()
              else
                match constant_concat_bytes with
                | Some bytes when constant_concat ->
                    emit_bytes_binding ~source_instruction:instruction ctx
                      circuit ~binding_kind:"bytes-concat-output"
                      output_wire_id effective_output_widths bytes
                | _ when mixed_byte_split_concat -> (
                    match mixed_byte_split_components with
                    | Some components ->
                        let output_indices =
                          emit_mixed_byte_split_concat
                            ~source_instruction:instruction ctx components
                        in
                        set_wire_memory ctx
                          ~binding_kind:"bytes-concat-output" circuit
                          output_wire_id effective_output_widths
                          output_indices
                    | None ->
                        add_ir_source_blocker ctx
                          "official-irsource-bytes-concat-field-alignment-unsupported")
                | _ ->
                    let output_indices =
                      List.map
                        (fun component_index ->
                          emit_copy ~source_instruction:instruction ctx
                            component_index)
                        component_indices
                    in
                    set_wire_memory ctx ~binding_kind:"bytes-concat-output"
                      circuit output_wire_id effective_output_widths
                      output_indices)

let payload_or_wire_type payload field circuit wire_id ~mismatch_reason =
  let payload_type = json_string_value field payload in
  let wire_typ = wire_type circuit wire_id in
  match (payload_type, wire_typ) with
  | Some payload_type, Some wire_typ
    when not (String.equal payload_type wire_typ) ->
      Error mismatch_reason
  | Some typ, _ | _, Some typ -> Ok (Some typ)
  | None, None -> Ok None

let binary_left_type payload circuit wire_id =
  payload_or_wire_type payload "leftType" circuit wire_id
    ~mismatch_reason:"official-irsource-binary-op-left-type-mismatch"

let binary_right_type payload circuit wire_id =
  payload_or_wire_type payload "rightType" circuit wire_id
    ~mismatch_reason:"official-irsource-binary-op-right-type-mismatch"

let binary_result_type payload circuit wire_id =
  payload_or_wire_type payload "expressionType" circuit wire_id
    ~mismatch_reason:"official-irsource-binary-op-result-type-mismatch"

let require_binary_boolean_result payload circuit output_wire_id
    ~missing_reason ~unsupported_reason =
  match binary_result_type payload circuit output_wire_id with
  | Error _ as err -> err
  | Ok (Some "Boolean") -> Ok ()
  | Ok (Some _) -> Error unsupported_reason
  | Ok None -> Error missing_reason

let uint_binary_bits payload circuit ~left_wire_id ~right_wire_id
    ~output_wire_id =
  match
    ( binary_left_type payload circuit left_wire_id,
      binary_right_type payload circuit right_wire_id,
      require_binary_boolean_result payload circuit output_wire_id
        ~missing_reason:
          "official-irsource-binary-op-comparison-result-type-missing"
        ~unsupported_reason:
          "official-irsource-binary-op-comparison-result-type-unsupported" )
  with
  | Error reason, _, _ | _, Error reason, _ | _, _, Error reason ->
      Error reason
  | Ok left_type, Ok right_type, Ok () -> (
      match (uint_bits_of_type left_type, uint_bits_of_type right_type) with
      | Some left_bits, Some right_bits when left_bits = right_bits ->
          Ok left_bits
      | Some _, Some _ -> Error "official-irsource-binary-op-width-mismatch"
      | _ -> Error "official-irsource-binary-op-uint-width-missing")

let boolean_binary_types payload circuit ~left_wire_id ~right_wire_id
    ~output_wire_id =
  match
    ( binary_left_type payload circuit left_wire_id,
      binary_right_type payload circuit right_wire_id,
      require_binary_boolean_result payload circuit output_wire_id
        ~missing_reason:
          "official-irsource-binary-op-boolean-result-type-missing"
        ~unsupported_reason:
          "official-irsource-binary-op-boolean-result-type-unsupported" )
  with
  | Error reason, _, _ | _, Error reason, _ | _, _, Error reason ->
      Error reason
  | Ok (Some "Boolean"), Ok (Some "Boolean"), Ok () -> Ok ()
  | Ok None, _, _ | _, Ok None, _ ->
      Error "official-irsource-binary-op-boolean-type-missing"
  | _ -> Error "official-irsource-binary-op-boolean-type-unsupported"

let scalar_equality_binary_types payload circuit ~left_wire_id ~right_wire_id
    ~output_wire_id =
  match
    ( binary_left_type payload circuit left_wire_id,
      binary_right_type payload circuit right_wire_id,
      require_binary_boolean_result payload circuit output_wire_id
        ~missing_reason:
          "official-irsource-binary-op-scalar-equality-result-type-missing"
        ~unsupported_reason:
          "official-irsource-binary-op-scalar-equality-result-type-unsupported" )
  with
  | Error reason, _, _ | _, Error reason, _ | _, _, Error reason ->
      Error reason
  | Ok None, _, _ | _, Ok None, _ ->
      Error "official-irsource-binary-op-scalar-equality-type-missing"
  | Ok (Some left_type), Ok (Some right_type), Ok ()
    when not (String.equal left_type right_type) ->
      Error "official-irsource-binary-op-scalar-equality-type-mismatch"
  | Ok (Some "Boolean"), Ok (Some "Boolean"), Ok () -> Ok ()
  | Ok (Some "Field"), Ok (Some "Field"), Ok () -> Ok ()
  | Ok (Some typ), Ok (Some _), Ok ()
    when Option.is_some (uint_bits_of_type (Some typ)) ->
      Ok ()
  | Ok (Some _), Ok (Some _), Ok () ->
      Error "official-irsource-binary-op-scalar-equality-type-unsupported"

let binary_op_wire_alignment instruction ~left_wire_id ~right_wire_id
    ~output_wire_id =
  if instruction.input_wire_ids <> [ left_wire_id; right_wire_id ] then
    Error "official-irsource-binary-op-input-wire-mismatch"
  else if instruction.output_wire_ids <> [ output_wire_id ] then
    Error "official-irsource-binary-op-output-wire-mismatch"
  else Ok ()

let lower_fixed_bytes_equality_instruction ctx circuit instruction payload ~op
    ~left_wire_id ~right_wire_id ~output_wire_id =
  let is_equality_op =
    match op with "equal" | "==" | "not-equal" | "!=" -> true | _ -> false
  in
  if not is_equality_op then false
  else
    let left_type =
      payload_type_or_wire_type payload "leftType" circuit left_wire_id
    in
    let right_type =
      payload_type_or_wire_type payload "rightType" circuit right_wire_id
    in
    let result_type =
      payload_type_or_wire_type payload "expressionType" circuit output_wire_id
    in
    match (bytes_width_of_type left_type, bytes_width_of_type right_type) with
    | None, None -> false
    | Some _, None | None, Some _ ->
        add_ir_source_blocker ctx
          "official-irsource-binary-op-byte-equality-type-mismatch";
        true
    | Some left_width, Some right_width ->
        if left_width <> right_width then
          (add_ir_source_blocker ctx
             "official-irsource-binary-op-byte-equality-width-mismatch";
           true)
        else (
          let expected_widths = field_byte_widths_for_bytes left_width in
          (match
             ( result_type,
               expected_widths,
               wire_memory ctx left_wire_id,
               wire_memory ctx right_wire_id,
               wire_widths ctx circuit left_wire_id,
               wire_widths ctx circuit right_wire_id,
               wire_widths ctx circuit output_wire_id )
           with
          | _, Error reason, _, _, _, _, _
          | _, _, Error reason, _, _, _, _
          | _, _, _, Error reason, _, _, _
          | _, _, _, _, Error reason, _, _
          | _, _, _, _, _, Error reason, _
          | _, _, _, _, _, _, Error reason ->
              add_ir_source_blocker_or_defer ctx reason
          | Some "Boolean", Ok expected_widths, Ok left_indices,
            Ok right_indices, Ok left_widths, Ok right_widths, Ok output_widths
            ->
              if output_widths <> [ 1 ] then
                add_ir_source_blocker ctx
                  "official-irsource-binary-op-byte-equality-output-width-unsupported"
              else if
                left_widths <> expected_widths || right_widths <> expected_widths
              then
                add_ir_source_blocker ctx
                  "official-irsource-binary-op-byte-equality-field-width-mismatch"
              else if
                List.length left_indices <> List.length expected_widths
                || List.length right_indices <> List.length expected_widths
              then
                add_ir_source_blocker ctx
                  "official-irsource-binary-op-byte-equality-field-count-mismatch"
              else
                let equality_indices =
                  List.map2
                    (fun left_index right_index ->
                      emit_test_eq ~source_instruction:instruction ctx
                        ~a:left_index ~b:right_index)
                    left_indices right_indices
                in
                let output_index =
                  match
                    emit_boolean_and ~source_instruction:instruction ctx
                      equality_indices
                  with
                  | Error reason ->
                      add_ir_source_blocker ctx reason;
                      None
                  | Ok equality_index -> (
                      match op with
                      | "not-equal" | "!=" ->
                          Some
                            (emit_not ~source_instruction:instruction ctx
                               ~a:equality_index)
                      | _ -> Some equality_index)
                in
                Option.iter
                  (fun output_index ->
                    set_wire_memory ctx ~binding_kind:"binary-op-output"
                      circuit output_wire_id output_widths [ output_index ])
                  output_index
          | Some _, _, _, _, _, _, _ ->
              add_ir_source_blocker ctx
                "official-irsource-binary-op-byte-equality-result-type-unsupported"
          | None, _, _, _, _, _, _ ->
              add_ir_source_blocker ctx
                "official-irsource-binary-op-byte-equality-result-type-missing"
          );
          true)

let lower_subtract_one_index_adapter_instruction ctx circuit instruction payload
    ~left_wire_id ~right_wire_id ~output_wire_id =
  if
    binary_subtract_one_index_adapter circuit instruction payload ~left_wire_id
      ~right_wire_id ~output_wire_id
  then (
    (match
       ( wire_memory ctx left_wire_id,
         wire_widths ctx circuit left_wire_id,
         wire_widths ctx circuit output_wire_id )
     with
    | Error reason, _, _ | _, Error reason, _ | _, _, Error reason ->
        add_ir_source_blocker_or_defer ctx reason
    | Ok [ index ], Ok [ 8 ], Ok [ 8 ] ->
        set_wire_memory ctx
          ~binding_kind:"index-access-one-based-subtract-adapter" circuit
          output_wire_id [ 8 ] [ index ]
    | Ok _, Ok _, Ok _ ->
        add_ir_source_blocker ctx
          "official-irsource-index-access-subtract-adapter-width-mismatch");
    true)
  else false

let uint_arithmetic_operator_canonical = function
  | "add" | "+" -> Some "add"
  | "subtract" | "-" -> Some "subtract"
  | "multiply" | "*" -> Some "multiply"
  | "divide" | "/" -> Some "divide"
  | _ -> None

type uint_arithmetic_constant_fold =
  | Uint_arithmetic_not_constant
  | Uint_arithmetic_folded of string
  | Uint_arithmetic_blocked of string

let uint64_type = "Uint<64>"

let z_of_uint_digits digits =
  try Ok (Z.of_string digits)
  with Invalid_argument _ -> Error "official-irsource-uint-literal-malformed"

let uint_arithmetic_constant_fold_decision payload circuit ~op ~left_wire_id
    ~right_wire_id ~output_wire_id =
  match uint_arithmetic_operator_canonical op with
  | None -> Uint_arithmetic_not_constant
  | Some canonical ->
      let left_type =
        payload_type_or_wire_type payload "leftType" circuit left_wire_id
      in
      let right_type =
        payload_type_or_wire_type payload "rightType" circuit right_wire_id
      in
      let output_type =
        payload_type_or_wire_type payload "expressionType" circuit output_wire_id
      in
      if
        left_type <> Some uint64_type
        || right_type <> Some uint64_type
        || output_type <> Some uint64_type
      then Uint_arithmetic_not_constant
      else
        match
          ( uint_literal_wire_digits circuit left_wire_id,
            uint_literal_wire_digits circuit right_wire_id )
        with
        | Some (Error reason), _ | _, Some (Error reason) ->
            Uint_arithmetic_blocked reason
        | Some (Ok left_digits), Some (Ok right_digits) -> (
            match (z_of_uint_digits left_digits, z_of_uint_digits right_digits) with
            | Error reason, _ | _, Error reason ->
                Uint_arithmetic_blocked reason
            | Ok left, Ok right ->
                let encode result =
                  if Z.geq result uint64_upper_bound then
                    Uint_arithmetic_blocked
                      "official-irsource-binary-op-uint-arithmetic-constant-overflow"
                  else Uint_arithmetic_folded (Z.to_string result)
                in
                (match canonical with
                | "add" -> encode (Z.add left right)
                | "subtract" ->
                    if Z.lt left right then
                      Uint_arithmetic_blocked
                        "official-irsource-binary-op-uint-arithmetic-constant-underflow"
                    else encode (Z.sub left right)
                | "multiply" -> encode (Z.mul left right)
                | "divide" ->
                    if Z.equal right Z.zero then
                      Uint_arithmetic_blocked
                        "official-irsource-binary-op-uint-arithmetic-constant-divide-by-zero"
                    else encode (Z.div left right)
                | _ -> Uint_arithmetic_not_constant))
        | _ -> Uint_arithmetic_not_constant

let lower_constant_uint_arithmetic_instruction ctx circuit instruction payload
    ~op ~left_wire_id ~right_wire_id ~output_wire_id =
  match
    uint_arithmetic_constant_fold_decision payload circuit ~op ~left_wire_id
      ~right_wire_id ~output_wire_id
  with
  | Uint_arithmetic_not_constant -> false
  | Uint_arithmetic_blocked reason ->
      add_ir_source_blocker ctx reason;
      true
  | Uint_arithmetic_folded digits -> (
      match wire_widths ctx circuit output_wire_id with
      | Error reason ->
          add_ir_source_blocker_or_defer ctx reason;
          true
      | Ok output_widths ->
          if output_widths <> [ 8 ] then
            add_ir_source_blocker ctx
              "official-irsource-binary-op-uint-arithmetic-constant-output-width-mismatch"
          else
            (match decimal_to_fixed_width_bytes ~width:8 digits with
            | Error "official-irsource-uint-literal-overwide" ->
                add_ir_source_blocker ctx
                  "official-irsource-binary-op-uint-arithmetic-constant-overflow"
            | Error reason -> add_ir_source_blocker ctx reason
            | Ok bytes ->
                let output_index =
                  emit_load_imm ~source_instruction:instruction ctx
                    (hex_of_bytes bytes)
                in
                set_wire_memory ctx
                  ~binding_kind:"binary-op-constant-fold-output" circuit
                  output_wire_id output_widths [ output_index ]);
          true)

(* R7 guard-range (M3): exact-or-abort pin (FU2 semantics) for Uint +/*.
   Field Add/Mul are exact iff the true result cannot wrap the ~253-bit
   scalar field: add needs output bits <= 252, mul needs <= 126. Shapes
   within bounds lower (lower_exact_uint_arithmetic_instruction); every
   other arithmetic shape keeps an honest fail-closed blocker. *)
let uint_arithmetic_exact_field_safe_limit = function
  | "add" -> 252
  | "multiply" -> 126
  | _ -> 0

type uint_arithmetic_exact_shape =
  | Uint_exact_lowerable of { bits : int }
  | Uint_exact_over_width
  | Uint_exact_width_mismatch
  | Uint_exact_legacy

let uint_arithmetic_exact_shape payload circuit ~op ~left_wire_id
    ~right_wire_id ~output_wire_id =
  match uint_arithmetic_operator_canonical op with
  | Some (("add" | "multiply") as canonical) -> (
      let left_type =
        payload_type_or_wire_type payload "leftType" circuit left_wire_id
      in
      let right_type =
        payload_type_or_wire_type payload "rightType" circuit right_wire_id
      in
      let output_type =
        payload_type_or_wire_type payload "expressionType" circuit
          output_wire_id
      in
      match
        ( uint_bits_of_type left_type,
          uint_bits_of_type right_type,
          uint_bits_of_type output_type )
      with
      | Some left_bits, Some right_bits, Some output_bits
        when left_bits = right_bits && right_bits = output_bits ->
          if output_bits <= uint_arithmetic_exact_field_safe_limit canonical
          then Uint_exact_lowerable { bits = output_bits }
          else Uint_exact_over_width
      | Some _, Some _, Some _ -> Uint_exact_width_mismatch
      | _ -> Uint_exact_legacy)
  | _ -> Uint_exact_legacy

let uint_arithmetic_width_mismatch_blocker =
  "official-irsource-binary-op-uint-arithmetic-width-mismatch"

let uint_arithmetic_width_unsupported_blocker =
  "official-irsource-binary-op-uint-arithmetic-width-unsupported"

let uint_arithmetic_policy_blocker payload circuit ~op ~left_wire_id
    ~right_wire_id ~output_wire_id =
  match uint_arithmetic_operator_canonical op with
  | None -> None
  | Some (("add" | "multiply") as canonical) -> (
      match
        uint_arithmetic_exact_shape payload circuit ~op:canonical
          ~left_wire_id ~right_wire_id ~output_wire_id
      with
      | Uint_exact_lowerable _ -> None
      | Uint_exact_over_width -> Some uint_arithmetic_width_unsupported_blocker
      | Uint_exact_width_mismatch -> Some uint_arithmetic_width_mismatch_blocker
      | Uint_exact_legacy -> None)
  | Some canonical ->
      let left_type =
        payload_type_or_wire_type payload "leftType" circuit left_wire_id
      in
      let right_type =
        payload_type_or_wire_type payload "rightType" circuit right_wire_id
      in
      let output_type =
        payload_type_or_wire_type payload "expressionType" circuit output_wire_id
      in
      if
        canonical = "subtract"
        && left_type = Some uint64_type
        && right_type = Some uint64_type
        && output_type = Some uint64_type
      then None
      else if
        Option.is_some (uint_bits_of_type left_type)
        && Option.is_some (uint_bits_of_type right_type)
        && Option.is_some (uint_bits_of_type output_type)
      then
        Some
          ( "official-irsource-binary-op-uint-arithmetic-range-policy-not-pinned:"
          ^ canonical )
      else None

let uint_add_delta_overflow_blocker delta =
  if Z.equal delta Z.one then
    "official-irsource-binary-op-uint-arithmetic-bounded-increment-overflow"
  else
    "official-irsource-binary-op-uint-arithmetic-bounded-add-delta-overflow"

let uint_add_delta_range_too_wide_blocker delta =
  if Z.equal delta Z.one then
    "official-irsource-binary-op-uint-arithmetic-bounded-increment-range-too-wide"
  else
    "official-irsource-binary-op-uint-arithmetic-bounded-add-delta-range-too-wide"

let uint_subtract_delta_underflow_blocker delta =
  if Z.equal delta Z.one then
    "official-irsource-binary-op-uint-arithmetic-bounded-decrement-underflow"
  else
    "official-irsource-binary-op-uint-arithmetic-bounded-subtract-delta-underflow"

let uint_subtract_delta_overflow_blocker delta =
  if Z.equal delta Z.one then
    "official-irsource-binary-op-uint-arithmetic-bounded-decrement-overflow"
  else
    "official-irsource-binary-op-uint-arithmetic-bounded-subtract-delta-overflow"

let uint_subtract_delta_range_too_wide_blocker delta =
  if Z.equal delta Z.one then
    "official-irsource-binary-op-uint-arithmetic-bounded-decrement-range-too-wide"
  else
    "official-irsource-binary-op-uint-arithmetic-bounded-subtract-delta-range-too-wide"

let uint_add_delta_binding_kind delta =
  if Z.equal delta Z.one then "binary-op-bounded-uint-increment-output"
  else "binary-op-bounded-uint-add-delta-output"

let uint_subtract_delta_binding_kind delta =
  if Z.equal delta Z.one then "binary-op-bounded-uint-decrement-output"
  else "binary-op-bounded-uint-subtract-delta-output"

let emit_bounded_uint64_add_delta ctx instruction ~source_index ~source_range
    ~delta =
  let output_range = uint_range_add_delta source_range delta in
  if not (uint_range_is_uint64_safe output_range) then
    Error (uint_add_delta_overflow_blocker delta)
  else if not (uint_range_cardinality_at_most 256 source_range) then
    Error (uint_add_delta_range_too_wide_blocker delta)
  else
    let values = uint_range_values source_range in
    match values with
    | [] -> Error "official-irsource-binary-op-uint-arithmetic-bounded-range-empty"
    | first :: rest -> (
        match
          emit_uint64_z_imm ~source_instruction:instruction ctx
            (Z.add first delta)
        with
        | Error reason -> Error reason
        | Ok initial ->
            let lower_value acc value =
              match
                ( emit_uint64_z_imm ~source_instruction:instruction ctx value,
                  emit_uint64_z_imm ~source_instruction:instruction ctx
                    (Z.add value delta) )
              with
              | Error reason, _ | _, Error reason -> Error reason
              | Ok expected, Ok incremented ->
                  let matches =
                    emit_test_eq ~source_instruction:instruction ctx
                      ~a:source_index ~b:expected
                  in
                  Ok
                    (emit_cond_select ~source_instruction:instruction ctx
                       ~bit:matches ~a:incremented ~b:acc)
            in
            List.fold_left
              (fun acc value ->
                match acc with Error _ as error -> error | Ok acc -> lower_value acc value)
              (Ok initial) rest)

let emit_bounded_uint64_subtract_delta ctx instruction ~source_index
    ~source_range ~delta =
  let output_range = uint_range_subtract_delta source_range delta in
  if not (uint_range_min_at_least delta source_range) then
    Error (uint_subtract_delta_underflow_blocker delta)
  else if not (uint_range_is_uint64_safe output_range) then
    Error (uint_subtract_delta_overflow_blocker delta)
  else if not (uint_range_cardinality_at_most 256 source_range) then
    Error (uint_subtract_delta_range_too_wide_blocker delta)
  else
    let values = uint_range_values source_range in
    match values with
    | [] -> Error "official-irsource-binary-op-uint-arithmetic-bounded-range-empty"
    | first :: rest -> (
        match
          emit_uint64_z_imm ~source_instruction:instruction ctx
            (Z.sub first delta)
        with
        | Error reason -> Error reason
        | Ok initial ->
            let lower_value acc value =
              match
                ( emit_uint64_z_imm ~source_instruction:instruction ctx value,
                  emit_uint64_z_imm ~source_instruction:instruction ctx
                    (Z.sub value delta) )
              with
              | Error reason, _ | _, Error reason -> Error reason
              | Ok expected, Ok decremented ->
                  let matches =
                    emit_test_eq ~source_instruction:instruction ctx
                      ~a:source_index ~b:expected
                  in
                  Ok
                    (emit_cond_select ~source_instruction:instruction ctx
                       ~bit:matches ~a:decremented ~b:acc)
            in
            List.fold_left
              (fun acc value ->
                match acc with Error _ as error -> error | Ok acc -> lower_value acc value)
              (Ok initial) rest)

let lower_bounded_uint64_add_delta_instruction ctx circuit instruction payload
    ~op ~left_wire_id ~right_wire_id ~output_wire_id =
  match uint_arithmetic_operator_canonical op with
  | Some "add" -> (
      let left_type =
        payload_type_or_wire_type payload "leftType" circuit left_wire_id
      in
      let right_type =
        payload_type_or_wire_type payload "rightType" circuit right_wire_id
      in
      let output_type =
        payload_type_or_wire_type payload "expressionType" circuit output_wire_id
      in
      if
        left_type <> Some uint64_type
        || right_type <> Some uint64_type
        || output_type <> Some uint64_type
      then false
      else
        match
          ( wire_uint_range ctx left_wire_id,
            wire_uint_range ctx right_wire_id,
            scalar_wire_memory ctx left_wire_id,
            scalar_wire_memory ctx right_wire_id,
            wire_widths ctx circuit output_wire_id )
        with
        | Some left_range, Some right_range, Ok left_index, Ok right_index,
          Ok [ 8 ] -> (
            match
              ( uint_positive_literal_delta circuit left_wire_id left_range,
                uint_positive_literal_delta circuit right_wire_id right_range )
            with
            | Some delta, _
              when uint_range_is_uint64_safe right_range
                   && uint_range_cardinality_at_most 256 right_range -> (
                let output_range = uint_range_add_delta right_range delta in
                match
                  emit_bounded_uint64_add_delta ctx instruction
                    ~source_index:right_index ~source_range:right_range ~delta
                with
                | Error reason -> add_ir_source_blocker ctx reason
                | Ok output_index ->
                    set_wire_memory ctx
                      ~binding_kind:(uint_add_delta_binding_kind delta)
                      circuit output_wire_id [ 8 ] [ output_index ];
                    set_wire_uint_range ctx output_wire_id output_range);
                true
            | _, Some delta
              when uint_range_is_uint64_safe left_range
                   && uint_range_cardinality_at_most 256 left_range -> (
                let output_range = uint_range_add_delta left_range delta in
                match
                  emit_bounded_uint64_add_delta ctx instruction
                    ~source_index:left_index ~source_range:left_range ~delta
                with
                | Error reason -> add_ir_source_blocker ctx reason
                | Ok output_index ->
                    set_wire_memory ctx
                      ~binding_kind:(uint_add_delta_binding_kind delta)
                      circuit output_wire_id [ 8 ] [ output_index ];
                    set_wire_uint_range ctx output_wire_id output_range);
                true
            | _ -> false)
        | _, _, Error reason, _, _
        | _, _, _, Error reason, _
        | _, _, _, _, Error reason ->
            add_ir_source_blocker_or_defer ctx reason;
            true
        | _ -> false)
  | _ -> false

let lower_bounded_uint64_subtract_delta_instruction ctx circuit instruction payload
    ~op ~left_wire_id ~right_wire_id ~output_wire_id =
  match uint_arithmetic_operator_canonical op with
  | Some "subtract" -> (
      let left_type =
        payload_type_or_wire_type payload "leftType" circuit left_wire_id
      in
      let right_type =
        payload_type_or_wire_type payload "rightType" circuit right_wire_id
      in
      let output_type =
        payload_type_or_wire_type payload "expressionType" circuit output_wire_id
      in
      if
        left_type <> Some uint64_type
        || right_type <> Some uint64_type
        || output_type <> Some uint64_type
      then false
      else
        match
          ( wire_uint_range ctx left_wire_id,
            wire_uint_range ctx right_wire_id,
            scalar_wire_memory ctx left_wire_id,
            scalar_wire_memory ctx right_wire_id,
            wire_widths ctx circuit output_wire_id )
        with
        | Some left_range, Some right_range, Ok left_index, Ok _right_index,
          Ok [ 8 ] -> (
            match uint_positive_literal_delta circuit right_wire_id right_range with
            | Some delta
              when uint_range_is_uint64_safe left_range
                   && uint_range_cardinality_at_most 256 left_range -> (
                let output_range = uint_range_subtract_delta left_range delta in
                match
                  emit_bounded_uint64_subtract_delta ctx instruction
                    ~source_index:left_index ~source_range:left_range ~delta
                with
                | Error reason -> add_ir_source_blocker ctx reason
                | Ok output_index ->
                    set_wire_memory ctx
                      ~binding_kind:(uint_subtract_delta_binding_kind delta)
                      circuit output_wire_id [ 8 ] [ output_index ];
                    set_wire_uint_range ctx output_wire_id output_range);
                true
            | _ -> false)
        | _, _, Error reason, _, _
        | _, _, _, Error reason, _
        | _, _, _, _, Error reason ->
            add_ir_source_blocker_or_defer ctx reason;
            true
        | _ -> false)
  | _ -> false

(* R7 guard-range (M3): exact-or-abort Uint +/* lowering. Strict type
   getters (payload/wire disagreement refuses with the mismatch reason);
   uniform Uint shapes within the field-safe limit emit field Add/Mul +
   constrain_bits on the result. In-range values compute exactly (no
   field wrap possible); overflow aborts (upstream preprocess bails on
   the bit bound; synthesis asserts it). Returns the result index, or
   None after recording an honest blocker. *)
let lower_exact_uint_arithmetic_instruction ctx circuit instruction payload
    ~op ~left_wire_id ~right_wire_id ~output_wire_id ~left_index
    ~right_index ~output_widths =
  match uint_arithmetic_operator_canonical op with
  | Some (("add" | "multiply") as canonical) -> (
      match
        ( binary_left_type payload circuit left_wire_id,
          binary_right_type payload circuit right_wire_id,
          binary_result_type payload circuit output_wire_id )
      with
      | Error reason, _, _ | _, Error reason, _ | _, _, Error reason ->
          add_ir_source_blocker ctx reason;
          None
      | Ok left_type, Ok right_type, Ok output_type -> (
          match
            ( uint_bits_of_type left_type,
              uint_bits_of_type right_type,
              uint_bits_of_type output_type )
          with
          | Some left_bits, Some right_bits, Some output_bits
            when left_bits = right_bits && right_bits = output_bits ->
              if
                output_bits
                > uint_arithmetic_exact_field_safe_limit canonical
              then (
                add_ir_source_blocker ctx
                  uint_arithmetic_width_unsupported_blocker;
                None)
              else if output_widths <> [ output_bits / 8 ] then (
                add_ir_source_blocker ctx
                  uint_arithmetic_width_mismatch_blocker;
                None)
              else
                let result_index =
                  match canonical with
                  | "add" ->
                      emit_add ~source_instruction:instruction ctx ~a:left_index
                        ~b:right_index
                  | _ ->
                      emit_mul ~source_instruction:instruction ctx ~a:left_index
                        ~b:right_index
                in
                emit_constrain_bits ctx result_index output_bits;
                Some result_index
          | Some _, Some _, Some _ ->
              add_ir_source_blocker ctx
                uint_arithmetic_width_mismatch_blocker;
              None
          | _ -> (
              match
                uint_arithmetic_policy_blocker payload circuit ~op
                  ~left_wire_id ~right_wire_id ~output_wire_id
              with
              | Some blocker ->
                  add_ir_source_blocker ctx blocker;
                  None
              | None ->
                  add_ir_source_blocker ctx
                    ("official-irsource-binary-op-unsupported:" ^ op);
                  None)))
  | _ -> (
      match
        uint_arithmetic_policy_blocker payload circuit ~op ~left_wire_id
          ~right_wire_id ~output_wire_id
      with
      | Some blocker ->
          add_ir_source_blocker ctx blocker;
          None
      | None ->
          add_ir_source_blocker ctx
            ("official-irsource-binary-op-unsupported:" ^ op);
          None)

let lower_checked_uint64_subtract_instruction ctx circuit instruction payload
    ~op ~left_wire_id ~right_wire_id ~output_wire_id ~left_index ~right_index
    ~output_widths =
  match uint_arithmetic_operator_canonical op with
  | Some "subtract" -> (
      match
        ( binary_left_type payload circuit left_wire_id,
          binary_right_type payload circuit right_wire_id,
          binary_result_type payload circuit output_wire_id )
      with
      | Error reason, _, _ | _, Error reason, _ | _, _, Error reason ->
          add_ir_source_blocker ctx reason;
          None
      | Ok left_type, Ok right_type, Ok output_type ->
          if
            uint_bits_of_type left_type <> Some 64
            || uint_bits_of_type right_type <> Some 64
            || uint_bits_of_type output_type <> Some 64
          then None
          else if output_widths <> [ 8 ] then (
            add_ir_source_blocker ctx uint_arithmetic_width_mismatch_blocker;
            None)
          else
            let underflow =
              emit_less_than ~source_instruction:instruction ctx
                ~a:left_index ~b:right_index ~bits:64
            in
            let valid =
              emit_not ~source_instruction:instruction ctx ~a:underflow
            in
            emit_assert ~source_instruction:instruction ctx valid;
            let neg_right =
              emit_neg ~source_instruction:instruction ctx ~a:right_index
            in
            let result =
              emit_add ~source_instruction:instruction ctx ~a:left_index
                ~b:neg_right
            in
            emit_constrain_bits ctx result 64;
            Some result)
  | _ -> None

let lower_binary_op_instruction ctx circuit instruction =
  match instruction.encoder_payload with
  | Some payload -> (
      match
        ( json_string_value "operatorKind" payload,
          json_string_value "operator" payload,
          json_string_value "leftInputWireId" payload,
          json_string_value "rightInputWireId" payload,
          json_string_value "outputExpressionWireId" payload )
      with
      | _, _, _, _, None ->
          add_ir_source_blocker ctx "official-irsource-binary-op-output-missing"
      | _, _, None, _, _ | _, _, _, None, _ ->
          add_ir_source_blocker ctx "official-irsource-binary-op-input-missing"
      | operator_kind, operator, Some left_wire_id, Some right_wire_id,
        Some output_wire_id -> (
          let op =
            match operator_kind with
            | Some value -> value
            | None -> Option.value operator ~default:""
          in
          match
            binary_op_wire_alignment instruction ~left_wire_id ~right_wire_id
              ~output_wire_id
          with
          | Error reason -> add_ir_source_blocker ctx reason
          | Ok () ->
              if
                lower_subtract_one_index_adapter_instruction ctx circuit
                  instruction payload ~left_wire_id ~right_wire_id
                  ~output_wire_id
              then ()
              else if
                lower_fixed_bytes_equality_instruction ctx circuit instruction
                  payload ~op ~left_wire_id ~right_wire_id ~output_wire_id
              then ()
              else if
                lower_constant_uint_arithmetic_instruction ctx circuit
                  instruction payload ~op ~left_wire_id ~right_wire_id
                  ~output_wire_id
              then ()
              else if
                lower_bounded_uint64_add_delta_instruction ctx circuit
                  instruction payload ~op ~left_wire_id ~right_wire_id
                  ~output_wire_id
              then ()
              else if
                lower_bounded_uint64_subtract_delta_instruction ctx circuit
                  instruction payload ~op ~left_wire_id ~right_wire_id
                  ~output_wire_id
              then ()
              else
                match
                  ( scalar_wire_memory ctx left_wire_id,
                    scalar_wire_memory ctx right_wire_id,
                    wire_widths ctx circuit output_wire_id )
                with
                | Error reason, _, _
                | _, Error reason, _
                | _, _, Error reason ->
                    add_ir_source_blocker_or_defer ctx reason
                | Ok left_index, Ok right_index, Ok output_widths ->
                    let emit_comparison less_a less_b =
                      match
                        uint_binary_bits payload circuit ~left_wire_id
                          ~right_wire_id ~output_wire_id
                      with
                      | Error reason ->
                          add_ir_source_blocker ctx reason;
                          None
                      | Ok bits ->
                          if output_widths <> [ 1 ] then (
                            add_ir_source_blocker ctx
                              "official-irsource-binary-op-comparison-output-width-unsupported";
                            None)
                          else
                            Some
                              (emit_less_than ~source_instruction:instruction
                                 ctx ~a:less_a ~b:less_b ~bits)
                    in
                    let emit_boolean_select_lazy select_a select_b =
                      match
                        boolean_binary_types payload circuit ~left_wire_id
                          ~right_wire_id ~output_wire_id
                      with
                      | Error reason ->
                          add_ir_source_blocker ctx reason;
                          None
                      | Ok () ->
                          if output_widths <> [ 1 ] then (
                            add_ir_source_blocker ctx
                              "official-irsource-binary-op-boolean-width-unsupported";
                            None)
                          else
                            let select_a = select_a () in
                            let select_b = select_b () in
                            Some
                              (emit_cond_select ~source_instruction:instruction
                                 ctx ~bit:left_index ~a:select_a ~b:select_b)
                    in
                    let emit_scalar_equality () =
                      match
                        scalar_equality_binary_types payload circuit
                          ~left_wire_id ~right_wire_id ~output_wire_id
                      with
                      | Error reason ->
                          add_ir_source_blocker ctx reason;
                          None
                      | Ok () ->
                          if output_widths <> [ 1 ] then (
                            add_ir_source_blocker ctx
                              "official-irsource-binary-op-scalar-equality-output-width-unsupported";
                            None)
                          else
                            Some
                              (emit_test_eq ~source_instruction:instruction ctx
                                 ~a:left_index ~b:right_index)
                    in
                    let output_index =
                      match op with
                      | "and" | "&&" ->
                          emit_boolean_select_lazy
                            (fun () -> right_index)
                            (fun () ->
                              emit_load_imm ~source_instruction:instruction ctx
                                "00")
                      | "or" | "||" ->
                          emit_boolean_select_lazy
                            (fun () ->
                              emit_load_imm ~source_instruction:instruction ctx
                                "01")
                            (fun () -> right_index)
                      | "equal" | "==" -> emit_scalar_equality ()
                      | "not-equal" | "!=" -> (
                          match emit_scalar_equality () with
                          | None -> None
                          | Some equal_index ->
                              Some
                                (emit_not ~source_instruction:instruction ctx
                                   ~a:equal_index))
                      | "less-than" | "<" ->
                          emit_comparison left_index right_index
                      | "greater-than" | ">" ->
                          emit_comparison right_index left_index
                      | "less-or-equal" | "<=" -> (
                          match emit_comparison right_index left_index with
                          | None -> None
                          | Some greater_index ->
                              Some
                                (emit_not ~source_instruction:instruction ctx
                                   ~a:greater_index))
                      | "greater-or-equal" | ">=" -> (
                          match emit_comparison left_index right_index with
                          | None -> None
                          | Some less_index ->
                              Some
                                (emit_not ~source_instruction:instruction ctx
                                   ~a:less_index))
                      | "add" | "+" | "multiply" | "*" ->
                          lower_exact_uint_arithmetic_instruction ctx circuit
                            instruction payload ~op ~left_wire_id
                            ~right_wire_id ~output_wire_id ~left_index
                            ~right_index ~output_widths
                      | "subtract" | "-" ->
                          (match
                             lower_checked_uint64_subtract_instruction ctx
                               circuit instruction payload ~op ~left_wire_id
                               ~right_wire_id ~output_wire_id ~left_index
                               ~right_index ~output_widths
                           with
                          | Some result -> Some result
                          | None ->
                              (match
                                 uint_arithmetic_policy_blocker payload circuit
                                   ~op ~left_wire_id ~right_wire_id
                                   ~output_wire_id
                               with
                              | Some blocker -> add_ir_source_blocker ctx blocker
                              | None ->
                                  add_ir_source_blocker ctx
                                    ("official-irsource-binary-op-unsupported:" ^ op));
                              None)
                      | unsupported ->
                          (match
                             uint_arithmetic_policy_blocker payload circuit
                               ~op:unsupported ~left_wire_id ~right_wire_id
                               ~output_wire_id
                           with
                          | Some blocker -> add_ir_source_blocker ctx blocker
                          | None ->
                              add_ir_source_blocker ctx
                                ( "official-irsource-binary-op-unsupported:"
                                ^ unsupported ));
                          None
                    in
                    match output_index with
                    | None -> ()
                    | Some output_index ->
                        set_wire_memory ctx ~binding_kind:"binary-op-output"
                          circuit output_wire_id output_widths [ output_index ]))
  | None -> add_ir_source_blocker ctx "official-irsource-binary-op-payload-missing"

let wire_role circuit wire_id =
  match wire_by_id_tables (dependency_tables circuit) wire_id with
  | None -> None
  | Some wire -> wire.role

let map_lookup_semantic_blockers ~snapshot_commitment_bound
    ~membership_proof_input_bound
    ~selected_value_membership_binding_input_bound =
  (if snapshot_commitment_bound then []
   else [ "official-irsource-map-lookup-root-binding-missing" ])
  @
  (if membership_proof_input_bound then
     [ map_membership_proof_semantic_blocker ]
   else [ "official-irsource-map-lookup-membership-proof-missing" ])
  @
  if selected_value_membership_binding_input_bound then
    [ map_selected_value_membership_binding_semantic_blocker ]
  else [ "official-irsource-map-lookup-selected-value-membership-binding-missing" ]

let map_lookup_duplicate_key_policy =
  "replay-adapter-rejects-duplicate-normalized-map-keys-v1"

let map_lookup_duplicate_key_policy_status =
  "adapter-rejects-duplicate-normalized-map-keys-before-proof-runner"

(* Lane M2b/E3: a map lookup that is not wired through the transcript
   op program (undisclosed key, unsupported map/value type, or the legacy
   non-transcript path) fails closed on this token — never silently prove
   an unbound read. *)
let map_lookup_transcript_unbound_blocker =
  "official-irsource-map-lookup-transcript-unbound"

let map_lookup_required_evidence =
  [
    "disclosed-key";
    "claimed-value-public-input";
    "duplicate-key-rejection";
  ]

let map_lookup_wire_role_supported = function
  | Some (Ledger | Ledger_read | Public_input | Public_argument | Linkage) -> true
  | _ -> false

type map_lookup_wire_role_resolution =
  | Map_lookup_wire_unresolved
  | Map_lookup_wire_not_map
  | Map_lookup_wire_role_unsupported of wire_role option
  | Map_lookup_wire_role_supported of wire_role option

let map_lookup_wire_role_resolution circuit wire_id =
  match wire_by_id_tables (dependency_tables circuit) wire_id with
  | None -> Map_lookup_wire_unresolved
  | Some _ ->
      let map_wires =
        equivalent_reference_wire_ids circuit wire_id
        |> List.filter_map (wire_by_id_tables (dependency_tables circuit))
        |> List.filter (fun (wire : wire) -> map_shaped_type wire.typ)
      in
      if map_wires = [] then Map_lookup_wire_not_map
      else
        match
          List.find_opt
            (fun (wire : wire) -> map_lookup_wire_role_supported wire.role)
            map_wires
        with
        | Some wire -> Map_lookup_wire_role_supported wire.role
        | None ->
            let role =
              match wire_by_id_tables (dependency_tables circuit) wire_id with
              | Some wire when map_shaped_type wire.typ -> wire.role
              | _ -> (List.hd map_wires).role
            in
            Map_lookup_wire_role_unsupported role

let map_lookup_wire_blockers circuit wire_id =
  match map_lookup_wire_role_resolution circuit wire_id with
  | Map_lookup_wire_unresolved ->
      [ "official-irsource-map-lookup-map-wire-unresolved" ]
  | Map_lookup_wire_not_map ->
      [ "official-irsource-map-lookup-map-wire-not-map" ]
  | Map_lookup_wire_role_unsupported _ ->
      [ "official-irsource-map-lookup-map-wire-role-unsupported" ]
  | Map_lookup_wire_role_supported _ -> []

let map_lookup_wire_resolved_role circuit wire_id =
  match map_lookup_wire_role_resolution circuit wire_id with
  | Map_lookup_wire_role_supported role
  | Map_lookup_wire_role_unsupported role ->
      role
  | Map_lookup_wire_unresolved | Map_lookup_wire_not_map -> None

let data_constr_extraction_input_bound circuit ~instruction_id ~output_wire_id =
  List.exists
    (fun
      ( candidate_instruction_id,
        _function_name,
        candidate_output_wire_id,
        _result_type,
        _widths )
    ->
      String.equal candidate_instruction_id instruction_id
      && String.equal candidate_output_wire_id output_wire_id)
    (data_constr_extraction_inputs circuit)

let data_constr_result_type_blockers function_name result_type =
  match data_constr_result_widths function_name result_type with
  | Ok _ -> []
  | Error "official-irsource-data-constr-result-type-unsupported" ->
      [ "official-irsource-data-constr-result-type-unsupported" ]
  | Error "official-irsource-data-constr-result-type-missing" ->
      [ "official-irsource-data-constr-expression-type-missing" ]
  | Error _ -> [ "official-irsource-data-constr-expression-type-mismatch" ]

let data_constr_presemantic_blockers circuit instruction =
  match instruction.encoder_payload with
  | None -> [ "official-irsource-data-constr-payload-missing" ]
  | Some payload ->
      let function_name = json_string_value "functionName" payload in
      let argument_wire_ids = data_constr_payload_argument_wire_ids payload in
      let output_wire_id = json_string_value "outputExpressionWireId" payload in
      let function_blockers, expected_argument_types =
        match function_name with
        | None ->
            ([ "official-irsource-data-constr-function-missing" ], None)
        | Some function_name -> (
            match data_constr_expected_argument_types function_name with
            | None ->
                ( [
                    "official-irsource-data-constr-function-unsupported:"
                    ^ function_name;
                  ],
                  None )
            | Some expected_argument_types -> ([], Some expected_argument_types))
      in
      let output_blockers =
        match output_wire_id with
        | None -> [ "official-irsource-data-constr-output-missing" ]
        | Some _ -> []
      in
      let input_wire_blockers =
        if argument_wire_ids = instruction.input_wire_ids then []
        else [ "official-irsource-data-constr-input-wire-mismatch" ]
      in
      let output_wire_blockers =
        match output_wire_id with
        | Some output_wire_id
          when instruction.output_wire_ids <> [ output_wire_id ] ->
            [ "official-irsource-data-constr-output-wire-mismatch" ]
        | _ -> []
      in
      let arity_blockers =
        match expected_argument_types with
        | Some expected_argument_types
          when List.length argument_wire_ids
               <> List.length expected_argument_types ->
            [ "official-irsource-data-constr-arity-unsupported" ]
        | _ -> []
      in
      let argument_type_blockers =
        match expected_argument_types with
        | Some expected_argument_types
          when List.length argument_wire_ids
               = List.length expected_argument_types
               && not
                    (data_constr_argument_types_match circuit argument_wire_ids
                       expected_argument_types) ->
            [ "official-irsource-data-constr-argument-type-mismatch" ]
        | _ -> []
      in
      let result_type_blockers, output_type_blockers =
        match (function_name, expected_argument_types, output_wire_id) with
        | Some function_name, Some _, Some output_wire_id ->
            let result_type =
              data_constr_result_type payload circuit output_wire_id
            in
            let output_type = data_constr_wire_type circuit output_wire_id in
            let output_type_blockers =
              match output_type with
              | Some _ when output_type <> result_type ->
                  [ "official-irsource-data-constr-output-type-mismatch" ]
              | _ -> []
            in
            ( data_constr_result_type_blockers function_name result_type,
              output_type_blockers )
        | _ -> ([], [])
      in
      let extraction_bound_blockers =
        match (function_name, expected_argument_types, output_wire_id) with
        | Some _, Some _, Some output_wire_id
          when data_constr_extraction_input_bound circuit
                 ~instruction_id:instruction.instruction_id ~output_wire_id ->
            []
        | Some _, Some _, Some _ ->
            [ "official-irsource-data-constr-output-proof-input-unbound" ]
        | _ -> []
      in
      unique_strings
        (function_blockers @ output_blockers @ input_wire_blockers
       @ output_wire_blockers @ arity_blockers @ argument_type_blockers
       @ result_type_blockers @ output_type_blockers
       @ extraction_bound_blockers)

let data_constr_static_blockers circuit instruction =
  unique_strings
    (data_constr_presemantic_blockers circuit instruction
    @ data_constr_semantic_blockers)

let lower_data_constr_call_instruction ctx circuit instruction =
  data_constr_static_blockers circuit instruction
  |> List.iter (add_ir_source_blocker ctx)

let map_lookup_snapshot_commitment_bound circuit ~instruction_id ~map_wire_id =
  List.exists
    (fun (candidate_instruction_id, commitment_map_wire_id, _widths) ->
      String.equal candidate_instruction_id instruction_id
      && String.equal commitment_map_wire_id map_wire_id)
    (map_lookup_snapshot_commitment_inputs circuit)

let map_lookup_membership_proof_input_bound circuit ~instruction_id
    ~map_wire_id ~key_wire_id ~output_wire_id =
  List.exists
    (fun
      ( candidate_instruction_id,
        candidate_map_wire_id,
        candidate_key_wire_id,
        candidate_output_wire_id,
        _widths )
    ->
      String.equal candidate_instruction_id instruction_id
      && String.equal candidate_map_wire_id map_wire_id
      && String.equal candidate_key_wire_id key_wire_id
      && String.equal candidate_output_wire_id output_wire_id)
    (map_lookup_membership_proof_inputs circuit)

let map_lookup_membership_proof_bound circuit ~instruction_id ~map_wire_id
    ~key_wire_id ~output_wire_id =
  map_lookup_snapshot_commitment_bound circuit ~instruction_id ~map_wire_id
  && map_lookup_membership_proof_input_bound circuit ~instruction_id
       ~map_wire_id ~key_wire_id ~output_wire_id

let map_lookup_selected_value_membership_binding_input_bound circuit
    ~instruction_id ~map_wire_id ~key_wire_id ~output_wire_id =
  List.exists
    (fun
      ( candidate_instruction_id,
        candidate_map_wire_id,
        candidate_key_wire_id,
        candidate_output_wire_id,
        _widths )
    ->
      String.equal candidate_instruction_id instruction_id
      && String.equal candidate_map_wire_id map_wire_id
      && String.equal candidate_key_wire_id key_wire_id
      && String.equal candidate_output_wire_id output_wire_id)
    (map_lookup_selected_value_membership_binding_inputs circuit)

(* Lane M2b/E3: the map lookup lowers as a transcript-bound read. The
   skeleton prologue binds the claimed result as a public input and
   declares the dup/idx/idx/popeq op program (C1 read capture:
   ANALYSIS §2.1/2.2 — the disclosed key rides the second Idx path as a
   Value, the popeq claims the result fields). This lowering only
   validates shape; a lookup whose output wire is not transcript-bound
   (undisclosed key, unsupported type, legacy path) fails closed instead
   of proving an unbound value. *)
let lower_map_lookup_instruction ctx circuit instruction =
  match instruction.encoder_payload with
  | None ->
      add_ir_source_blocker ctx "official-irsource-map-lookup-payload-missing"
  | Some payload -> (
      match
        ( json_string_value "mapInputWireId" payload,
          json_string_value "keyInputWireId" payload,
          json_string_value "outputExpressionWireId" payload )
      with
      | None, _, _ ->
          add_ir_source_blocker ctx "official-irsource-map-lookup-map-input-missing"
      | _, None, _ ->
          add_ir_source_blocker ctx "official-irsource-map-lookup-key-input-missing"
      | _, _, None ->
          add_ir_source_blocker ctx "official-irsource-map-lookup-output-missing"
      | Some map_wire_id, Some key_wire_id, Some output_wire_id ->
          let map_type = json_string_value "mapType" payload in
          let key_type =
            payload_type_or_wire_type payload "keyType" circuit key_wire_id
          in
          let expression_type =
            payload_type_or_wire_type payload "expressionType" circuit
              output_wire_id
          in
          let map_type_blockers =
            match map_type_parts map_type with
            | Some (declared_key_type, declared_value_type) ->
                (if Some declared_key_type = key_type then []
                 else [ "official-irsource-map-lookup-key-type-mismatch" ])
                @
                if Some declared_value_type = expression_type then []
                else [ "official-irsource-map-lookup-value-type-mismatch" ]
            | None -> [ "official-irsource-map-lookup-map-type-unsupported" ]
          in
          let map_wire_blockers =
            map_lookup_wire_blockers circuit map_wire_id
          in
          let key_width_blockers =
            match key_type with
            | None -> [ "official-irsource-map-lookup-key-type-missing" ]
            | Some typ -> (
                match field_byte_widths_for_identity_type (Some typ) with
                | Ok _ -> []
                | Error _ -> [ "official-irsource-map-lookup-key-type-unsupported" ])
          in
          let output_width_blockers =
            match expression_type with
            | None -> [ "official-irsource-map-lookup-value-type-missing" ]
            | Some typ -> (
                match field_byte_widths_for_identity_type (Some typ) with
                | Ok _ -> []
                | Error _ ->
                    [ "official-irsource-map-lookup-value-type-unsupported" ])
          in
          (* The prologue binds the output wire (public-input result vars
             + op program) before lowering runs; an unbound output means
             this read is NOT transcript-wired — fail closed. *)
          let transcript_bound =
            match wire_memory ctx output_wire_id with
            | Ok _ -> true
            | Error _ -> false
          in
          List.iter (add_ir_source_blocker ctx)
            (unique_strings
               (map_type_blockers @ map_wire_blockers @ key_width_blockers
               @ output_width_blockers
               @ (if transcript_bound then []
                  else [ map_lookup_transcript_unbound_blocker ]))))

let map_insert_promoted_status = "promoted-map-output-insert-v1"

let map_insert_structured_output_policy =
  "adapter-groups-key-value-output-fields-by-map-write-instruction-v1"

let map_insert_map_wire circuit instruction map_name =
  let output_candidates =
    instruction.output_wire_ids
    |> List.filter_map (wire_by_id_tables (dependency_tables circuit))
  in
  match
    output_candidates |> List.find_opt (fun wire -> map_shaped_type wire.typ)
  with
  | Some _ as wire -> wire
  | None ->
      circuit.wires
      |> List.find_opt (fun wire ->
             map_shaped_type wire.typ
             &&
             (wire.value_name = Some map_name || wire.source_name = Some map_name))

let map_insert_map_wire_id circuit instruction map_name =
  map_insert_map_wire circuit instruction map_name
  |> Option.map (fun (wire : wire) -> wire.wire_id)

let map_insert_map_wire_ledger_write circuit wire_id =
  List.mem wire_id circuit.ledger_write_wire_ids
  ||
  match wire_by_id_tables (dependency_tables circuit) wire_id with
  | Some { role = Some Ledger_write; _ } -> true
  | _ -> false

let map_insert_payload_value_type payload circuit value_wire_id =
  match json_string_value "valueType" payload with
  | Some _ as typ -> typ
  | None -> (
      match json_string_value "mapValueType" payload with
      | Some _ as typ -> typ
      | None -> wire_type circuit value_wire_id)

let map_insert_declared_types circuit instruction payload ~map_name
    ~key_wire_id ~value_wire_id =
  match map_insert_map_wire circuit instruction map_name with
  | Some wire -> (
      match map_type_parts wire.typ with
      | Some (key_type, value_type) -> (Some key_type, Some value_type)
      | None ->
          ( wire_type circuit key_wire_id,
            map_insert_payload_value_type payload circuit value_wire_id ))
  | None ->
      ( wire_type circuit key_wire_id,
        map_insert_payload_value_type payload circuit value_wire_id )

(* M2b BUG-2 (official-irsource-map-insert-value-type-unsupported):
   DATA-valued maps lower their value boundary to "Field"
   (compact_type_of_map_type, backend.ml), so map-insert widths go
   through the Field identity path instead of the Bytes/Uint/Boolean
   scalar table. *)
let map_insert_type_width_blocker ~field = function
  | None -> [ "official-irsource-map-insert-" ^ field ^ "-type-missing" ]
  | Some typ -> (
      match field_byte_widths_for_identity_type (Some typ) with
      | Ok _ -> []
      | Error _ ->
          [ "official-irsource-map-insert-" ^ field ^ "-type-unsupported" ])

let map_insert_type_widths ~field = function
  | None -> Error ("official-irsource-map-insert-" ^ field ^ "-type-missing")
  | Some typ -> (
      match field_byte_widths_for_identity_type (Some typ) with
      | Ok widths -> Ok widths
      | Error _ ->
          Error ("official-irsource-map-insert-" ^ field ^ "-type-unsupported"))

let map_insert_supported_shape_blockers circuit instruction payload =
  match
    ( json_string_value "mapName" payload,
      json_string_value "keyExpressionInputWireId" payload,
      json_string_value "valueExpressionInputWireId" payload )
  with
  | None, _, _ -> [ "official-irsource-map-insert-map-name-missing" ]
  | _, None, _ -> [ "official-irsource-map-insert-key-input-missing" ]
  | _, _, None -> [ "official-irsource-map-insert-value-input-missing" ]
  | Some map_name, Some key_wire_id, Some value_wire_id ->
      let disclosure =
        Option.value (json_bool_value "disclosure" payload) ~default:false
      in
      let operation = json_string_value "mapWriteOperation" payload in
      let read_modify =
        Option.value (json_bool_value "mapReadModifyWrite" payload)
          ~default:true
      in
      let semantics = json_string_value "mapWriteSemantics" payload in
      let read_modify_operator =
        json_string_value "mapReadModifyOperator" payload
      in
      let map_wire_id =
        map_insert_map_wire_id circuit instruction map_name
      in
      let key_type, value_type =
        map_insert_declared_types circuit instruction payload ~map_name
          ~key_wire_id ~value_wire_id
      in
      let key_wire_type = wire_type circuit key_wire_id in
      let value_wire_type = wire_type circuit value_wire_id in
      unique_strings
        ((if disclosure then []
          else [ "official-irsource-map-insert-disclosure-required" ])
        @
        (if
           (operation = Some "insert" && semantics = Some "insert"
           && not read_modify && Option.is_none read_modify_operator)
           || (operation = Some "add" && semantics = Some "read-modify-write"
              && read_modify && read_modify_operator = Some "+")
           || (operation = Some "subtract"
              && semantics = Some "read-modify-write" && read_modify
              && read_modify_operator = Some "-")
         then []
         else [ "official-irsource-map-insert-read-modify-semantics-not-lowered" ])
        @
        (match map_wire_id with
        | None -> [ "official-irsource-map-insert-map-output-missing" ]
        | Some wire_id ->
            (match wire_by_id_tables (dependency_tables circuit) wire_id with
            | Some wire when map_shaped_type wire.typ -> []
            | Some _ -> [ "official-irsource-map-insert-map-wire-not-map" ]
            | None -> [ "official-irsource-map-insert-map-output-unresolved" ])
            @
            if map_insert_map_wire_ledger_write circuit wire_id then []
            else [ "official-irsource-map-insert-ledger-write-required" ])
        @ (match (key_type, key_wire_type) with
          | Some expected, Some actual when not (String.equal expected actual) ->
              [ "official-irsource-map-insert-key-type-mismatch" ]
          | _ -> [])
        @ (match (value_type, value_wire_type) with
          | Some expected, Some actual when not (String.equal expected actual) ->
              [ "official-irsource-map-insert-value-type-mismatch" ]
          | _ -> [])
        @ map_insert_type_width_blocker ~field:"key" key_type
        @ map_insert_type_width_blocker ~field:"value" value_type)

let emit_map_insert_field_outputs ctx instruction ~map_name ~wire_id ~typ
    ~field ~operation ~source_operation ~semantics ~widths ~indices =
  if List.length widths <> List.length indices then
    add_ir_source_blocker ctx
      ("official-irsource-map-insert-" ^ field ^ "-width-mismatch")
  else
    List.combine indices widths
    |> List.iteri (fun field_index (var, width) ->
           emit_output ~source_instruction:instruction
             ~output_kind:("map-ledger-write-" ^ field)
             ~output_wire_id:wire_id ?output_type:typ
             ~mapping_fields:
               [
                 ("mapOutputField", `String field);
                 ("mapOutputFieldIndex", `Int field_index);
                 ("mapOutputFieldByteWidth", `Int width);
                 ("mapName", `String map_name);
                 ("mapWriteInstructionId", `String instruction.instruction_id);
                 ("mapWriteOperation", `String operation);
                 ("mapWriteSourceOperation", `String source_operation);
                 ("mapWriteSemantics", `String semantics);
                 ("mapOutputSemanticsStatus", `String map_insert_promoted_status);
                 ( "mapStructuredOutputPolicy",
                   `String map_insert_structured_output_policy );
               ]
             ctx var)

let lower_map_insert_instruction ctx circuit instruction =
  match instruction.encoder_payload with
  | None ->
      add_ir_source_blocker ctx "official-irsource-map-insert-payload-missing"
  | Some payload -> (
      let shape_blockers =
        map_insert_supported_shape_blockers circuit instruction payload
      in
      if shape_blockers <> [] then
        List.iter (add_ir_source_blocker ctx) shape_blockers
      else
        match
          ( json_string_value "mapName" payload,
            json_string_value "keyExpressionInputWireId" payload,
            json_string_value "valueExpressionInputWireId" payload,
            json_string_value "mapWriteOperation" payload,
            json_string_value "mapWriteSourceOperation" payload,
            json_string_value "mapWriteSemantics" payload )
        with
        | ( Some map_name,
            Some key_wire_id,
            Some value_wire_id,
            Some operation,
            Some source_operation,
            Some semantics ) -> (
            let key_type, value_type =
              map_insert_declared_types circuit instruction payload ~map_name
                ~key_wire_id ~value_wire_id
            in
            match
              ( map_insert_type_widths ~field:"key" key_type,
                map_insert_type_widths ~field:"value" value_type,
                wire_widths ctx circuit key_wire_id,
                wire_widths ctx circuit value_wire_id,
                wire_memory ctx key_wire_id,
                wire_memory ctx value_wire_id )
            with
            | Error reason, _, _, _, _, _
            | _, Error reason, _, _, _, _
            | _, _, Error reason, _, _, _
            | _, _, _, Error reason, _, _ ->
                add_ir_source_blocker_or_defer ctx reason
            | _, _, _, _, Error reason, _
            | _, _, _, _, _, Error reason ->
                add_ir_source_blocker_or_defer ctx reason
            | ( Ok key_widths,
                Ok value_widths,
                Ok key_memory_widths,
                Ok value_memory_widths,
                Ok key_indices,
                Ok value_indices ) ->
                if key_widths <> key_memory_widths then
                  add_ir_source_blocker ctx
                    "official-irsource-map-insert-key-width-mismatch";
                if value_widths <> value_memory_widths then
                  add_ir_source_blocker ctx
                    "official-irsource-map-insert-value-width-mismatch";
                (* Lane M2b/E3: under transcript binding the insert's
                   key/value ride the transcript push ops as public
                   inputs and the state write-back through the ins/ins
                   pair (C1 insert capture) — the circuit has NO
                   structured proof outputs. The legacy adapter-grouped
                   output story stays for non-transcript circuits. *)
                if not ctx.transcript_binding_model then (
                  if key_widths = key_memory_widths then
                    emit_map_insert_field_outputs ctx instruction ~map_name
                      ~wire_id:key_wire_id ~typ:key_type ~field:"key"
                      ~operation ~source_operation ~semantics ~widths:key_widths
                      ~indices:key_indices;
                  if value_widths = value_memory_widths then
                    emit_map_insert_field_outputs ctx instruction ~map_name
                      ~wire_id:value_wire_id ~typ:value_type ~field:"value"
                      ~operation ~source_operation ~semantics
                      ~widths:value_widths ~indices:value_indices))
        | _ ->
            add_ir_source_blocker ctx
              "official-irsource-map-insert-payload-incomplete")

let literal_value payload = assoc "literalValue" payload

let decimal_literal_value = parse_uint_literal_digits

let bool_literal_value = function
  | Some (`Bool value) -> Ok value
  | Some (`String "true") -> Ok true
  | Some (`String "false") -> Ok false
  | Some _ -> Error "official-irsource-boolean-literal-json-unsupported"
  | None -> Error "official-irsource-literal-value-missing"

let string_literal_value = function
  | Some (`String value) -> Ok value
  | Some _ -> Error "official-irsource-bytes-literal-json-unsupported"
  | None -> Error "official-irsource-literal-value-missing"

let emit_literal_bytes ctx circuit instruction output_wire_id widths bytes
    binding_kind =
  match split_bytes_by_widths widths bytes with
  | Error reason -> add_ir_source_blocker ctx reason
  | Ok chunks ->
      let indices =
        List.map
          (fun chunk ->
            emit_load_imm ~source_instruction:instruction ctx
              (hex_of_bytes chunk))
          chunks
      in
      set_wire_memory ctx ~binding_kind circuit output_wire_id widths indices

let lower_literal_instruction ctx circuit instruction =
  match instruction.encoder_payload with
  | None -> add_ir_source_blocker ctx "official-irsource-literal-payload-missing"
  | Some payload -> (
      match json_string_value "outputExpressionWireId" payload with
      | None -> add_ir_source_blocker ctx "official-irsource-literal-output-missing"
      | Some output_wire_id -> (
          let expression_type =
            payload_type_or_wire_type payload "expressionType" circuit
              output_wire_id
          in
          let literal_wire_widths =
            match (instruction.opcode, bytes_width_of_type_allow_empty expression_type) with
            | (Expr_bytes_literal | Expr_pad_bytes_literal), Some 0 -> Ok []
            | _, _ when expression_type = Some "Field"
                     && field_typed_wire circuit output_wire_id
                     && not (raw_data_wire_id circuit output_wire_id) ->
                Ok native_field_identity_byte_widths
            | _ -> wire_widths ctx circuit output_wire_id
          in
          match literal_wire_widths with
          | Error reason -> add_ir_source_blocker_or_defer ctx reason
          | Ok widths -> (
              match instruction.opcode with
              | Expr_boolean_literal -> (
                  match (bool_literal_value (literal_value payload), expression_type) with
                  | Ok value, Some "Boolean" ->
                      if widths <> [ 1 ] then
                        add_ir_source_blocker ctx
                          "official-irsource-boolean-literal-width-unsupported"
                      else
                        let bytes =
                          String.make 1 (Char.chr (if value then 1 else 0))
                        in
                        emit_literal_bytes ctx circuit instruction output_wire_id
                          widths bytes "boolean-literal-output"
                  | Error reason, _ -> add_ir_source_blocker ctx reason
                  | _, Some _ ->
                      add_ir_source_blocker ctx
                        "official-irsource-boolean-literal-type-unsupported"
                  | _, None ->
                      add_ir_source_blocker ctx
                        "official-irsource-literal-type-missing")
              | Expr_uint_literal -> (
                  match expression_type with
                  | Some "Field" -> (
                      if widths <> native_field_identity_byte_widths then
                        add_ir_source_blocker ctx
                          "official-irsource-field-literal-width-mismatch"
                      else
                        match
                          match parse_field_literal (literal_value payload) with
                          | Error reason -> Error reason
                          | Ok digits ->
                              field_decimal_to_fixed_width_bytes
                                ~context:"literal" digits
                        with
                        | Error reason -> add_ir_source_blocker ctx reason
                        | Ok bytes ->
                            emit_literal_bytes ctx circuit instruction
                              output_wire_id widths bytes
                              "field-literal-output")
                  | Some typ -> (
                      match decimal_literal_value (literal_value payload) with
                      | Error reason -> add_ir_source_blocker ctx reason
                      | Ok digits -> (
                      match uint_bits_of_type (Some typ) with
                      | None ->
                          add_ir_source_blocker ctx
                            "official-irsource-uint-literal-type-unsupported"
                      | Some bits -> (
                          let width = bits / 8 in
                          if widths <> [ width ] then
                            add_ir_source_blocker ctx
                              "official-irsource-literal-type-width-mismatch"
                          else
                            match decimal_to_fixed_width_bytes ~width digits with
                            | Error reason -> add_ir_source_blocker ctx reason
                            | Ok bytes ->
                                emit_literal_bytes ctx circuit instruction
                                  output_wire_id widths bytes
                                  "uint-literal-output";
                                set_wire_uint_exact ctx output_wire_id
                                  (Z.of_string digits))))
                  | None ->
                      add_ir_source_blocker ctx
                        "official-irsource-literal-type-missing")
              | Expr_bytes_literal -> (
                  match (string_literal_value (literal_value payload), expression_type) with
                  | Ok bytes, Some typ -> (
                      match bytes_width_of_type_allow_empty (Some typ) with
                      | None ->
                          add_ir_source_blocker ctx
                            "official-irsource-bytes-literal-type-unsupported"
                      | Some expected_width ->
                          if String.length bytes <> expected_width then
                            add_ir_source_blocker ctx
                              "official-irsource-bytes-literal-width-mismatch"
                          else
                            emit_literal_bytes ctx circuit instruction
                              output_wire_id widths bytes
                              "bytes-literal-output")
                  | Error reason, _ -> add_ir_source_blocker ctx reason
                  | _, None ->
                      add_ir_source_blocker ctx
                        "official-irsource-literal-type-missing")
              | Expr_pad_bytes_literal -> (
                  match
                    ( string_literal_value (literal_value payload),
                      expression_type,
                      json_int_value "literalWidth" payload )
                  with
                  | Ok bytes, Some typ, Some literal_width -> (
                      match bytes_width_of_type_allow_empty (Some typ) with
                      | None ->
                          add_ir_source_blocker ctx
                            "official-irsource-pad-bytes-literal-type-unsupported"
                      | Some expected_width ->
                          if literal_width <> expected_width then
                            add_ir_source_blocker ctx
                              "official-irsource-pad-bytes-literal-width-mismatch"
                          else if String.length bytes > expected_width then
                            add_ir_source_blocker ctx
                              "official-irsource-pad-bytes-literal-overwide"
                          else
                            let padded =
                              bytes
                              ^ String.make
                                  (expected_width - String.length bytes)
                                  (Char.chr 0)
                            in
                            emit_literal_bytes ctx circuit instruction
                              output_wire_id widths padded
                              "pad-bytes-literal-output")
                  | Ok _, Some _, None ->
                      add_ir_source_blocker ctx
                        "official-irsource-pad-bytes-literal-width-missing"
                  | Error reason, _, _ -> add_ir_source_blocker ctx reason
                  | _, None, _ ->
                      add_ir_source_blocker ctx
                        "official-irsource-literal-type-missing")
              | _ ->
                  add_ir_source_blocker ctx
                    "official-irsource-literal-opcode-unexpected")))

let lower_unary_op_instruction ctx circuit instruction =
  match instruction.encoder_payload with
  | Some payload -> (
      match
        ( json_string_value "operatorKind" payload,
          json_string_value "operator" payload,
          json_string_value "operandInputWireId" payload,
          json_string_value "outputExpressionWireId" payload )
      with
      | _, _, _, None ->
          add_ir_source_blocker ctx "official-irsource-unary-op-output-missing"
      | _, _, None, _ ->
          add_ir_source_blocker ctx "official-irsource-unary-op-input-missing"
      | operator_kind, operator, Some operand_wire_id, Some output_wire_id -> (
          let op =
            match operator_kind with
            | Some value -> value
            | None -> Option.value operator ~default:""
          in
          match op with
          | "not" | "!" -> (
              let operand_type =
                payload_type_or_wire_type payload "operandType" circuit
                  operand_wire_id
              in
              let result_type =
                payload_type_or_wire_type payload "expressionType" circuit
                  output_wire_id
              in
              match (operand_type, result_type) with
              | Some "Boolean", Some "Boolean" -> (
                  match
                    ( scalar_wire_memory ctx operand_wire_id,
                      wire_widths ctx circuit output_wire_id )
                  with
                  | Error reason, _ | _, Error reason ->
                      add_ir_source_blocker_or_defer ctx reason
                  | Ok operand_index, Ok output_widths ->
                      if output_widths <> [ 1 ] then
                        add_ir_source_blocker ctx
                          "official-irsource-unary-op-output-width-unsupported"
                      else
                        let output_index =
                          emit_not ~source_instruction:instruction ctx
                            ~a:operand_index
                        in
                        set_wire_memory ctx
                          ~binding_kind:"unary-op-output" circuit
                          output_wire_id output_widths [ output_index ])
              | Some _, Some "Boolean" ->
                  add_ir_source_blocker ctx
                    "official-irsource-unary-op-operand-type-unsupported"
              | Some "Boolean", Some _ ->
                  add_ir_source_blocker ctx
                    "official-irsource-unary-op-result-type-unsupported"
              | Some _, Some _ ->
                  add_ir_source_blocker ctx
                    "official-irsource-unary-op-operand-type-unsupported"
              | None, _ ->
                  add_ir_source_blocker ctx
                    "official-irsource-unary-op-operand-type-missing"
              | _, None ->
                  add_ir_source_blocker ctx
                    "official-irsource-unary-op-result-type-missing")
          | unsupported ->
              add_ir_source_blocker ctx
                ("official-irsource-unary-op-unsupported:" ^ unsupported)))
  | None -> add_ir_source_blocker ctx "official-irsource-unary-op-payload-missing"

let lower_assign_instruction ctx circuit instruction =
  match instruction.encoder_payload with
  | Some payload -> (
      match
        ( json_string_value "sourceExpressionInputWireId" payload,
          json_string_value "targetValueOutputWireId" payload )
      with
      | Some source_wire_id, Some output_wire_id -> (
          let source_typ = wire_type circuit source_wire_id in
          let target_typ = wire_type circuit output_wire_id in
          (match (source_typ, target_typ) with
          | Some source_typ, Some target_typ
            when not (String.equal source_typ target_typ) ->
              if
                raw_data_wire_id circuit source_wire_id
                || raw_data_wire_id circuit output_wire_id
                || wire_depends_on_raw_data_wire circuit [] source_wire_id
                || wire_depends_on_raw_data_wire circuit [] output_wire_id
              then add_ir_source_blocker ctx data_boundary_semantics_blocker
              else
                add_ir_source_blocker ctx
                  "official-irsource-assign-type-mismatch"
          | _ -> ());
          match
            ( wire_memory ctx source_wire_id,
              wire_widths ctx circuit source_wire_id )
          with
          | Ok source_indices, Ok widths ->
              let output_indices =
                List.map
                  (fun source_index ->
                    emit_copy ~source_instruction:instruction ctx source_index)
                  source_indices
              in
              set_wire_memory ctx ~binding_kind:"assignment-output" circuit
                output_wire_id widths output_indices;
              (* Lane S: record each write's value vars for the epilogue
                 declares; the legacy ledger-write output ops are dropped
                 under transcript binding (the output leg carries the
                 return value only — ledger echoes would break the
                 communications commitment). *)
              if ctx.transcript_binding_model then
                Hashtbl.replace ctx.write_value_indices
                  instruction.instruction_id output_indices;
              if
                (not ctx.transcript_binding_model)
                && List.mem output_wire_id circuit.ledger_write_wire_ids
              then (
                match wire_by_id_tables (dependency_tables circuit) output_wire_id with
                | None ->
                    add_ir_source_blocker ctx "official-irsource-wire-unresolved"
                | Some output_wire ->
                    List.iter
                      (emit_output_for_wire ~source_instruction:instruction
                         ~output_kind:"ledger-write" ctx output_wire)
                      output_indices)
          | Error reason, _ | _, Error reason ->
              add_ir_source_blocker_or_defer ctx reason)
      | _ -> add_ir_source_blocker ctx "official-irsource-assign-payload-missing")
  | None -> add_ir_source_blocker ctx "official-irsource-assign-payload-missing"

let lower_return_instruction ctx circuit instruction =
  match instruction.encoder_payload with
  | Some payload -> (
      match json_string_value "returnExpressionInputWireId" payload with
      | None -> add_ir_source_blocker ctx "official-irsource-return-payload-missing"
      | Some source_wire_id -> (
          let source_typ = wire_type circuit source_wire_id in
          let return_typ = json_string_value "returnType" payload in
          (match (source_typ, return_typ) with
          | Some source_typ, Some return_typ
            when not (String.equal source_typ return_typ) ->
              if
                raw_data_wire_id circuit source_wire_id
                || wire_depends_on_raw_data_wire circuit [] source_wire_id
              then add_ir_source_blocker ctx data_boundary_semantics_blocker
              else
                add_ir_source_blocker ctx
                  "official-irsource-return-type-mismatch"
          | _ -> ());
          match wire_memory ctx source_wire_id with
          | Error reason ->
              (match vector_public_input_return_blocker circuit source_wire_id with
              | Some reason -> add_ir_source_blocker ctx reason
              | None -> add_ir_source_blocker_or_defer ctx reason)
          | Ok source_indices -> (
              match wire_by_id_tables (dependency_tables circuit) source_wire_id with
              | None ->
                  List.iter
                    (fun source_index ->
                      emit_output ~source_instruction:instruction
                        ~output_kind:"return-value" ctx source_index)
                    source_indices
              | Some source_wire ->
                  List.iter
                    (emit_output_for_wire ~source_instruction:instruction
                       ~output_kind:"return-value" ctx source_wire)
                    source_indices)))
  | None -> add_ir_source_blocker ctx "official-irsource-return-payload-missing"

type branch_assignment_arm = {
  branch_assignment_source_wire_id : string;
  branch_assignment_output_wire_id : string;
  branch_assignment_disclosure : bool;
}

let branch_assignment_arm = function
  | { opcode = Wire_assign; encoder_payload = Some payload; _ } -> (
      match
        ( json_string_value "sourceExpressionInputWireId" payload,
          json_string_value "targetValueOutputWireId" payload )
      with
      | Some source_wire_id, Some output_wire_id ->
          Some
            {
              branch_assignment_source_wire_id = source_wire_id;
              branch_assignment_output_wire_id = output_wire_id;
              branch_assignment_disclosure =
                Option.value (json_bool_value "disclosure" payload)
                  ~default:false;
            }
      | _ -> None)
  | _ -> None

type branch_assignment_pair = {
  branch_assignment_then_operation_id : string;
  branch_assignment_else_operation_id : string;
  branch_assignment_then_arm : branch_assignment_arm;
  branch_assignment_else_arm : branch_assignment_arm;
}

type branch_ledger_write_selection = {
  branch_selection_pair : branch_assignment_pair;
  branch_selection_output_wire : wire;
  branch_selection_output_widths : int list;
  branch_selection_then_indices : int list;
  branch_selection_else_indices : int list;
}

type branch_assignment_merge_selection = {
  branch_assignment_merge_pair : branch_assignment_pair;
  branch_assignment_merge_output_widths : int list;
  branch_assignment_merge_then_indices : int list;
  branch_assignment_merge_else_indices : int list;
}

type branch_working_binding = {
  branch_working_indices : int list;
  branch_working_widths : int list;
}

type branch_working_tree_result = {
  branch_working_env : (string * branch_working_binding) list;
  branch_working_selected_targets : string list;
  branch_working_skipped_operation_ids : string list;
  branch_working_search_index_assigned : bool;
}

let branch_assignment_output_wire_id (_operation_id, arm) =
  arm.branch_assignment_output_wire_id

let string_list_has_duplicates values =
  let sorted = List.sort String.compare values in
  let rec loop = function
    | first :: second :: _ when String.equal first second -> true
    | _ :: rest -> loop rest
    | [] -> false
  in
  loop sorted

let branch_assignment_arms_for_operation_ids circuit operation_ids =
  let rec loop acc = function
    | [] -> Some (List.rev acc)
    | operation_id :: rest -> (
        match instruction_by_id circuit.instructions operation_id with
        | Some instruction -> (
            match branch_assignment_arm instruction with
            | Some arm -> loop ((operation_id, arm) :: acc) rest
            | None -> None)
        | None -> None)
  in
  loop [] operation_ids

let branch_assignment_arms_and_display_noops_for_operation_ids circuit
    operation_ids =
  let rec loop arms display_noops = function
    | [] -> Some (List.rev arms, List.rev display_noops)
    | operation_id :: rest -> (
        match instruction_by_id circuit.instructions operation_id with
        | Some instruction -> (
            match branch_assignment_arm instruction with
            | Some arm -> loop ((operation_id, arm) :: arms) display_noops rest
            | None when instruction.opcode = Wire_display ->
                loop arms (operation_id :: display_noops) rest
            | None -> None)
        | None -> None)
  in
  loop [] [] operation_ids

let branch_assignment_pairs then_arms else_arms =
  let then_outputs = List.map branch_assignment_output_wire_id then_arms in
  let else_outputs = List.map branch_assignment_output_wire_id else_arms in
  if
    then_arms = []
    || List.length then_arms <> List.length else_arms
    || string_list_has_duplicates then_outputs
    || string_list_has_duplicates else_outputs
    || List.sort String.compare then_outputs
       <> List.sort String.compare else_outputs
  then None
  else
    let rec loop acc = function
      | [] -> Some (List.rev acc)
      | (then_operation_id, then_arm) :: rest -> (
          let output_wire_id = then_arm.branch_assignment_output_wire_id in
          match
            List.find_opt
              (fun (_, else_arm) ->
                String.equal else_arm.branch_assignment_output_wire_id
                  output_wire_id)
              else_arms
          with
          | Some (else_operation_id, else_arm) ->
              loop
                ({
                   branch_assignment_then_operation_id = then_operation_id;
                   branch_assignment_else_operation_id = else_operation_id;
                   branch_assignment_then_arm = then_arm;
                   branch_assignment_else_arm = else_arm;
                 }
                :: acc)
                rest
          | None -> None)
    in
    loop [] then_arms

let operation_id_is_reject circuit operation_id =
  match instruction_by_id circuit.instructions operation_id with
  | Some { opcode = Wire_reject; _ } -> true
  | _ -> false

let operation_id_is_branch_arm circuit operation_id =
  circuit.instructions
  |> List.exists (fun (instruction : instruction) ->
         match (instruction.opcode, instruction.encoder_payload) with
         | Wire_branch, Some payload ->
             List.mem operation_id
               (assoc_string_list "thenOperationIds" payload
              @ assoc_string_list "elseOperationIds" payload)
         | _ -> false)

let branch_reject_guard_condition_wire_ids circuit =
  circuit.instructions
  |> List.filter_map (fun (instruction : instruction) ->
         match (instruction.opcode, instruction.encoder_payload) with
         | Wire_branch, Some payload -> (
             match json_string_value "conditionExpressionInputWireId" payload with
             | None -> None
             | Some condition_wire_id ->
                 let then_ids = assoc_string_list "thenOperationIds" payload in
                 let else_ids = assoc_string_list "elseOperationIds" payload in
                 let guard_reject =
                   match (then_ids, else_ids) with
                   | [ reject_id ], [] when operation_id_is_reject circuit reject_id ->
                       true
                   | [], [ reject_id ] when operation_id_is_reject circuit reject_id ->
                       true
                   | _ -> false
                 in
                 if guard_reject then Some condition_wire_id else None)
         | _ -> None)
  |> unique_strings

let uint_range_refinement_operator = function
  | "less-than" | "<" -> Some `Less_than
  | "less-or-equal" | "<=" -> Some `Less_or_equal
  | "greater-than" | ">" -> Some `Greater_than
  | "greater-or-equal" | ">=" -> Some `Greater_or_equal
  | "equal" | "==" -> Some `Equal
  | "not-equal" | "!=" -> Some `Not_equal
  | _ -> None

type uint_range_constraint = {
  uint_lower_bound : Z.t option;
  uint_upper_bound : Z.t option;
}

let uint_constraint_lower value =
  { uint_lower_bound = Some value; uint_upper_bound = None }

let uint_constraint_upper value =
  { uint_lower_bound = None; uint_upper_bound = Some value }

let uint_constraint_exact value =
  { uint_lower_bound = Some value; uint_upper_bound = Some value }

let uint_constraint_intersect left right =
  let lower =
    match (left.uint_lower_bound, right.uint_lower_bound) with
    | None, bound | bound, None -> bound
    | Some left_bound, Some right_bound ->
        Some (Z.max left_bound right_bound)
  in
  let upper =
    match (left.uint_upper_bound, right.uint_upper_bound) with
    | None, bound | bound, None -> bound
    | Some left_bound, Some right_bound ->
        Some (Z.min left_bound right_bound)
  in
  { uint_lower_bound = lower; uint_upper_bound = upper }

let uint_range_of_constraint constraint_ =
  match constraint_.uint_upper_bound with
  | None -> None
  | Some upper ->
      let lower =
        Option.value constraint_.uint_lower_bound ~default:Z.zero
      in
      if Z.lt lower Z.zero || Z.gt lower upper
         || not (Z.lt upper uint64_upper_bound)
      then None
      else Some { uint_min = lower; uint_max = upper }

let uint_guard_constraint_for_var_left ~assertion_value op literal =
  match (assertion_value, op) with
  | true, `Less_than -> Some (uint_constraint_upper (Z.pred literal))
  | false, `Less_than -> Some (uint_constraint_lower literal)
  | true, `Less_or_equal -> Some (uint_constraint_upper literal)
  | false, `Less_or_equal -> Some (uint_constraint_lower (Z.succ literal))
  | true, `Greater_than -> Some (uint_constraint_lower (Z.succ literal))
  | false, `Greater_than -> Some (uint_constraint_upper literal)
  | true, `Greater_or_equal -> Some (uint_constraint_lower literal)
  | false, `Greater_or_equal -> Some (uint_constraint_upper (Z.pred literal))
  | true, `Equal | false, `Not_equal -> Some (uint_constraint_exact literal)
  | _ -> None

let uint_guard_constraint_for_var_right ~assertion_value op literal =
  match (assertion_value, op) with
  | true, `Less_than -> Some (uint_constraint_lower (Z.succ literal))
  | false, `Less_than -> Some (uint_constraint_upper literal)
  | true, `Less_or_equal -> Some (uint_constraint_lower literal)
  | false, `Less_or_equal -> Some (uint_constraint_upper (Z.pred literal))
  | true, `Greater_than -> Some (uint_constraint_upper (Z.pred literal))
  | false, `Greater_than -> Some (uint_constraint_lower literal)
  | true, `Greater_or_equal -> Some (uint_constraint_upper literal)
  | false, `Greater_or_equal -> Some (uint_constraint_lower (Z.succ literal))
  | true, `Equal | false, `Not_equal -> Some (uint_constraint_exact literal)
  | _ -> None

let uint_guard_boolean_operator = function
  | "and" | "&&" -> Some `And
  | "or" | "||" -> Some `Or
  | _ -> None

let uint_literal_wire_z circuit wire_id =
  match uint_literal_wire_digits circuit wire_id with
  | Some (Ok digits) -> z_of_uint_digits digits
  | Some (Error reason) -> Error reason
  | None -> Error "not-literal"

let uint64_wire_id circuit wire_id =
  wire_type circuit wire_id = Some uint64_type

let same_uint_wire_family circuit left_wire_id right_wire_id =
  String.equal left_wire_id right_wire_id
  || List.mem right_wire_id (equivalent_reference_wire_ids circuit left_wire_id)

let combine_uint_guard_refinements circuit
    (left_wire_id, left_constraint)
    (right_wire_id, right_constraint) =
  if same_uint_wire_family circuit left_wire_id right_wire_id then
    Some
      ( left_wire_id,
        uint_constraint_intersect left_constraint right_constraint )
  else None

let refine_uint_wire_range ctx circuit wire_id range =
  equivalent_reference_wire_ids circuit wire_id
  |> List.iter (fun candidate_wire_id ->
         if uint64_wire_id circuit candidate_wire_id then
           let narrowed =
             match wire_uint_range ctx candidate_wire_id with
             | None -> Some range
             | Some existing -> uint_range_intersect existing range
           in
           match narrowed with
           | None -> ()
           | Some narrowed -> set_wire_uint_range ctx candidate_wire_id narrowed)

let uint_guard_comparison_refinement circuit ~assertion_value op left_wire_id
    right_wire_id =
  let from_left =
    match uint_literal_wire_z circuit right_wire_id with
    | Ok literal ->
        uint_guard_constraint_for_var_left ~assertion_value op literal
        |> Option.map (fun constraint_ -> (left_wire_id, constraint_))
    | Error _ -> None
  in
  let from_right =
    match uint_literal_wire_z circuit left_wire_id with
    | Ok literal ->
        uint_guard_constraint_for_var_right ~assertion_value op literal
        |> Option.map (fun constraint_ -> (right_wire_id, constraint_))
    | Error _ -> None
  in
  match (from_left, from_right) with
  | Some refinement, _ when uint64_wire_id circuit (fst refinement) ->
      Some refinement
  | _, Some refinement when uint64_wire_id circuit (fst refinement) ->
      Some refinement
  | _ -> None

let rec uint_guard_refinement_from_condition circuit condition_wire_id
    ~assertion_value =
  match instruction_outputs_wire circuit.instructions condition_wire_id with
  | [
   {
     opcode = Expr_binary_op;
     encoder_payload = Some payload;
     _;
   };
  ] -> (
      match
        ( json_string_value "operatorKind" payload,
          json_string_value "operator" payload,
          json_string_value "leftInputWireId" payload,
          json_string_value "rightInputWireId" payload )
      with
      | operator_kind, operator, Some left_wire_id, Some right_wire_id -> (
          let op_text =
            match operator_kind with
            | Some value -> value
            | None -> Option.value operator ~default:""
          in
          match uint_guard_boolean_operator op_text with
          | Some `And when assertion_value -> (
              match
                ( uint_guard_refinement_from_condition circuit left_wire_id
                    ~assertion_value:true,
                  uint_guard_refinement_from_condition circuit right_wire_id
                    ~assertion_value:true )
              with
              | Some left, Some right ->
                  combine_uint_guard_refinements circuit left right
              | _ -> None)
          | Some `Or when not assertion_value -> (
              match
                ( uint_guard_refinement_from_condition circuit left_wire_id
                    ~assertion_value:false,
                  uint_guard_refinement_from_condition circuit right_wire_id
                    ~assertion_value:false )
              with
              | Some left, Some right ->
                  combine_uint_guard_refinements circuit left right
              | _ -> None)
          | Some _ -> None
          | None -> (
              match uint_range_refinement_operator op_text with
              | None -> None
              | Some op ->
                  uint_guard_comparison_refinement circuit ~assertion_value op
                    left_wire_id right_wire_id))
      | _ -> None)
  | _ -> None

let refine_uint_range_from_branch_reject_guard ctx circuit condition_wire_id
    ~assertion_matches_condition =
  match
    uint_guard_refinement_from_condition circuit condition_wire_id
      ~assertion_value:assertion_matches_condition
  with
  | None -> ()
  | Some (wire_id, constraint_) -> (
      match uint_range_of_constraint constraint_ with
      | None -> ()
      | Some range -> refine_uint_wire_range ctx circuit wire_id range)

let lower_branch_reject_guard_instruction ctx circuit instruction =
  match instruction.encoder_payload with
  | None -> false
  | Some payload -> (
      match json_string_value "conditionExpressionInputWireId" payload with
      | None -> false
      | Some condition_wire_id -> (
          let then_ids = assoc_string_list "thenOperationIds" payload in
          let else_ids = assoc_string_list "elseOperationIds" payload in
          let reject_id, assertion_matches_condition =
            match (then_ids, else_ids) with
            | [ reject_id ], [] when operation_id_is_reject circuit reject_id ->
                (Some reject_id, false)
            | [], [ reject_id ] when operation_id_is_reject circuit reject_id ->
                (Some reject_id, true)
            | _ -> (None, false)
          in
          match reject_id with
          | None -> false
          | Some reject_id -> (
              mark_operation_skipped ctx reject_id;
              match scalar_wire_memory ctx condition_wire_id with
              | Error reason ->
                  add_ir_source_blocker_or_defer ctx reason;
                  true
              | Ok condition_index ->
                  let assertion_index =
                    if assertion_matches_condition then condition_index
                    else
                      emit_not ~source_instruction:instruction ctx
                        ~a:condition_index
                  in
                  emit_assert ~source_instruction:instruction ctx assertion_index;
                  ctx.reject_guard_assert_lowered <- true;
                  refine_uint_range_from_branch_reject_guard ctx circuit
                    condition_wire_id ~assertion_matches_condition;
                  true)))

let branch_assignment_pair_is_disclosed_ledger_write circuit pair =
  pair.branch_assignment_then_arm.branch_assignment_disclosure
  && pair.branch_assignment_else_arm.branch_assignment_disclosure
  && List.mem
       pair.branch_assignment_then_arm.branch_assignment_output_wire_id
       circuit.ledger_write_wire_ids

let branch_assignment_pair_is_working_merge circuit pair =
  (not pair.branch_assignment_then_arm.branch_assignment_disclosure)
  && (not pair.branch_assignment_else_arm.branch_assignment_disclosure)
  && not
       (List.mem
          pair.branch_assignment_then_arm.branch_assignment_output_wire_id
          circuit.ledger_write_wire_ids)
  &&
  match
    wire_role circuit
      pair.branch_assignment_then_arm.branch_assignment_output_wire_id
  with
  | Some (Working | Constant) -> true
  | Some (Public_input | Public_argument | Ledger | Ledger_read | Ledger_write
         | Linkage | Witness | Unknown_role _)
  | None ->
      false

let validate_branch_ledger_write_selection ctx circuit pair =
  let output_wire_id =
    pair.branch_assignment_then_arm.branch_assignment_output_wire_id
  in
  let selected_output_widths =
    match wire_widths ctx circuit output_wire_id with
    | Error "official-irsource-type-unsupported"
      when native_scalar_field_wire_id circuit output_wire_id ->
        Ok native_field_identity_byte_widths
    | result -> result
  in
  match wire_by_id_tables (dependency_tables circuit) output_wire_id with
  | None -> Error "official-irsource-wire-unresolved"
  | Some output_wire -> (
      match
        ( wire_memory ctx
            pair.branch_assignment_then_arm.branch_assignment_source_wire_id,
          wire_memory ctx
            pair.branch_assignment_else_arm.branch_assignment_source_wire_id,
          wire_widths ctx circuit
            pair.branch_assignment_then_arm.branch_assignment_source_wire_id,
          wire_widths ctx circuit
            pair.branch_assignment_else_arm.branch_assignment_source_wire_id,
          selected_output_widths )
      with
      | Error reason, _, _, _, _
      | _, Error reason, _, _, _
      | _, _, Error reason, _, _
      | _, _, _, Error reason, _
      | _, _, _, _, Error reason ->
          Error reason
      | Ok then_indices, Ok else_indices, Ok then_widths, Ok else_widths,
        Ok output_widths ->
          if
            List.length then_indices <> List.length else_indices
            || then_widths <> else_widths
            || then_widths <> output_widths
          then Error "official-irsource-branch-ledger-write-width-mismatch"
          else
            Ok
              {
                branch_selection_pair = pair;
                branch_selection_output_wire = output_wire;
                branch_selection_output_widths = output_widths;
                branch_selection_then_indices = then_indices;
                branch_selection_else_indices = else_indices;
              })

let validate_branch_ledger_write_selections ctx circuit pairs =
  let rec loop acc = function
    | [] -> Ok (List.rev acc)
    | pair :: rest -> (
        match validate_branch_ledger_write_selection ctx circuit pair with
        | Ok selection -> loop (selection :: acc) rest
        | Error reason -> Error reason)
  in
  loop [] pairs

let validate_branch_assignment_merge_selection ctx circuit pair =
  let output_wire_id =
    pair.branch_assignment_then_arm.branch_assignment_output_wire_id
  in
  match
    ( wire_memory ctx
        pair.branch_assignment_then_arm.branch_assignment_source_wire_id,
      wire_memory ctx
        pair.branch_assignment_else_arm.branch_assignment_source_wire_id,
      wire_widths ctx circuit
        pair.branch_assignment_then_arm.branch_assignment_source_wire_id,
      wire_widths ctx circuit
        pair.branch_assignment_else_arm.branch_assignment_source_wire_id,
      wire_widths ctx circuit output_wire_id )
  with
  | Error reason, _, _, _, _
  | _, Error reason, _, _, _
  | _, _, Error reason, _, _
  | _, _, _, Error reason, _
  | _, _, _, _, Error reason ->
      Error reason
  | Ok then_indices, Ok else_indices, Ok then_widths, Ok else_widths,
    Ok output_widths ->
      if
        List.length then_indices <> List.length else_indices
        || then_widths <> else_widths
        || then_widths <> output_widths
      then Error "official-irsource-branch-assignment-merge-width-mismatch"
      else
        Ok
          {
            branch_assignment_merge_pair = pair;
            branch_assignment_merge_output_widths = output_widths;
            branch_assignment_merge_then_indices = then_indices;
            branch_assignment_merge_else_indices = else_indices;
          }

let validate_branch_assignment_merge_selections ctx circuit pairs =
  let rec loop acc = function
    | [] -> Ok (List.rev acc)
    | pair :: rest -> (
        match validate_branch_assignment_merge_selection ctx circuit pair with
        | Ok selection -> loop (selection :: acc) rest
        | Error reason -> Error reason)
  in
  loop [] pairs

let branch_working_env_find env wire_id = List.assoc_opt wire_id env

let branch_working_env_set env wire_id binding =
  (wire_id, binding)
  :: List.filter (fun (existing, _) -> not (String.equal existing wire_id)) env

let branch_working_target_supported circuit wire_id =
  (not (boundary_wire_id circuit wire_id))
  &&
  match wire_role circuit wire_id with
  | Some (Working | Constant) -> true
  | Some (Public_input | Public_argument | Ledger | Ledger_read | Ledger_write
         | Linkage | Witness | Unknown_role _)
  | None ->
      false

let branch_working_target_is_search_index ctx circuit wire_id =
  match wire_by_id_tables (dependency_tables circuit) wire_id with
  | Some { value_name = Some value_name; _ } ->
      string_list_contains value_name ctx.search_index_compacts
  | Some _ | None -> false

let branch_working_expression_dependency_wire_ids circuit seed_wire_id =
  let rec loop seen frontier =
    match frontier with
    | [] -> unique_strings seen
    | wire_id :: rest ->
        if List.mem wire_id seen then loop seen rest
        else
          let producer_inputs =
            first_producer_for_wire circuit wire_id
            |> Option.map (fun instruction -> instruction.input_wire_ids)
            |> Option.value ~default:[]
          in
          let reference_inputs = equivalent_reference_wire_ids circuit wire_id in
          loop (wire_id :: seen) (rest @ producer_inputs @ reference_inputs)
  in
  loop [] [ seed_wire_id ]

let branch_working_source_references_target circuit source_wire_id target_id =
  branch_working_expression_dependency_wire_ids circuit source_wire_id
  |> string_list_contains target_id

let branch_working_assignment_cross_references_targets circuit target_ids arm =
  target_ids
  |> List.exists (fun target_id ->
         (not (String.equal target_id arm.branch_assignment_output_wire_id))
         && branch_working_source_references_target circuit
              arm.branch_assignment_source_wire_id target_id)

let rec branch_working_target_ids_for_operation_sequence circuit operation_ids =
  operation_ids
  |> List.concat_map (fun operation_id ->
         match instruction_by_id circuit.instructions operation_id with
         | Some instruction -> (
             match (instruction.opcode, instruction.encoder_payload) with
             | Wire_assign, _ -> (
                 match branch_assignment_arm instruction with
                 | Some arm -> [ arm.branch_assignment_output_wire_id ]
                 | None -> [])
             | Wire_branch, Some payload ->
                 branch_working_target_ids_for_operation_sequence circuit
                   (assoc_string_list "thenOperationIds" payload
                  @ assoc_string_list "elseOperationIds" payload)
             | _ -> [])
         | None -> [])
  |> unique_strings

let rec branch_working_operation_sequence_has_cross_target_source circuit
    target_ids operation_ids =
  operation_ids
  |> List.exists (fun operation_id ->
         match instruction_by_id circuit.instructions operation_id with
         | Some instruction -> (
             match (instruction.opcode, instruction.encoder_payload) with
             | Wire_assign, _ -> (
                 match branch_assignment_arm instruction with
                 | Some arm ->
                     branch_working_assignment_cross_references_targets
                       circuit target_ids arm
                 | None -> false)
             | Wire_branch, Some payload ->
                 let nested_ids =
                   assoc_string_list "thenOperationIds" payload
                   @ assoc_string_list "elseOperationIds" payload
                 in
                 branch_working_operation_sequence_has_cross_target_source
                   circuit target_ids nested_ids
             | _ -> false)
         | None -> false)

let branch_working_branch_has_cross_target_source circuit payload =
  let operation_ids =
    assoc_string_list "thenOperationIds" payload
    @ assoc_string_list "elseOperationIds" payload
  in
  let target_ids =
    branch_working_target_ids_for_operation_sequence circuit operation_ids
  in
  branch_working_operation_sequence_has_cross_target_source circuit
    target_ids operation_ids

let rec branch_working_operation_sequence_has_working_effect circuit operation_ids =
  operation_ids
  |> List.exists (fun operation_id ->
         match instruction_by_id circuit.instructions operation_id with
         | Some instruction -> (
             match (instruction.opcode, instruction.encoder_payload) with
             | Wire_assign, _ -> (
                 match branch_assignment_arm instruction with
                 | Some arm ->
                     branch_working_target_supported circuit
                       arm.branch_assignment_output_wire_id
                 | None -> false)
             | Wire_host_call, Some payload -> (
                 match json_string_value "returningValueOutputWireId" payload with
                 | Some output_wire_id ->
                     branch_working_target_supported circuit output_wire_id
                 | None -> false)
             | Wire_branch, Some payload ->
                 branch_working_operation_sequence_has_working_effect circuit
                   (assoc_string_list "thenOperationIds" payload
                  @ assoc_string_list "elseOperationIds" payload)
             | _ -> false)
         | None -> false)

let branch_working_branch_has_working_effect circuit payload =
  branch_working_operation_sequence_has_working_effect circuit
    (assoc_string_list "thenOperationIds" payload
   @ assoc_string_list "elseOperationIds" payload)

let mark_unlowered_mutable_branch_selection ctx circuit payload =
  if branch_working_branch_has_working_effect circuit payload then
    ctx.working_branch_unlowered_mutable_selection_seen <- true

let rec branch_working_operation_sequence_has_search_index_assignment ctx
    circuit operation_ids =
  operation_ids
  |> List.exists (fun operation_id ->
         match instruction_by_id circuit.instructions operation_id with
         | None -> false
         | Some instruction -> (
             match instruction.opcode with
             | Wire_assign -> (
                 match branch_assignment_arm instruction with
                 | Some arm ->
                     branch_working_target_is_search_index ctx circuit
                       arm.branch_assignment_output_wire_id
                 | None -> false)
             | Wire_branch -> (
                 match instruction.encoder_payload with
                 | None -> false
                 | Some payload ->
                     branch_working_operation_sequence_has_search_index_assignment
                       ctx circuit
                       (assoc_string_list "thenOperationIds" payload
                      @ assoc_string_list "elseOperationIds" payload))
             | _ -> false))

let branch_working_branch_has_search_index_assignment ctx circuit payload =
  branch_working_operation_sequence_has_search_index_assignment ctx circuit
    (assoc_string_list "thenOperationIds" payload
   @ assoc_string_list "elseOperationIds" payload)

let branch_working_binding_for_wire ctx circuit env wire_id =
  match branch_working_env_find env wire_id with
  | Some binding -> Ok binding
  | None -> (
      match (wire_memory ctx wire_id, wire_widths ctx circuit wire_id) with
      | Error reason, _ | _, Error reason -> Error reason
      | Ok indices, Ok widths ->
          Ok
            {
              branch_working_indices = indices;
              branch_working_widths = widths;
            })

let branch_working_assignment_binding ctx circuit env instruction =
  match branch_assignment_arm instruction with
  | None -> Error "official-irsource-branch-arm-shape-unsupported"
  | Some arm ->
      if arm.branch_assignment_disclosure then
        Error "official-irsource-branch-arm-shape-unsupported"
      else if
        not
          (branch_working_target_supported circuit
             arm.branch_assignment_output_wire_id)
      then Error "official-irsource-branch-arm-shape-unsupported"
      else
        match
          ( branch_working_binding_for_wire ctx circuit env
              arm.branch_assignment_source_wire_id,
            wire_widths ctx circuit arm.branch_assignment_output_wire_id )
        with
        | Error reason, _ | _, Error reason -> Error reason
        | Ok source_binding, Ok output_widths ->
            if
              List.length source_binding.branch_working_indices
              <> List.length output_widths
              || source_binding.branch_working_widths <> output_widths
            then Error "official-irsource-branch-assignment-merge-width-mismatch"
            else
              Ok
                ( arm.branch_assignment_output_wire_id,
                  {
                    branch_working_indices =
                      source_binding.branch_working_indices;
                    branch_working_widths = output_widths;
                  } )

let branch_working_condition_index ctx circuit env condition_wire_id =
  match branch_working_binding_for_wire ctx circuit env condition_wire_id with
  | Error reason -> Error reason
  | Ok { branch_working_indices = [ index ]; _ } -> Ok index
  | Ok _ -> Error "official-irsource-branch-condition-width-unsupported"

let branch_working_binding_for_target ctx circuit base_env env target_id =
  match branch_working_env_find env target_id with
  | Some binding -> Ok binding
  | None -> branch_working_binding_for_wire ctx circuit base_env target_id

let branch_working_result_targets result =
  result.branch_working_selected_targets

let branch_working_result_skipped result =
  result.branch_working_skipped_operation_ids

let branch_working_operation_id (instruction : instruction) =
  Option.value instruction.operation_id ~default:instruction.instruction_id

let rec branch_working_eval_operation_sequence ctx circuit env operation_ids =
  let rec loop env selected_targets skipped_ids search_index_assigned =
    function
    | [] ->
        Ok
          {
            branch_working_env = env;
            branch_working_selected_targets = unique_strings selected_targets;
            branch_working_skipped_operation_ids = unique_strings skipped_ids;
            branch_working_search_index_assigned = search_index_assigned;
          }
    | operation_id :: rest -> (
        match instruction_by_id circuit.instructions operation_id with
        | None -> Error "official-irsource-branch-arm-unresolved"
        | Some instruction -> (
            let skip_id = branch_working_operation_id instruction in
            match instruction.opcode with
            | Wire_assign -> (
                match
                  branch_working_assignment_binding ctx circuit env instruction
                with
                | Error reason -> Error reason
                | Ok (target_id, binding) ->
                    let search_index_assigned =
                      search_index_assigned
                      || branch_working_target_is_search_index ctx circuit
                           target_id
                    in
                    loop
                      (branch_working_env_set env target_id binding)
                      (target_id :: selected_targets) (skip_id :: skipped_ids)
                      search_index_assigned rest)
            | Wire_display ->
                loop env selected_targets (skip_id :: skipped_ids)
                  search_index_assigned rest
            | Wire_branch -> (
                match branch_working_eval_branch ctx circuit env instruction with
                | Error reason -> Error reason
                | Ok branch_result ->
                    loop branch_result.branch_working_env
                      (branch_working_result_targets branch_result
                      @ selected_targets)
                      (skip_id
                      :: (branch_working_result_skipped branch_result
                         @ skipped_ids))
                      (search_index_assigned
                      || branch_result.branch_working_search_index_assigned)
                      rest)
            | _ -> Error "official-irsource-branch-arm-shape-unsupported"))
  in
  loop env [] [] false operation_ids

and branch_working_eval_branch ctx circuit env instruction =
  match instruction.encoder_payload with
  | None -> Error "official-irsource-branch-payload-missing"
  | Some payload -> (
      match json_string_value "conditionExpressionInputWireId" payload with
      | None -> Error "official-irsource-branch-condition-missing"
      | Some condition_wire_id -> (
          let then_ids = assoc_string_list "thenOperationIds" payload in
          let else_ids = assoc_string_list "elseOperationIds" payload in
          match
            branch_working_condition_index ctx circuit env condition_wire_id
          with
          | Error reason -> Error reason
          | Ok condition_index -> (
              match
                branch_working_eval_operation_sequence ctx circuit env then_ids
              with
              | Error reason -> Error reason
              | Ok then_result -> (
                  match
                    branch_working_eval_operation_sequence ctx circuit env
                      else_ids
                  with
                  | Error reason -> Error reason
                  | Ok else_result ->
                      let target_ids =
                        unique_strings
                          (then_result.branch_working_selected_targets
                         @ else_result.branch_working_selected_targets)
                      in
                      if target_ids = [] then
                        Error
                          "official-irsource-branch-arm-shape-unsupported"
                      else
                        let rec select acc_env selected_targets = function
                          | [] ->
                              Ok
                                {
                                  branch_working_env = acc_env;
                                  branch_working_selected_targets =
                                    unique_strings selected_targets;
                                  branch_working_skipped_operation_ids =
                                    unique_strings
                                      (then_result
                                         .branch_working_skipped_operation_ids
                                      @ else_result
                                          .branch_working_skipped_operation_ids);
                                  branch_working_search_index_assigned =
                                    then_result
                                      .branch_working_search_index_assigned
                                    || else_result
                                         .branch_working_search_index_assigned;
                                }
                          | target_id :: rest ->
                              if
                                not
                                  (branch_working_target_supported circuit
                                     target_id)
                              then
                                Error
                                  "official-irsource-branch-arm-shape-unsupported"
                              else
                                match
                                  ( branch_working_binding_for_target ctx
                                      circuit env
                                      then_result.branch_working_env
                                      target_id,
                                    branch_working_binding_for_target ctx
                                      circuit env
                                      else_result.branch_working_env
                                      target_id,
                                    wire_widths ctx circuit target_id )
                                with
                                | Error reason, _, _
                                | _, Error reason, _
                                | _, _, Error reason ->
                                    Error reason
                                | ( Ok then_binding,
                                    Ok else_binding,
                                    Ok output_widths ) ->
                                    if
                                      List.length
                                        then_binding
                                          .branch_working_indices
                                      <> List.length
                                           else_binding
                                             .branch_working_indices
                                      || then_binding.branch_working_widths
                                         <> else_binding
                                              .branch_working_widths
                                      || then_binding.branch_working_widths
                                         <> output_widths
                                    then
                                      Error
                                        "official-irsource-branch-assignment-merge-width-mismatch"
                                    else
                                      let selected_indices =
                                        List.map2
                                          (fun then_index else_index ->
                                            emit_cond_select
                                              ~source_instruction:instruction
                                              ctx ~bit:condition_index
                                              ~a:then_index ~b:else_index)
                                          then_binding
                                            .branch_working_indices
                                          else_binding
                                            .branch_working_indices
                                      in
                                      let binding =
                                        {
                                          branch_working_indices =
                                            selected_indices;
                                          branch_working_widths =
                                            output_widths;
                                        }
                                      in
                                      select
                                        (branch_working_env_set acc_env
                                           target_id binding)
                                        (target_id :: selected_targets)
                                        rest
                        in
                        select env [] target_ids))))

let restore_ir_source_instruction_state ctx ~next_index ~sequence
    ~instructions_rev ~instruction_mappings_rev ~pending_reserve_rev
    ~ir_source_dest_log_rev =
  ctx.next_index <- next_index;
  ctx.sequence <- sequence;
  ctx.instructions_rev <- instructions_rev;
  ctx.instruction_mappings_rev <- instruction_mappings_rev;
  ctx.pending_reserve_rev <- pending_reserve_rev;
  ctx.ir_source_dest_log_rev <- ir_source_dest_log_rev

let lower_branch_working_tree_merge_instruction ctx circuit instruction =
  match instruction.encoder_payload with
  | None -> false
  | Some payload ->
      if branch_working_branch_has_cross_target_source circuit payload then (
        mark_unlowered_mutable_branch_selection ctx circuit payload;
        false)
      else
      let next_index = ctx.next_index in
      let sequence = ctx.sequence in
      let instructions_rev = ctx.instructions_rev in
      let instruction_mappings_rev = ctx.instruction_mappings_rev in
      let pending_reserve_rev = ctx.pending_reserve_rev in
      let ir_source_dest_log_rev = ctx.ir_source_dest_log_rev in
      let restore () =
        restore_ir_source_instruction_state ctx ~next_index ~sequence
          ~instructions_rev ~instruction_mappings_rev ~pending_reserve_rev
          ~ir_source_dest_log_rev
      in
      match branch_working_eval_branch ctx circuit [] instruction with
      | Error "official-irsource-branch-arm-shape-unsupported" ->
          restore ();
          mark_unlowered_mutable_branch_selection ctx circuit payload;
          false
      | Error reason ->
          restore ();
          add_ir_source_blocker_or_defer ctx reason;
          true
      | Ok result ->
          let selected_targets =
            unique_strings result.branch_working_selected_targets
          in
          if selected_targets = [] then (
            restore ();
            false)
          else
            let rec bindings acc = function
              | [] -> Ok (List.rev acc)
              | target_id :: rest -> (
                  match branch_working_env_find result.branch_working_env target_id
                  with
                  | None -> Error "official-irsource-wire-memory-unbound"
                  | Some binding -> bindings ((target_id, binding) :: acc) rest)
            in
            match bindings [] selected_targets with
            | Error reason ->
                restore ();
                add_ir_source_blocker_or_defer ctx reason;
                true
            | Ok selected_bindings ->
                List.iter
                  (fun (target_id, binding) ->
                    set_wire_memory ctx
                      ~binding_kind:
                        "branch-selected-working-assignment-output"
                      circuit target_id binding.branch_working_widths
                      binding.branch_working_indices)
                  selected_bindings;
                List.iter (mark_operation_skipped ctx)
                  result.branch_working_skipped_operation_ids;
                ctx.working_branch_selection_lowered <- true;
                if result.branch_working_search_index_assigned then
                  ctx.working_branch_search_selection_lowered <- true;
                true

let lower_branch_ledger_write_instruction ctx circuit instruction =
  match instruction.encoder_payload with
  | None -> false
  | Some payload -> (
      match json_string_value "conditionExpressionInputWireId" payload with
      | None -> false
      | Some condition_wire_id -> (
          if branch_working_branch_has_cross_target_source circuit payload then (
            mark_unlowered_mutable_branch_selection ctx circuit payload;
            false)
          else
          let then_ids = assoc_string_list "thenOperationIds" payload in
          let else_ids = assoc_string_list "elseOperationIds" payload in
          match
            ( branch_assignment_arms_and_display_noops_for_operation_ids
                circuit then_ids,
              branch_assignment_arms_and_display_noops_for_operation_ids
                circuit else_ids )
          with
          | Some (then_arms, then_display_noops),
            Some (else_arms, else_display_noops) -> (
              match branch_assignment_pairs then_arms else_arms with
              | Some pairs
                when List.for_all
                       (branch_assignment_pair_is_disclosed_ledger_write
                          circuit)
                       pairs -> (
                  match scalar_wire_memory ctx condition_wire_id with
                  | Error reason ->
                      add_ir_source_blocker_or_defer ctx reason;
                      true
                  | Ok condition_index -> (
                      match
                        validate_branch_ledger_write_selections ctx circuit
                          pairs
                      with
                      | Error reason ->
                          add_ir_source_blocker_or_defer ctx reason;
                          true
                      | Ok selections ->
                          List.iter
                            (fun selection ->
                              let pair = selection.branch_selection_pair in
                              let output_widths =
                                selection.branch_selection_output_widths
                              in
                              let then_arm =
                                pair.branch_assignment_then_arm
                              in
                              let output_wire_id =
                                then_arm.branch_assignment_output_wire_id
                              in
                              let then_indices =
                                selection.branch_selection_then_indices
                              in
                              let else_indices =
                                selection.branch_selection_else_indices
                              in
                              let output_wire =
                                selection.branch_selection_output_wire
                              in
                              let selected_indices =
                                List.map2
                                  (fun then_index else_index ->
                                    emit_cond_select
                                      ~source_instruction:instruction ctx
                                      ~bit:condition_index ~a:then_index
                                      ~b:else_index)
                                  then_indices else_indices
                              in
                              set_wire_memory ctx
                                ~binding_kind:
                                  "branch-selected-ledger-write-output"
                                circuit output_wire_id output_widths
                                selected_indices;
                              (* Lane S: under transcript binding the
                                 output leg carries the return value
                                 only — the ledger echo is dropped and
                                 the write is declared by the epilogue
                                 from the merged binding above. *)
                              if not ctx.transcript_binding_model then
                                List.iter
                                  (emit_output_for_wire
                                     ~source_instruction:instruction
                                     ~output_kind:"ledger-write" ctx
                                     output_wire)
                                  selected_indices)
                            selections;
                          List.iter
                            (fun selection ->
                              let pair = selection.branch_selection_pair in
                              mark_operation_skipped ctx
                                pair.branch_assignment_then_operation_id;
                              mark_operation_skipped ctx
                                pair.branch_assignment_else_operation_id)
                            selections;
                          List.iter (mark_operation_skipped ctx)
                            (then_display_noops @ else_display_noops);
                          true))
              | _ -> false)
          | _ -> false))

let lower_branch_assignment_merge_instruction ctx circuit instruction =
  match instruction.encoder_payload with
  | None -> false
  | Some payload -> (
      match json_string_value "conditionExpressionInputWireId" payload with
      | None -> false
      | Some condition_wire_id -> (
          let then_ids = assoc_string_list "thenOperationIds" payload in
          let else_ids = assoc_string_list "elseOperationIds" payload in
          match
            ( branch_assignment_arms_and_display_noops_for_operation_ids
                circuit then_ids,
              branch_assignment_arms_and_display_noops_for_operation_ids
                circuit else_ids )
          with
          | Some (then_arms, then_display_noops),
            Some (else_arms, else_display_noops) -> (
              match branch_assignment_pairs then_arms else_arms with
              | Some pairs
                when List.for_all
                       (branch_assignment_pair_is_working_merge circuit)
                       pairs -> (
                  match scalar_wire_memory ctx condition_wire_id with
                  | Error reason ->
                      add_ir_source_blocker_or_defer ctx reason;
                      true
                  | Ok condition_index -> (
                      match
                        validate_branch_assignment_merge_selections ctx
                          circuit pairs
                      with
                      | Error reason ->
                          add_ir_source_blocker_or_defer ctx reason;
                          true
                      | Ok selections ->
                          List.iter
                            (fun selection ->
                              let pair =
                                selection.branch_assignment_merge_pair
                              in
                              let output_wire_id =
                                pair.branch_assignment_then_arm
                                  .branch_assignment_output_wire_id
                              in
                              let selected_indices =
                                List.map2
                                  (fun then_index else_index ->
                                    emit_cond_select
                                      ~source_instruction:instruction ctx
                                      ~bit:condition_index ~a:then_index
                                      ~b:else_index)
                                  selection.branch_assignment_merge_then_indices
                                  selection.branch_assignment_merge_else_indices
                              in
                              set_wire_memory ctx
                                ~binding_kind:
                                  "branch-selected-working-assignment-output"
                                circuit output_wire_id
                                selection
                                  .branch_assignment_merge_output_widths
                                selected_indices)
                            selections;
                          List.iter
                            (fun selection ->
                              let pair =
                                selection.branch_assignment_merge_pair
                              in
                              mark_operation_skipped ctx
                                pair.branch_assignment_then_operation_id;
                              mark_operation_skipped ctx
                                pair.branch_assignment_else_operation_id)
                            selections;
                          List.iter (mark_operation_skipped ctx)
                            (then_display_noops @ else_display_noops);
                          true))
              | _ -> false)
          | _ -> false))

let lower_host_call_instruction ctx circuit instruction =
  match instruction.encoder_payload with
  | None -> add_ir_source_blocker ctx "official-irsource-host-call-payload-missing"
  | Some payload -> (
      let callback_name = host_call_callback_name payload in
      let argument_wire_ids =
        assoc_string_list "argumentExpressionInputWireIds" payload
      in
      let output_wire_id =
        json_string_value "returningValueOutputWireId" payload
      in
      let argument_blockers =
        argument_wire_ids
        |> List.filter_map (fun wire_id ->
               match wire_memory ctx wire_id with
               | Ok _ -> None
               | Error "official-irsource-wire-memory-unbound" ->
                   raise Ir_source_deferred
               | Error reason -> Some reason)
      in
      match (callback_name, output_wire_id) with
      | None, _ ->
          add_ir_source_blocker ctx "official-irsource-host-call-callback-missing"
      | _, None ->
          add_ir_source_blocker ctx
            "official-irsource-host-call-returning-wire-missing"
      | Some _, Some output_wire_id -> (
          let return_wire_is_private_input =
            List.mem output_wire_id circuit.witness_callback_return_wire_ids
          in
          let return_memory_blockers =
            match wire_memory ctx output_wire_id with
            | Ok _ when return_wire_is_private_input -> []
            | Ok _ ->
                [
                  "official-irsource-host-call-returning-wire-not-witness-private-input";
                ]
            | Error "official-irsource-wire-memory-unbound" ->
                [
                  "official-irsource-host-call-return-private-input-unbound";
                ]
            | Error reason -> [ reason ]
          in
          List.iter (add_ir_source_blocker ctx)
            (unique_strings (argument_blockers @ return_memory_blockers))))

let lower_reject_instruction ctx instruction =
  let false_index = emit_load_imm ~source_instruction:instruction ctx "00" in
  emit_assert ~source_instruction:instruction ctx false_index

type branch_return_reject_arm = {
  branch_return_reject_return_operation_id : string;
  branch_return_reject_reject_operation_id : string;
  branch_return_reject_return_wire_id : string;
  branch_return_reject_assertion_matches_condition : bool;
}

let branch_return_reject_arm circuit then_id else_id =
  match
    ( instruction_by_id circuit.instructions then_id,
      instruction_by_id circuit.instructions else_id )
  with
  | Some then_instruction, Some else_instruction -> (
      match
        ( branch_return_source_wire then_instruction,
          operation_id_is_reject circuit else_id,
          operation_id_is_reject circuit then_id,
          branch_return_source_wire else_instruction )
      with
      | Some return_wire_id, true, _, _ ->
          Ok
            {
              branch_return_reject_return_operation_id = then_id;
              branch_return_reject_reject_operation_id = else_id;
              branch_return_reject_return_wire_id = return_wire_id;
              branch_return_reject_assertion_matches_condition = true;
            }
      | _, _, true, Some return_wire_id ->
          Ok
            {
              branch_return_reject_return_operation_id = else_id;
              branch_return_reject_reject_operation_id = then_id;
              branch_return_reject_return_wire_id = return_wire_id;
              branch_return_reject_assertion_matches_condition = false;
            }
      | _ -> Error "official-irsource-branch-return-reject-arms-required")
  | _ -> Error "official-irsource-branch-arm-unresolved"

let lower_branch_return_reject_instruction ctx circuit instruction =
  match instruction.encoder_payload with
  | None -> false
  | Some payload -> (
      match json_string_value "conditionExpressionInputWireId" payload with
      | None -> false
      | Some condition_wire_id -> (
          let then_ids = assoc_string_list "thenOperationIds" payload in
          let else_ids = assoc_string_list "elseOperationIds" payload in
          match (then_ids, else_ids) with
          | [ then_id ], [ else_id ] -> (
              match branch_return_reject_arm circuit then_id else_id with
              | Error "official-irsource-branch-return-reject-arms-required" ->
                  false
              | Error reason ->
                  add_ir_source_blocker ctx reason;
                  true
              | Ok arm -> (
                  match
                    ( scalar_wire_memory ctx condition_wire_id,
                      wire_memory ctx
                        arm.branch_return_reject_return_wire_id )
                  with
                  | Error reason, _ | _, Error reason ->
                      add_ir_source_blocker_or_defer ctx reason;
                      true
                  | Ok condition_index, Ok return_indices ->
                      let assertion_matches_condition =
                        arm.branch_return_reject_assertion_matches_condition
                      in
                      let assertion_index =
                        if assertion_matches_condition then condition_index
                        else
                          emit_not ~source_instruction:instruction ctx
                            ~a:condition_index
                      in
                      emit_assert ~source_instruction:instruction ctx
                        assertion_index;
                      ctx.reject_guard_assert_lowered <- true;
                      (match
                         wire_by_id_tables (dependency_tables circuit)
                           arm.branch_return_reject_return_wire_id
                       with
                      | None ->
                          List.iter
                            (fun return_index ->
                              emit_output ~source_instruction:instruction
                                ~output_kind:"return-value" ctx return_index)
                            return_indices
                      | Some return_wire ->
                          List.iter
                            (emit_output_for_wire
                               ~source_instruction:instruction
                               ~output_kind:"return-value" ctx return_wire)
                            return_indices);
                      mark_operation_skipped ctx
                        arm.branch_return_reject_return_operation_id;
                      mark_operation_skipped ctx
                        arm.branch_return_reject_reject_operation_id;
                      true))
          | _ -> false))

let lower_branch_return_instruction ctx circuit instruction =
  match instruction.encoder_payload with
  | None -> add_ir_source_blocker ctx "official-irsource-branch-payload-missing"
  | Some payload -> (
      match json_string_value "conditionExpressionInputWireId" payload with
      | None ->
          add_ir_source_blocker ctx
            "official-irsource-branch-condition-missing"
      | Some condition_wire_id -> (
          let then_ids = assoc_string_list "thenOperationIds" payload in
          let else_ids = assoc_string_list "elseOperationIds" payload in
          match (then_ids, else_ids) with
          | [ then_id ], [ else_id ] -> (
              match
                ( instruction_by_id circuit.instructions then_id,
                  instruction_by_id circuit.instructions else_id )
              with
              | None, _ | _, None ->
                  add_ir_source_blocker ctx
                    "official-irsource-branch-arm-unresolved"
              | Some then_instruction, Some else_instruction -> (
                  let then_return_wire =
                    branch_return_source_wire then_instruction
                  in
                  let else_return_wire =
                    branch_return_source_wire else_instruction
                  in
                  match
                    ( then_return_wire,
                      else_return_wire,
                      scalar_wire_memory ctx condition_wire_id )
                  with
                  | None, _, _ | _, None, _ ->
                      add_ir_source_blocker ctx
                        "official-irsource-branch-return-arms-required"
                  | _, _, Error reason ->
                      add_ir_source_blocker_or_defer ctx reason
                  | Some then_wire_id, Some else_wire_id, Ok condition_index
                    -> (
                      match
                        ( wire_memory ctx then_wire_id,
                          wire_memory ctx else_wire_id,
                          wire_widths ctx circuit then_wire_id,
                          wire_widths ctx circuit else_wire_id )
                      with
                      | Error reason, _, _, _
                      | _, Error reason, _, _
                      | _, _, Error reason, _
                      | _, _, _, Error reason ->
                          add_ir_source_blocker_or_defer ctx reason
                      | Ok then_indices, Ok else_indices, Ok then_widths,
                        Ok else_widths ->
                          if
                            List.length then_indices
                            <> List.length else_indices
                            || then_widths <> else_widths
                          then
                            add_ir_source_blocker ctx
                              "official-irsource-branch-return-width-mismatch"
                          else (
                            List.iter2
                              (fun then_index else_index ->
                                let selected_index =
                                  emit_cond_select
                                    ~source_instruction:instruction ctx
                                    ~bit:condition_index ~a:then_index
                                    ~b:else_index
                                in
                                emit_output ~source_instruction:instruction
                                  ~output_kind:"return-value" ctx selected_index)
                              then_indices else_indices;
                            mark_operation_skipped ctx then_id;
                            mark_operation_skipped ctx else_id))))
          | _ ->
              add_ir_source_blocker ctx
                "official-irsource-branch-arm-shape-unsupported"))

let map_lookup_output_wire_ids instructions =
  instructions
  |> List.filter (fun (instruction : instruction) ->
         match instruction.opcode with Expr_map_lookup -> true | _ -> false)
  |> List.concat_map (fun instruction -> instruction.output_wire_ids)
  |> unique_strings

let uint_arithmetic_policy_instruction_blocker circuit instruction =
  match (instruction.opcode, instruction.encoder_payload) with
  | Expr_binary_op, Some payload -> (
      match
        ( json_string_value "operatorKind" payload,
          json_string_value "operator" payload,
          json_string_value "leftInputWireId" payload,
          json_string_value "rightInputWireId" payload,
          json_string_value "outputExpressionWireId" payload )
      with
      | operator_kind, operator, Some left_wire_id, Some right_wire_id,
        Some output_wire_id ->
          let op =
            match operator_kind with
            | Some value -> value
            | None -> Option.value operator ~default:""
          in
          (match
             uint_arithmetic_constant_fold_decision payload circuit ~op
               ~left_wire_id ~right_wire_id ~output_wire_id
           with
          | Uint_arithmetic_folded _ -> None
          | Uint_arithmetic_blocked reason -> Some reason
          | Uint_arithmetic_not_constant ->
              uint_arithmetic_policy_blocker payload circuit ~op ~left_wire_id
                ~right_wire_id ~output_wire_id)
      | _ -> None)
  | _ -> None

let rec wire_uint_arithmetic_policy_blockers_tables tables circuit seen
    wire_id =
  if List.mem wire_id seen then []
  else
    match Hashtbl.find_opt tables.uint_policy_blockers wire_id with
    | Some blockers -> blockers
    | None ->
        let seen = wire_id :: seen in
        let blockers =
          Hashtbl.find_opt tables.producers_by_wire wire_id
          |> Option.value ~default:[]
          |> List.concat_map (fun instruction ->
                 let own =
                   match
                     uint_arithmetic_policy_instruction_blocker circuit
                       instruction
                   with
                   | Some blocker -> [ blocker ]
                   | None -> []
                 in
                 own
                 @ (instruction.input_wire_ids
                   |> List.concat_map
                        (wire_uint_arithmetic_policy_blockers_tables tables
                           circuit seen)))
          |> unique_strings
        in
        Hashtbl.add tables.uint_policy_blockers wire_id blockers;
        blockers

let wire_uint_arithmetic_policy_blockers circuit seen wire_id =
  wire_uint_arithmetic_policy_blockers_tables (dependency_tables circuit)
    circuit seen wire_id

let instruction_uint_arithmetic_policy_blockers circuit instruction =
  let own =
    match uint_arithmetic_policy_instruction_blocker circuit instruction with
    | Some blocker -> [ blocker ]
    | None -> []
  in
  own
  @ (instruction.input_wire_ids
    |> List.concat_map (wire_uint_arithmetic_policy_blockers circuit []))
  |> unique_strings

let return_depends_on_map_lookup circuit instruction =
  match (instruction.opcode, instruction.encoder_payload) with
  | Wire_return, Some payload -> (
      match json_string_value "returnExpressionInputWireId" payload with
      | Some wire_id -> List.mem wire_id (map_lookup_output_wire_ids circuit.instructions)
      | None -> false)
  | _ -> false

let expression_instruction (instruction : instruction) =
  match instruction.opcode with
  | Expr_reference | Expr_persistent_hash | Expr_map_lookup
  | Expr_length_property | Expr_includes_call | Expr_index_access
  | Expr_function_call | Expr_data_constr_call | Expr_unary_op
  | Expr_conditional | Expr_slice | Expr_bytes_concat | Expr_binary_op
  | Expr_boolean_literal | Expr_bytes_literal | Expr_pad_bytes_literal
  | Expr_uint_literal ->
      true
  | Wire_assign | Wire_branch | Wire_return | Wire_return_unit
  | Wire_map_insert | Wire_host_call | Wire_reject | Wire_display
  | Unsupported_opcode _ ->
      false

let lower_ir_source_instruction ctx circuit instruction =
  if instruction_skipped ctx instruction then ()
  else
    match instruction.opcode with
  | Expr_reference -> lower_reference_instruction ctx circuit instruction
  | Expr_persistent_hash -> lower_persistent_hash_instruction ctx circuit instruction
  | Expr_map_lookup -> lower_map_lookup_instruction ctx circuit instruction
  | Expr_data_constr_call ->
      lower_data_constr_call_instruction ctx circuit instruction
  | Expr_boolean_literal
  | Expr_bytes_literal
  | Expr_pad_bytes_literal
  | Expr_uint_literal ->
      lower_literal_instruction ctx circuit instruction
  | Expr_function_call -> lower_function_call_instruction ctx circuit instruction
  | Expr_conditional -> lower_conditional_instruction ctx circuit instruction
  | Expr_length_property ->
      lower_length_property_instruction ctx circuit instruction
  | Expr_includes_call ->
      lower_includes_call_instruction ctx circuit instruction
  | Expr_index_access ->
      lower_index_access_instruction ctx circuit instruction
  | Expr_slice -> lower_slice_instruction ctx circuit instruction
  | Expr_bytes_concat -> lower_bytes_concat_instruction ctx circuit instruction
  | Expr_binary_op -> lower_binary_op_instruction ctx circuit instruction
  | Expr_unary_op -> lower_unary_op_instruction ctx circuit instruction
  | Wire_branch ->
      if not (lower_branch_ledger_write_instruction ctx circuit instruction)
      then
        if not (lower_branch_assignment_merge_instruction ctx circuit instruction)
        then
          if
            not
              (lower_branch_working_tree_merge_instruction ctx circuit
                 instruction)
          then
            if
              not
                (lower_branch_reject_guard_instruction ctx circuit
                   instruction)
            then
              if
                not
                  (lower_branch_return_reject_instruction ctx circuit
                     instruction)
              then lower_branch_return_instruction ctx circuit instruction
  | Wire_assign -> lower_assign_instruction ctx circuit instruction
  | Wire_host_call -> lower_host_call_instruction ctx circuit instruction
  | Wire_map_insert -> lower_map_insert_instruction ctx circuit instruction
  | Wire_display -> ()
  | Wire_reject -> (
      match instruction.operation_id with
      | Some operation_id when operation_id_is_branch_arm circuit operation_id ->
          mark_operation_skipped ctx operation_id
      | _ -> lower_reject_instruction ctx instruction)
  | Wire_return -> lower_return_instruction ctx circuit instruction
  | Wire_return_unit -> ()
  | Unsupported_opcode value ->
      add_ir_source_blocker ctx
        ("official-irsource-wire-opcode-unknown:" ^ value)

let source_shape_blocker_promoted_by_working_branch_selection ctx blocker =
  match blocker with
  | "official-irsource-source-mutable-branch-state-merge-not-lowered" ->
      ctx.working_branch_selection_lowered
      && not ctx.working_branch_unlowered_mutable_selection_seen
      && not
           (string_list_contains "official-irsource-branch-arm-shape-unsupported"
              ctx.blockers)
  | "official-irsource-source-search-unrolled-control-not-lowered" ->
      ctx.working_branch_search_selection_lowered
      && not
           (string_list_contains "official-irsource-branch-arm-shape-unsupported"
              ctx.blockers)
  | _ -> false

(* R7 guard-range (M2): the perform-dynamic unroll blockers lift ONLY
   when a reject-arm guard lowered to a genuine conditional assert during
   this circuit's lowering (reject_guard_assert_lowered) and no
   branch-arm-shape refusal was recorded. Readiness still requires the
   FULL blocker set to be empty, so a guard whose condition never bound
   (defer/classify path) or any other unlowered shape keeps the circuit
   refused. This is the revisit the R7-FOLLOWUP M3 comment allowed:
   guard lowering + range policy present, never deletion. *)
let source_shape_blocker_promoted_by_reject_guard ctx blocker =
  match blocker with
  | "official-irsource-source-perform-varying-dynamic-unroll-not-lowered"
  | "official-irsource-source-perform-until-dynamic-unroll-not-lowered" ->
      ctx.reject_guard_assert_lowered
      && not
           (string_list_contains "official-irsource-branch-arm-shape-unsupported"
              ctx.blockers)
  | _ -> false

let filter_promoted_source_shape_blockers ctx blockers =
  blockers
  |> List.filter (fun blocker ->
         not
           (source_shape_blocker_promoted_by_working_branch_selection ctx
              blocker
           || source_shape_blocker_promoted_by_reject_guard ctx blocker))

let expression_producer_for_wire circuit wire_id =
  wire_producers circuit wire_id
  |> List.find_opt (fun instruction ->
         expression_instruction instruction)

let operation_expression_input_wire_ids circuit instruction =
  let rec collect seen (instruction : instruction) =
    if List.mem instruction.instruction_id seen then []
    else
      let seen = instruction.instruction_id :: seen in
      match (instruction.opcode, instruction.encoder_payload) with
      | Wire_assign, Some payload ->
          (match json_string_value "sourceExpressionInputWireId" payload with
          | Some wire_id -> [ wire_id ]
          | None -> [])
      | Wire_return, Some payload ->
          (match json_string_value "returnExpressionInputWireId" payload with
          | Some wire_id -> [ wire_id ]
          | None -> [])
      | Wire_branch, Some payload ->
          let condition =
            match json_string_value "conditionExpressionInputWireId" payload with
            | Some wire_id -> [ wire_id ]
            | None -> []
          in
          let arm_inputs =
            assoc_string_list "thenOperationIds" payload
            @ assoc_string_list "elseOperationIds" payload
            |> List.filter_map (instruction_by_id circuit.instructions)
            |> List.concat_map (collect seen)
          in
          condition @ arm_inputs
      | Wire_map_insert, Some payload ->
          [
            json_string_value "keyExpressionInputWireId" payload;
            json_string_value "valueExpressionInputWireId" payload;
          ]
          |> List.filter_map Fun.id
      | Wire_host_call, Some payload ->
          assoc_string_list "argumentExpressionInputWireIds" payload
      | Wire_display, Some payload ->
          (match json_string_value "messageExpressionInputWireId" payload with
          | Some wire_id -> [ wire_id ]
          | None -> [])
      | _ -> []
  in
  collect [] instruction |> unique_strings

(* DEF-E-23: [lowered] dedupes producer emission per wire. It used to be
   created fresh on every call, so when the deferred-instruction retry loop
   re-ran an operation, its producers (load_imm/copy/persistent_hash) were
   re-emitted and the instruction stream bloated. The retry loop in
   lower_ir_source_instructions now creates one table and threads it
   through every pass. *)
let lower_expression_dependencies_for_operation
    ?(lowered = Hashtbl.create 16) ctx circuit instruction =
  let rec lower seen wire_id =
    if Hashtbl.mem lowered wire_id || List.mem wire_id seen then ()
    else
      match expression_producer_for_wire circuit wire_id with
      | None -> ()
      | Some producer ->
          let seen = wire_id :: seen in
          List.iter (lower seen) producer.input_wire_ids;
          lower_ir_source_instruction ctx circuit producer;
          Hashtbl.replace lowered wire_id ()
  in
  operation_expression_input_wire_ids circuit instruction
  |> List.iter (lower [])

let lower_ir_source_operation ?(lowered = Hashtbl.create 16) ctx circuit
    instruction =
  if instruction_skipped ctx instruction then ()
  else (
    let blocker_count = List.length ctx.blockers in
    try
      lower_expression_dependencies_for_operation ~lowered ctx circuit
        instruction;
      lower_ir_source_instruction ctx circuit instruction
    with Ir_source_deferred ->
      if List.length ctx.blockers > blocker_count then ()
      else raise Ir_source_deferred)

let branch_reject_guard_has_uint_range_refinement circuit =
  branch_reject_guard_condition_wire_ids circuit
  |> List.exists (fun condition_wire_id ->
         Option.is_some
           (uint_guard_refinement_from_condition circuit condition_wire_id
              ~assertion_value:true)
         || Option.is_some
              (uint_guard_refinement_from_condition circuit condition_wire_id
                 ~assertion_value:false))

let requires_operation_scoped_expression_lowering circuit =
  let has_opcode opcode =
    List.exists
      (fun (instruction : instruction) -> instruction.opcode = opcode)
      circuit.instructions
  in
  let has_sequential_internal_assignment =
    duplicate_strings (all_instruction_output_wire_ids circuit.instructions)
    |> List.exists (sequential_internal_assignment_duplicate_output_wire circuit)
  in
  (has_sequential_internal_assignment
  && has_opcode Expr_slice && has_opcode Expr_bytes_concat
  && has_opcode Expr_conditional)
  || branch_reject_guard_has_uint_range_refinement circuit

(* MZK-O R9: stable token for instructions stuck on a genuine dependency
   cycle. Machine code: MIDNIGHT-DIRECT-OFFICIAL-IRSOURCE-DEPENDENCY-CYCLE
   via diagnostic_code_of_unsupported_reason. *)
let ir_source_dependency_cycle_blocker = "official-irsource-dependency-cycle"

(* MZK-O R9: deferral snapshot. [touched_epochs] records every wire the
   last attempt read with its fact epoch then; [skipped_epoch] records
   the skip-set generation. *)
type ir_source_defer_snapshot = {
  touched_epochs : (string * int option) list;
  skipped_epoch : int;
}

(* MZK-O R9: Tarjan SCC over the witnessed-wait graph. An edge X -> Y
   exists iff X's last attempt read an output wire of Y while unbound
   and that wire is still unbound. Returns the ids of instructions on
   a dependency cycle (nontrivial SCC members + self-loops). Every
   edge is a witnessed wait, so a reported cycle is genuine; anything
   missed falls through to the legacy classification below. *)
let dependency_cycle_members ctx deferred =
  let outputs_by_wire : (string, string list) Hashtbl.t = Hashtbl.create 16 in
  List.iter
    (fun ((instruction : instruction), _) ->
      List.iter
        (fun wire_id ->
          let producers =
            Hashtbl.find_opt outputs_by_wire wire_id
            |> Option.value ~default:[]
          in
          if not (List.mem instruction.instruction_id producers) then
            Hashtbl.replace outputs_by_wire wire_id
              (instruction.instruction_id :: producers))
        instruction.output_wire_ids)
    deferred;
  let successors : (string, string list) Hashtbl.t = Hashtbl.create 16 in
  List.iter
    (fun ((instruction : instruction), snapshot) ->
      let touched =
        match snapshot with
        | None -> []
        | Some snapshot ->
            List.map fst snapshot.touched_epochs |> unique_strings
      in
      let waited =
        touched
        |> List.filter (fun wire_id ->
               not (Hashtbl.mem ctx.wire_indices wire_id))
        |> List.concat_map (fun wire_id ->
               Hashtbl.find_opt outputs_by_wire wire_id
               |> Option.value ~default:[])
        |> unique_strings
      in
      Hashtbl.replace successors instruction.instruction_id waited)
    deferred;
  let index_of = Hashtbl.create 16 in
  let lowlink = Hashtbl.create 16 in
  let on_stack = Hashtbl.create 16 in
  let stack = ref [] in
  let next_index = ref 0 in
  let members = ref [] in
  let rec strongconnect vertex =
    Hashtbl.replace index_of vertex !next_index;
    Hashtbl.replace lowlink vertex !next_index;
    next_index := !next_index + 1;
    stack := vertex :: !stack;
    Hashtbl.replace on_stack vertex true;
    let succs =
      Hashtbl.find_opt successors vertex |> Option.value ~default:[]
    in
    List.iter
      (fun successor ->
        if not (Hashtbl.mem index_of successor) then (
          strongconnect successor;
          Hashtbl.replace lowlink vertex
            (min (Hashtbl.find lowlink vertex)
               (Hashtbl.find lowlink successor)))
        else if Hashtbl.find_opt on_stack successor = Some true then
          Hashtbl.replace lowlink vertex
            (min (Hashtbl.find lowlink vertex)
               (Hashtbl.find index_of successor)))
      succs;
    if Hashtbl.find lowlink vertex = Hashtbl.find index_of vertex then (
      let component = ref [] in
      let draining = ref true in
      while !draining do
        match !stack with
        | [] -> draining := false
        | head :: rest ->
            stack := rest;
            Hashtbl.replace on_stack head false;
            component := head :: !component;
            if String.equal head vertex then draining := false
      done;
      match !component with
      | [ single ] ->
          let self_loop =
            List.mem single
              (Hashtbl.find_opt successors single |> Option.value ~default:[])
          in
          if self_loop then members := single :: !members
      | _ :: _ -> members := !component @ !members
      | [] -> ())
  in
  List.iter
    (fun ((instruction : instruction), _) ->
      if not (Hashtbl.mem index_of instruction.instruction_id) then
        strongconnect instruction.instruction_id)
    deferred;
  !members

let classify_deferred_ir_source_instruction ctx circuit on_cycle
    (instruction : instruction) =
  if List.mem instruction.instruction_id on_cycle then
    add_ir_source_blocker ctx ir_source_dependency_cycle_blocker
  else if instruction_depends_on_raw_data_identity circuit instruction then
    add_ir_source_blocker ctx data_identity_semantics_blocker
  else if raw_data_boundary_instruction circuit instruction then
    add_ir_source_blocker ctx data_boundary_semantics_blocker
  else
    match instruction_uint_arithmetic_policy_blockers circuit instruction with
    | blocker :: rest ->
        List.iter (add_ir_source_blocker ctx) (blocker :: rest)
    | [] ->
        if return_depends_on_map_lookup circuit instruction then
          add_ir_source_blocker ctx "official-irsource-map-lookup-output-unbound"
        else add_ir_source_blocker ctx "official-irsource-wire-memory-unbound"

let lower_ir_source_instructions ctx circuit instructions =
  let operation_scoped =
    requires_operation_scoped_expression_lowering circuit
  in
  let instructions =
    if operation_scoped then
      List.filter (fun row -> not (expression_instruction row)) instructions
    else instructions
  in
  (* DEF-E-23: one producer-dedupe table for every retry pass. *)
  let lowered = Hashtbl.create 16 in
  (* MZK-O R9: dependency-driven worklist replacing the rescan-everything
     retry loop. Each wave scans the remaining instructions in original
     order; an instruction is skipped iff its deferral snapshot is fresh
     (every wire its last attempt read has an unchanged fact epoch, the
     skip set is unchanged, and the attempt read at least one wire). A
     skipped attempt is an effect-free replay of its last attempt (same
     path, same deferral, same idempotent side effects), so the success
     order, emission, producer-memo evolution and blockers are identical
     to the old loop while deferred instructions cost one cheap epoch
     check per wave instead of a full lowering attempt. Termination: a
     wave continues only on emission progress, else the fixpoint is
     classified (with genuine dependency cycles diagnosed above). *)
  let attempt instruction =
    if operation_scoped then
      lower_ir_source_operation ~lowered ctx circuit instruction
    else lower_ir_source_instruction ctx circuit instruction
  in
  let snapshot_fresh snapshot =
    match snapshot with
    | None -> false
    | Some snapshot ->
        snapshot.touched_epochs <> []
        && snapshot.skipped_epoch = ctx.skipped_epoch
        && List.for_all
             (fun (wire_id, epoch) ->
               Hashtbl.find_opt ctx.wire_epochs wire_id = epoch)
             snapshot.touched_epochs
  in
  let take_attempt instruction =
    ctx.touched_rev <- [];
    ctx.ir_source_attempt_count <- ctx.ir_source_attempt_count + 1;
    try
      attempt instruction;
      None
    with Ir_source_deferred ->
      let touched_epochs =
        unique_strings ctx.touched_rev
        |> List.map (fun wire_id ->
               (wire_id, Hashtbl.find_opt ctx.wire_epochs wire_id))
      in
      Some { touched_epochs; skipped_epoch = ctx.skipped_epoch }
  in
  let rec loop remaining =
    match remaining with
    | [] -> ()
    | _ ->
        let before_sequence = ctx.sequence in
        let deferred =
          List.filter_map
            (fun (instruction, snapshot) ->
              if snapshot_fresh snapshot then (
                ctx.ir_source_skip_count <- ctx.ir_source_skip_count + 1;
                Some (instruction, snapshot))
              else
                match take_attempt instruction with
                | None -> None
                | Some snapshot -> Some (instruction, Some snapshot))
            remaining
        in
        if deferred = [] then ()
        else if ctx.sequence > before_sequence then loop deferred
        else
          let on_cycle = dependency_cycle_members ctx deferred in
          List.iter
            (fun (instruction, _) ->
              classify_deferred_ir_source_instruction ctx circuit on_cycle
                instruction)
            deferred
  in
  loop (List.map (fun instruction -> (instruction, None)) instructions)

let role_json = function
  | None -> `Null
  | Some role -> `String (role_to_string role)

(* Lane M2b/E3: transcript-bound map access eligibility. A map read is
   transcript-wirable when the map wire is ledger-backed (role
   resolution over equivalent reference wires), the key is disclosed
   (public-input/linkage role on the key wire or an equivalent
   reference), and the key/value types carry field widths — the gather
   side fixes a disclosed key at query time (ANALYSIS §2.1), which is
   what makes the key-as-Value Idx path expressible. *)
let wire_role_is_disclosed = function
  | Some (Public_input | Public_argument | Linkage) -> true
  | _ -> false

let map_lookup_key_wire_disclosed circuit key_wire_id =
  List.mem key_wire_id circuit.public_input_wire_ids
  || equivalent_reference_wire_ids circuit key_wire_id
     |> List.exists (fun wire_id ->
            match wire_by_id_tables (dependency_tables circuit) wire_id with
            | Some wire -> wire_role_is_disclosed wire.role
            | None -> false)

let map_lookup_transcript_eligible circuit ~map_wire_id ~key_wire_id ~key_type
    ~value_type =
  (match map_lookup_wire_role_resolution circuit map_wire_id with
  | Map_lookup_wire_role_supported _ -> true
  | _ -> false)
  && map_lookup_key_wire_disclosed circuit key_wire_id
  && (match field_byte_widths_for_identity_type key_type with
     | Ok _ -> true
     | Error _ -> false)
  && (match field_byte_widths_for_identity_type value_type with
     | Ok _ -> true
     | Error _ -> false)

(* Lane M2b/E3: ledger cell of a map wire. Map references alias the
   declared ledger map wire (which carries the storage value_name), and
   the M2b/bugs per-generation wires carry the versioned <name>@v<N>
   spelling — both resolve to the base storage name's cell. *)
let storage_base_name name =
  match String.index_opt name '@' with
  | None -> name
  | Some index -> String.sub name 0 index

let ledger_cell_of_map_wire circuit ledger_cells map_wire_id =
  let candidate_names =
    (map_wire_id :: equivalent_reference_wire_ids circuit map_wire_id)
    |> List.filter_map (fun candidate_wire_id ->
           wire_by_id_tables (dependency_tables circuit) candidate_wire_id)
    |> List.filter_map (fun (wire : wire) -> wire.value_name)
  in
  candidate_names
  @ List.map storage_base_name candidate_names
  |> List.find_map (fun name -> List.assoc_opt name ledger_cells)

let map_lookup_static_blockers circuit instruction =
  match instruction.encoder_payload with
  | None -> [ "official-irsource-map-lookup-payload-missing" ]
  | Some payload -> (
      match
        ( json_string_value "mapInputWireId" payload,
          json_string_value "keyInputWireId" payload,
          json_string_value "outputExpressionWireId" payload )
      with
      | None, _, _ -> [ "official-irsource-map-lookup-map-input-missing" ]
      | _, None, _ -> [ "official-irsource-map-lookup-key-input-missing" ]
      | _, _, None -> [ "official-irsource-map-lookup-output-missing" ]
      | Some map_wire_id, Some key_wire_id, Some output_wire_id ->
          let map_type = json_string_value "mapType" payload in
          let key_type =
            payload_type_or_wire_type payload "keyType" circuit key_wire_id
          in
          let expression_type =
            payload_type_or_wire_type payload "expressionType" circuit
              output_wire_id
          in
          let map_type_blockers =
            match map_type_parts map_type with
            | Some (declared_key_type, declared_value_type) ->
                (if Some declared_key_type = key_type then []
                 else [ "official-irsource-map-lookup-key-type-mismatch" ])
                @
                if Some declared_value_type = expression_type then []
                else [ "official-irsource-map-lookup-value-type-mismatch" ]
            | None -> [ "official-irsource-map-lookup-map-type-unsupported" ]
          in
          let map_wire_blockers =
            map_lookup_wire_blockers circuit map_wire_id
          in
          let key_width_blockers =
            match key_type with
            | None -> [ "official-irsource-map-lookup-key-type-missing" ]
            | Some typ -> (
                match field_byte_widths_for_identity_type (Some typ) with
                | Ok _ -> []
                | Error _ -> [ "official-irsource-map-lookup-key-type-unsupported" ])
          in
          let output_width_blockers =
            match expression_type with
            | None -> [ "official-irsource-map-lookup-value-type-missing" ]
            | Some typ -> (
                match field_byte_widths_for_identity_type (Some typ) with
                | Ok _ -> []
                | Error _ ->
                    [ "official-irsource-map-lookup-value-type-unsupported" ])
          in
          (* Lane M2b/E3: transcript eligibility replaces the phantom
             selected-value/commitment/membership input blockers. *)
          let transcript_eligible =
            map_lookup_transcript_eligible circuit ~map_wire_id ~key_wire_id
              ~key_type ~value_type:expression_type
          in
          unique_strings
            (map_type_blockers @ map_wire_blockers @ key_width_blockers
           @ output_width_blockers
           @ (if transcript_eligible then []
              else [ map_lookup_transcript_unbound_blocker ])))

(* Lane M2b/E3 amendment (2026-11-15, Worker 1C): evidence widths use the
   identity width path so Map<Bytes<32>, Field> lookups report
   valueFieldByteWidths [32] instead of null. field_byte_widths_for_identity_type
   is an exact superset of field_byte_widths_for_type (the only delta is
   Some "Field" -> Ok [32]), so key/value/returning width checks for all
   existing callers are preserved while Field evidence becomes exact. *)
let field_widths_json typ =
  match field_byte_widths_for_identity_type typ with
  | Ok widths -> json_int_list widths
  | Error _ -> `Null

(* Lane M2b/E3: map-lookup lowering evidence reports the REAL transcript
   wiring state (the phantom snapshot/commitment/membership/binding
   fields are retired). A transcript-bound read wires its disclosed key
   and claimed result through the transcript op program
   (dup/idx/idx/popeq — C1 read capture, ANALYSIS §2.1/2.2) with the
   key fields declared before the claimed-result fields in preimage
   order; emission-time failures (e.g. an undisclosed key that cannot
   be bound) surface in the candidate validation's blockers list, not
   here. *)
let map_lookup_lowering_evidence_json circuit =
  circuit.instructions
  |> List.filter_map (fun (instruction : instruction) ->
         match instruction.opcode with
         | Expr_map_lookup ->
             let payload = instruction.encoder_payload in
             let map_wire_id =
               Option.bind payload (json_string_value "mapInputWireId")
             in
             let key_wire_id =
               Option.bind payload (json_string_value "keyInputWireId")
             in
             let output_wire_id =
               Option.bind payload (json_string_value "outputExpressionWireId")
             in
             let map_type = Option.bind payload (json_string_value "mapType") in
             let key_type =
               match (payload, key_wire_id) with
               | Some payload, Some key_wire_id ->
                   payload_type_or_wire_type payload "keyType" circuit key_wire_id
               | _ -> None
             in
             let value_type =
               match (payload, output_wire_id) with
               | Some payload, Some output_wire_id ->
                   payload_type_or_wire_type payload "expressionType" circuit
                     output_wire_id
               | _ -> None
             in
             let declared_key_type, declared_value_type =
               match map_type_parts map_type with
               | Some (key_type, value_type) -> (Some key_type, Some value_type)
               | None -> (None, None)
             in
             let map_role =
               match map_wire_id with
               | None -> None
               | Some wire_id -> map_lookup_wire_resolved_role circuit wire_id
             in
             let key_role =
               match key_wire_id with
               | None -> None
               | Some wire_id -> wire_role circuit wire_id
             in
             let output_role =
               match output_wire_id with
               | None -> None
               | Some wire_id -> wire_role circuit wire_id
             in
             let key_disclosed =
               match key_wire_id with
               | None -> false
               | Some wire_id ->
                   map_lookup_key_wire_disclosed circuit wire_id
             in
             let map_wire_ledger_backed =
               match map_wire_id with
               | None -> false
               | Some wire_id -> (
                   match map_lookup_wire_role_resolution circuit wire_id with
                   | Map_lookup_wire_role_supported _ -> true
                   | _ -> false)
             in
             let static_blockers =
               map_lookup_static_blockers circuit instruction
             in
             let transcript_bound = static_blockers = [] in
             Some
               (`Assoc
                 [
                   ("instructionId", `String instruction.instruction_id);
                   ("operationId", opt_string_json instruction.operation_id);
                   ("expressionId", opt_string_json instruction.expression_id);
                   ("wireOpcode", `String (opcode_to_string instruction.opcode));
                   ("loweringKind", `String "map-lookup-evidence");
                   ( "loweringStatus",
                     `String
                       (if transcript_bound then "transcript-bound-map-read"
                        else "blocked-map-read-not-transcript-bound") );
                   ("transcriptBound", `Bool transcript_bound);
                   ( "transcriptBindingMechanism",
                     `String "ledger-transcript-op-program" );
                   ( "mapReadOpProgram",
                     `String "dup;idx(field);idx(key-as-value);popeq" );
                   ( "mapReadPublicInputOrder",
                     `String "key-fields-then-claimed-result-fields" );
                   ("mapReadKeyDisclosed", `Bool key_disclosed);
                   ("mapWireLedgerBacked", `Bool map_wire_ledger_backed);
                   ( "proofInputPolicy",
                     `String "transcript-op-public-inputs" );
                   ("mapInputWireId", opt_string_json map_wire_id);
                   ("mapWireRole", role_json map_role);
                   ("mapType", opt_string_json map_type);
                   ("declaredKeyType", opt_string_json declared_key_type);
                   ("declaredValueType", opt_string_json declared_value_type);
                   ("keyInputWireId", opt_string_json key_wire_id);
                   ("keyWireRole", role_json key_role);
                   ("keyType", opt_string_json key_type);
                   ("keyFieldByteWidths", field_widths_json key_type);
                   ("outputExpressionWireId", opt_string_json output_wire_id);
                   ("outputWireRole", role_json output_role);
                   ("valueType", opt_string_json value_type);
                   ("valueFieldByteWidths", field_widths_json value_type);
                   ("duplicateKeyPolicyBound", `Bool true);
                   ( "duplicateKeyPolicy",
                     `String map_lookup_duplicate_key_policy );
                   ("duplicateKeyPolicyPhase", `String "input-adapter");
                   ( "duplicateKeyPolicyStatus",
                     `String map_lookup_duplicate_key_policy_status );
                   ( "duplicateKeyPolicyFailureCode",
                     `String "official-proof-runner-replay-duplicate-map-key" );
                   ( "adapterBoundEvidence",
                     string_list_json [ "duplicate-key-rejection" ] );
                   ( "requiredEvidence",
                     string_list_json map_lookup_required_evidence );
                   ("candidateBlockers", string_list_json static_blockers);
                 ])
         | _ -> None)

let data_constr_lowering_evidence_json circuit =
  let extraction_inputs = data_constr_extraction_inputs circuit in
  circuit.instructions
  |> List.filter_map (fun (instruction : instruction) ->
         match instruction.opcode with
         | Expr_data_constr_call ->
             let payload = instruction.encoder_payload in
             let function_name =
               Option.bind payload (json_string_value "functionName")
             in
             let argument_wire_ids =
               match payload with
               | Some payload -> data_constr_payload_argument_wire_ids payload
               | None -> []
             in
             let argument_types =
               List.map (data_constr_wire_type circuit) argument_wire_ids
             in
             let output_wire_id =
               Option.bind payload (json_string_value "outputExpressionWireId")
             in
             let result_type =
               match (payload, output_wire_id) with
               | Some payload, Some output_wire_id ->
                   data_constr_result_type payload circuit output_wire_id
               | _ -> None
             in
             let result_widths =
               match function_name with
               | Some function_name -> (
                   match data_constr_result_widths function_name result_type with
                   | Ok widths -> Some widths
                   | Error _ -> None)
               | None -> None
             in
             let extraction_input =
               match output_wire_id with
               | None -> None
               | Some output_wire_id ->
                   extraction_inputs
                   |> List.find_opt
                        (fun
                          ( instruction_id,
                            _function_name,
                            extracted_output_wire_id,
                            _result_type,
                            _widths )
                        ->
                          String.equal instruction_id instruction.instruction_id
                          && String.equal extracted_output_wire_id output_wire_id)
             in
             let extraction_proof_input_bound =
               Option.is_some extraction_input
             in
             let output_role =
               match output_wire_id with
               | None -> None
               | Some wire_id -> wire_role circuit wire_id
             in
             Some
               (`Assoc
                 [
                   ("instructionId", `String instruction.instruction_id);
                   ("operationId", opt_string_json instruction.operation_id);
                   ("expressionId", opt_string_json instruction.expression_id);
                   ("wireOpcode", `String (opcode_to_string instruction.opcode));
                   ("loweringKind", `String "data-constr-extraction");
                   ( "loweringStatus",
                     `String
                       (if extraction_proof_input_bound then
                          "blocked-data-constr-semantics-not-lowered"
                        else
                          "blocked-data-constr-extraction-proof-input-not-bound")
                   );
                   ("functionName", opt_string_json function_name);
                   ("argumentInputWireIds", string_list_json argument_wire_ids);
                   ( "argumentTypes",
                     `List (List.map opt_string_json argument_types) );
                   ("outputExpressionWireId", opt_string_json output_wire_id);
                   ("outputWireRole", role_json output_role);
                   ("resultType", opt_string_json result_type);
                   ( "resultFieldByteWidths",
                     match result_widths with
                     | Some widths -> json_int_list widths
                     | None -> `Null );
                   ( "extractionProofInputBound",
                     `Bool extraction_proof_input_bound );
                   ( "extractionProofInputBindingKind",
                     if extraction_proof_input_bound then
                       `String data_constr_extraction_binding_kind
                     else `Null );
                   ( "proofInputPolicy",
                     `String
                       "private-extracted-value-awaiting-data-unpacking-semantics"
                   );
                   ("semanticFailureCode", `String data_constr_semantic_blocker);
                   ( "candidateBlockers",
                     string_list_json
                       (data_constr_static_blockers circuit instruction) );
                 ])
         | _ -> None)

let witness_private_input_lowering_json circuit =
  let private_inputs = witness_callback_return_inputs circuit in
  let assertion_boundary_wire_ids =
    branch_reject_guard_condition_wire_ids circuit
  in
  let proof_boundary =
    circuit.ledger_read_wire_ids <> [] || circuit.ledger_write_wire_ids <> []
    ||
    (Option.value circuit.return_type ~default:"[]" <> "[]"
    && circuit.return_wire_ids <> [])
    || assertion_boundary_wire_ids <> []
  in
  let boundary_output_wire_ids =
    circuit.ledger_write_wire_ids @ circuit.return_wire_ids
  in
  let witness_reaches_any_boundary boundary_wire_ids output_wire_id =
    let visited = Hashtbl.create 16 in
    let rec visit wire_id =
      if Hashtbl.mem visited wire_id then false
      else if List.mem wire_id boundary_wire_ids then true
      else (
        Hashtbl.replace visited wire_id ();
        circuit.instructions
        |> List.exists (fun instruction ->
               List.mem wire_id instruction.input_wire_ids
               && List.exists visit instruction.output_wire_ids))
    in
    visit output_wire_id
  in
  let supported_boundary_kinds output_boundary_connected
      assertion_boundary_connected =
    (if output_boundary_connected then [ "ledger-or-return-output" ] else [])
    @ if assertion_boundary_connected then [ "guard-assertion" ] else []
  in
  let lowering_status private_input_bound boundary_connected =
    if private_input_bound && proof_boundary && boundary_connected then
      "private-input-bound-proof-semantics-promoted"
    else if private_input_bound && proof_boundary then
      "private-input-bound-not-connected-to-supported-proof-boundary"
    else if private_input_bound then
      "private-input-bound-runtime-only-witness-no-proof-promotion"
    else "blocked-witness-private-input-not-bound"
  in
  let promotion_blockers private_input_bound boundary_connected =
    if private_input_bound && proof_boundary && boundary_connected then []
    else if private_input_bound && proof_boundary then
      [ "witness-private-input-not-connected-to-supported-proof-boundary" ]
    else if private_input_bound then
      [ "runtime-only-witness-circuit-not-proof-boundary" ]
    else [ "blocked-witness-private-input-not-bound" ]
  in
  circuit.instructions
  |> List.filter_map (fun (instruction : instruction) ->
         match instruction.opcode with
         | Wire_host_call ->
             let payload = instruction.encoder_payload in
             let callback_name = Option.bind payload host_call_callback_name in
             let output_wire_id =
               Option.bind payload (json_string_value "returningValueOutputWireId")
             in
             let return_type =
               match payload with
               | Some payload -> (
                   match assoc "returning" payload with
                   | Some (`Assoc fields) -> (
                       match List.assoc_opt "type" fields with
                       | Some (`String typ) -> Some typ
                       | _ -> None)
                   | _ -> None)
               | None -> None
             in
             let private_input =
               match output_wire_id with
               | None -> None
               | Some output_wire_id ->
                   private_inputs
                   |> List.find_opt
                        (fun
                          ( instruction_id,
                            _callback_name,
                            private_wire_id,
                            _return_type,
                            _widths )
                        ->
                          String.equal instruction_id instruction.instruction_id
                          && String.equal private_wire_id output_wire_id)
             in
             let private_input_bound = Option.is_some private_input in
             let output_boundary_connected =
               match output_wire_id with
               | Some output_wire_id when private_input_bound ->
                   witness_reaches_any_boundary boundary_output_wire_ids
                     output_wire_id
               | _ -> false
             in
             let assertion_boundary_connected =
               match output_wire_id with
               | Some output_wire_id when private_input_bound ->
                   witness_reaches_any_boundary assertion_boundary_wire_ids
                     output_wire_id
               | _ -> false
             in
             let boundary_connected =
               output_boundary_connected || assertion_boundary_connected
             in
             let private_return_type, private_widths =
               match private_input with
               | Some (_instruction_id, _callback_name, _wire_id, typ, widths) ->
                   (typ, Some widths)
               | None -> (return_type, None)
             in
             let output_role =
               match output_wire_id with
               | None -> None
               | Some wire_id -> wire_role circuit wire_id
             in
             Some
               (`Assoc
                 [
                   ("instructionId", `String instruction.instruction_id);
                   ("operationId", opt_string_json instruction.operation_id);
                   ("wireOpcode", `String (opcode_to_string instruction.opcode));
                   ("loweringKind", `String "witness-private-input");
                   ( "loweringStatus",
                     `String
                       (lowering_status private_input_bound boundary_connected) );
                   ("officialTextHostCallOpcodeSupported", `Bool true);
                   ( "hostCallLoweringSemantics",
                     `String
                       "host-call-return-bound-as-private-proof-input-no-irsource-host-call-op-emitted"
                   );
                   ("callbackName", opt_string_json callback_name);
                   ("returningValueOutputWireId", opt_string_json output_wire_id);
                   ("returningWireRole", role_json output_role);
                   ("returningType", opt_string_json private_return_type);
                   ( "returningFieldByteWidths",
                     match private_widths with
                     | Some widths -> json_int_list widths
                     | None -> field_widths_json private_return_type );
                   ("proofBoundaryPresent", `Bool proof_boundary);
                   ( "ledgerOrReturnProofBoundaryConnected",
                     `Bool output_boundary_connected );
                   ( "assertionProofBoundaryWireIds",
                     string_list_json assertion_boundary_wire_ids );
                   ( "assertionProofBoundaryConnected",
                     `Bool assertion_boundary_connected );
                   ("supportedProofBoundaryConnected", `Bool boundary_connected);
                   ( "supportedProofBoundaryKinds",
                     string_list_json
                       (supported_boundary_kinds output_boundary_connected
                          assertion_boundary_connected) );
                   ("privateProofInputBound", `Bool private_input_bound);
                   ( "privateProofInputBindingKind",
                     if private_input_bound then
                       `String "witness-callback-return-private-input"
                     else `Null );
                   ("publicInputDeclared", `Bool false);
                   ("publicInputDeclarationPolicy", `String "private-witness");
                   ( "officialPromotionBlockedBy",
                     string_list_json
                       (promotion_blockers private_input_bound boundary_connected) );
                 ])
         | _ -> None)

(* Lane S: transcript-binding query model.

   Proof-server 8.0.3 binds a preimage to a circuit iff (zkir/src/ir_vm.rs
   [preprocess]): (1) [num_inputs] equals the input-leg field count;
   (2) [public_input] ops consume popeq results in query order;
   (3) [private_input] ops consume witness outputs in call order;
   (4) [declare_pub_input]/[pi_skip] reconstruct and verify every query
   program field; (5) all three transcript vectors are exactly consumed;
   (6) [output] ops reproduce the output leg for the communications
   commitment (ledger/src/construct.rs [communication_commitment]).

   The walk below mirrors Lane R's encounter rule at query granularity:
   one query per reference-to-ledger pull per operation closure (fresh
   per encounter, matching compactc's per-use-site queries); a shared
   reference pulled twice within one closure fails closed, exactly like
   Lane R's [exec-ir-shared-ledger-use]. *)
type transcript_query =
  | Q_read of {
      ref_instruction : instruction;
      ledger_wire_id : string;
      output_wire_id : string;
      cell : int;
      typ : string option;
    }
  (* Lane M2b/E3: map read from a map-lookup expression row. [cell] is
     the ledger cell of the (reference-aliased, possibly versioned) map
     wire; the disclosed key rides the second Idx path as a Value and
     the claimed result binds as public-input result vars. *)
  | Q_map_read of {
      ref_instruction : instruction;
      map_wire_id : string;
      key_wire_id : string;
      key_type : string option;
      output_wire_id : string;
      value_type : string option;
      cell : int;
    }
  | Q_write of {
      assign_instruction : instruction;
      ledger_wire_id : string;
      cell : int;
      value_wire_id : string;
      typ : string option;
      (* Lane S: branch-selected writes lower as one synthetic query per
         selected target, positioned at the branch. [Some branch] marks a
         synthetic query (value vars come from the merged target-wire
         binding at epilogue time); [None] is a plain sequential write
         (value vars recorded at assign-lowering time). *)
      selected_branch : instruction option;
    }
  (* Lane M2b/E3: map insert from a map-insert op row. Key/value fields
     are declared as public inputs through the transcript push ops and
     the state write-back rides the ins/ins pair (C1 insert capture). *)
  | Q_map_insert of {
      insert_instruction : instruction;
      map_wire_id : string;
      key_wire_id : string;
      value_wire_id : string;
      key_type : string option;
      value_type : string option;
      read_modify : bool;
      read_modify_operator : string option;
      cell : int;
    }
  | Q_witness of {
      host_instruction : instruction;
      wire_id : string;
      typ : string option;
    }

let ledger_cell_of_wire circuit ledger_cells wire_id =
  match wire_by_id_tables (dependency_tables circuit) wire_id with
  | None -> None
  | Some wire -> (
      match wire.value_name with
      | None -> None
      | Some name -> List.assoc_opt name ledger_cells)

let wire_type_opt circuit wire_id =
  match wire_by_id_tables (dependency_tables circuit) wire_id with
  | None -> None
  | Some wire -> wire.typ

(* Lane S: branch-selected write detection for the transcript walk. This must
   agree exactly with [lower_branch_ledger_write_instruction]: it calls the
   merge's own arm parser and pairing, requires the disclosed-ledger gate on
   every pair, and honors the merge's cross-target decline. Any ledger-armed
   branch that fails one of these fails closed — the merge will decline it,
   its arms lower as plain assigns while the plain scan skips them, so an
   unblocked walk would silently drop writes. *)
type branch_selected_write_scan =
  | Branch_selected_no_ledger_effect
  | Branch_selected_targets of string list
  | Branch_selected_blocker of string

let branch_arm_ledger_targets circuit operation_ids =
  operation_ids
  |> List.filter_map (fun operation_id ->
      match instruction_by_id circuit.instructions operation_id with
      | None -> None
      | Some arm -> (
          match branch_assignment_arm arm with
          | Some parsed
            when List.mem parsed.branch_assignment_output_wire_id
                   circuit.ledger_write_wire_ids ->
              Some parsed.branch_assignment_output_wire_id
          | _ -> None))

let scan_branch_selected_writes circuit branch_instruction =
  match (branch_instruction.opcode, branch_instruction.encoder_payload) with
  | Wire_branch, Some payload -> (
      let branch_id = branch_instruction.instruction_id in
      let then_ids = assoc_string_list "thenOperationIds" payload in
      let else_ids = assoc_string_list "elseOperationIds" payload in
      let ledger_armed =
        branch_arm_ledger_targets circuit then_ids
        @ branch_arm_ledger_targets circuit else_ids
        <> []
      in
      match
        ( branch_assignment_arms_and_display_noops_for_operation_ids circuit
            then_ids,
          branch_assignment_arms_and_display_noops_for_operation_ids circuit
            else_ids )
      with
      | Some (then_arms, _), Some (else_arms, _) -> (
          match branch_assignment_pairs then_arms else_arms with
          | Some pairs
            when List.for_all
                   (branch_assignment_pair_is_disclosed_ledger_write circuit)
                   pairs ->
              if branch_working_branch_has_cross_target_source circuit payload
              then
                Branch_selected_blocker
                  ("official-irsource-branch-cross-target-unlowered:" ^ branch_id)
              else
                Branch_selected_targets
                  (List.map
                     (fun pair ->
                       pair.branch_assignment_then_arm
                         .branch_assignment_output_wire_id)
                     pairs)
          | Some pairs ->
              let targets_ledger =
                List.exists
                  (fun pair ->
                    List.mem
                      pair.branch_assignment_then_arm
                        .branch_assignment_output_wire_id
                      circuit.ledger_write_wire_ids)
                  pairs
              in
              if targets_ledger then
                Branch_selected_blocker
                  ("official-irsource-branch-unmerged-ledger-write:" ^ branch_id)
              else Branch_selected_no_ledger_effect
          | None ->
              if ledger_armed then
                Branch_selected_blocker
                  ("official-irsource-branch-partial-targets:" ^ branch_id)
              else Branch_selected_no_ledger_effect)
      | _ ->
          let missing_arm =
            List.exists
              (fun operation_id ->
                Option.is_none
                  (instruction_by_id circuit.instructions operation_id))
              (then_ids @ else_ids)
          in
          if missing_arm then
            Branch_selected_blocker
              ("official-irsource-branch-arm-unresolved:" ^ branch_id)
          else if ledger_armed then
            Branch_selected_blocker
              ("official-irsource-branch-partial-targets:" ^ branch_id)
          else Branch_selected_no_ledger_effect)
  | _ -> Branch_selected_no_ledger_effect

let collect_transcript_queries circuit ledger_cells =
  let position = Hashtbl.create 32 in
  List.iteri
    (fun index (instruction : instruction) ->
      Hashtbl.replace position instruction.instruction_id index)
    circuit.instructions;
  let position_of (instruction : instruction) =
    Hashtbl.find_opt position instruction.instruction_id
    |> Option.value ~default:Int.max_int
  in
  let producers_of wire_id = wire_producers circuit wire_id in
  (* Expression closure of an operation's inputs, in instruction order. *)
  let closure_of input_wire_ids =
    let seen = Hashtbl.create 16 in
    let collected = ref [] in
    let rec visit wire_id =
      if not (Hashtbl.mem seen wire_id) then (
        Hashtbl.replace seen wire_id ();
        List.iter
          (fun producer ->
            if expression_instruction producer then (
              collected := producer :: !collected;
              List.iter visit producer.input_wire_ids))
          (producers_of wire_id))
    in
    List.iter visit input_wire_ids;
    List.stable_sort
      (fun a b -> compare (position_of a) (position_of b))
      !collected
  in
  let queries = ref [] in
  let unresolved_cells = ref 0 in
  let pull query = queries := query :: !queries in
  let reference_pull instruction =
    match instruction.encoder_payload with
    | None -> None
    | Some payload -> (
        let source_wire_id =
          match json_string_value "sourceValueWireId" payload with
          | Some id -> Some id
          | None -> List.nth_opt instruction.input_wire_ids 0
        in
        let output_wire_id =
          match json_string_value "outputExpressionWireId" payload with
          | Some id -> Some id
          | None -> List.nth_opt instruction.output_wire_ids 0
        in
        match (source_wire_id, output_wire_id) with
        | Some source_wire_id, Some output_wire_id -> (
            match wire_by_id_tables (dependency_tables circuit) source_wire_id with
            (* Lane M2b/E3: map-shaped ledger wires are NOT scalar reads;
               they feed map-lookup/map-insert rows, which pull their own
               transcript queries (map_lookup_pull / map_insert_pull). *)
            | Some wire
              when wire.role = Some Ledger && not (map_shaped_type wire.typ)
              -> (
                match ledger_cell_of_wire circuit ledger_cells source_wire_id with
                | Some cell ->
                    Some
                      (Q_read
                         {
                           ref_instruction = instruction;
                           ledger_wire_id = source_wire_id;
                           output_wire_id;
                           cell;
                           typ = wire.typ;
                         })
                | None ->
                    incr unresolved_cells;
                    None)
            | _ -> None)
        | _ -> None)
  in
  let assign_pull instruction =
    match instruction.encoder_payload with
    | None -> None
    | Some payload -> (
        match
          ( json_string_value "sourceExpressionInputWireId" payload,
            json_string_value "targetValueOutputWireId" payload )
        with
        | Some value_wire_id, Some output_wire_id
          when List.mem output_wire_id circuit.ledger_write_wire_ids
               && not (instruction_is_branch_arm circuit instruction) -> (
            match ledger_cell_of_wire circuit ledger_cells output_wire_id with
            | Some cell ->
                Some
                  (Q_write
                     {
                       assign_instruction = instruction;
                       ledger_wire_id = output_wire_id;
                       cell;
                       value_wire_id;
                       typ = wire_type_opt circuit output_wire_id;
                       selected_branch = None;
                     })
            | None ->
                incr unresolved_cells;
                None)
        | _ -> None)
  in
  let host_pull instruction =
    match instruction.encoder_payload with
    | None -> None
    | Some payload -> (
        match json_string_value "returningValueOutputWireId" payload with
        | Some wire_id
          when List.mem wire_id circuit.witness_callback_return_wire_ids ->
            Some
              (Q_witness
                 {
                   host_instruction = instruction;
                   wire_id;
                   typ = wire_type_opt circuit wire_id;
                 })
        | _ -> None)
  in
  (* Lane M2b/E3: map-read query from a map-lookup expression row. The
     map wire must be ledger-backed (role resolution over equivalent
     reference wires) and resolve to a ledger cell; key/value widths and
     key disclosure are enforced at emission (prologue) and lowering. *)
  let map_lookup_pull instruction =
    match (instruction.opcode, instruction.encoder_payload) with
    | Expr_map_lookup, Some payload -> (
        match
          ( json_string_value "mapInputWireId" payload,
            json_string_value "keyInputWireId" payload,
            json_string_value "outputExpressionWireId" payload )
        with
        | Some map_wire_id, Some key_wire_id, Some output_wire_id -> (
            match map_lookup_wire_role_resolution circuit map_wire_id with
            | Map_lookup_wire_role_supported _ -> (
                match
                  ledger_cell_of_map_wire circuit ledger_cells map_wire_id
                with
                | None ->
                    incr unresolved_cells;
                    None
                | Some cell ->
                    Some
                      (Q_map_read
                         {
                           ref_instruction = instruction;
                           map_wire_id;
                           key_wire_id;
                           key_type =
                             payload_type_or_wire_type payload "keyType"
                               circuit key_wire_id;
                           output_wire_id;
                           value_type =
                             payload_type_or_wire_type payload "expressionType"
                               circuit output_wire_id;
                           cell;
                         }))
            | _ -> None)
        | _ -> None)
    | _ -> None
  in
  (* Lane M2b/E3: map-insert query from a map-insert op row. Requires a
     disclosed insert (the gather side must fix key and value at query
     time) and a ledger-write-backed map wire; undisclosed or
     read-modify-write shapes keep their legacy fail-closed blockers in
     map_insert_supported_shape_blockers. *)
  let map_insert_pull instruction =
    match (instruction.opcode, instruction.encoder_payload) with
    | Wire_map_insert, Some payload -> (
        match
          ( json_string_value "mapName" payload,
            json_bool_value "disclosure" payload )
        with
        | Some map_name, Some true -> (
            match
              ( json_string_value "keyExpressionInputWireId" payload,
                json_string_value "valueExpressionInputWireId" payload,
                map_insert_map_wire_id circuit instruction map_name )
            with
            | ( Some key_wire_id,
                Some value_wire_id,
                Some map_wire_id )
              when map_insert_map_wire_ledger_write circuit map_wire_id -> (
                match
                  ledger_cell_of_map_wire circuit ledger_cells map_wire_id
                with
                | None ->
                    incr unresolved_cells;
                    None
                | Some cell ->
                    let key_type, value_type =
                      map_insert_declared_types circuit instruction payload
                        ~map_name ~key_wire_id ~value_wire_id
                    in
                    Some
                      (Q_map_insert
                         {
                           insert_instruction = instruction;
                           map_wire_id;
                           key_wire_id;
                           value_wire_id;
                           key_type;
                           value_type;
                          read_modify =
                            Option.value
                              (json_bool_value "mapReadModifyWrite" payload)
                              ~default:false;
                          read_modify_operator =
                            json_string_value "mapReadModifyOperator" payload;
                           cell;
                         }))
            | _ -> None)
        | _ -> None)
    | _ -> None
  in
  let order_ok = ref true in
  let shared_ok = ref true in
  let seen_write = ref false in
  (* M4 C1 precise (astra FINAL): most-recent write wins. A cumulative
     inserted set also admits insertA;insertB;readA and
     insertA;scalarwrite;readA, whose gather op order the epilogue cannot
     reproduce (it emits deferred reads in query order, after their write).
     A scalar ledger read may follow only a scalar write to that same cell;
     a map read may follow only an insert to that same cell. Every other
     read-after-write, including a cross-cell or interleaved read, still
     refuses with query-order-interleaved. *)
  let last_write :
      [ `None | `Scalar of int * bool | `Map of int ] ref = ref `None
    in
  let branch_blockers = ref [] in
  let synth_targets = Hashtbl.create 8 in
  let plain_targets = Hashtbl.create 8 in
  let is_operation instruction = not (expression_instruction instruction) in
  List.iter
    (fun (instruction : instruction) ->
      if is_operation instruction then (
        let pulled_in_closure = Hashtbl.create 8 in
        let pull_reference ref_instruction =
          match reference_pull ref_instruction with
          | Some query ->
              let read_after_write_ok =
                match query, !last_write with
                | Q_read { cell; output_wire_id; typ; _ },
                  `Scalar (written_cell, eligible_write) ->
                    let direct_u64_return =
                      match instruction.opcode, instruction.encoder_payload with
                      | Wire_return, Some payload ->
                          let return_type = json_string_value "returnType" payload in
                          let return_wire = json_string_value "returnExpressionInputWireId" payload in
                          return_type = Some "Uint<64>"
                          && return_wire = Some output_wire_id
                          && circuit.return_wire_ids = [ output_wire_id ]
                      | _ -> false
                    in
                    cell = written_cell && eligible_write
                    && typ = Some "Uint<64>" && direct_u64_return
                | _ -> false
              in
              if !seen_write && not read_after_write_ok then
                order_ok := false;
              if Hashtbl.mem pulled_in_closure ref_instruction.instruction_id
              then shared_ok := false
              else (
                Hashtbl.replace pulled_in_closure ref_instruction.instruction_id
                  ();
                pull query)
          | None -> (
              (* Lane M2b/E3: map lookups ride the same closure walk as
                 scalar reads. Read programs emit in the prologue and
                 write programs in the epilogue, so map reads obey the
                 same reads-before-writes discipline (a read pulled after
                 any write would emit misordered vs gather op order).
                 Same-cell map read-your-write remains limited to a
                 disclosed insert of that same map cell. Scalar
                 read-your-write is handled above and is cell-specific. *)
              match map_lookup_pull ref_instruction with
              | None -> ()
              | Some query ->
                  let read_after_unwritten_cell =
                    match query with
                    | Q_map_read { cell; _ } -> (
                        match !last_write with
                        | `Map written_cell when written_cell = cell -> false
                        | _ -> !seen_write)
                    | _ -> !seen_write
                  in
                  if read_after_unwritten_cell then order_ok := false;
                  if
                    Hashtbl.mem pulled_in_closure ref_instruction.instruction_id
                  then shared_ok := false
                  else (
                    Hashtbl.replace pulled_in_closure
                      ref_instruction.instruction_id ();
                    pull query))
        in
        List.iter pull_reference (closure_of instruction.input_wire_ids);
        (match instruction.opcode with
        | Wire_assign -> (
            match assign_pull instruction with
            | None -> ()
            | Some
                (Q_write
                  { ledger_wire_id = target; cell; typ; selected_branch; _ }
                as query) ->
                (* Lane S: a plain write sharing a target with a
                   branch-selected write reads stale-or-final memory in
                   one of the two declares — fail closed. *)
                if Hashtbl.mem synth_targets target then
                  branch_blockers :=
                    ("official-irsource-branch-selected-mixed-plain:"
                   ^ instruction.instruction_id ^ ":" ^ target)
                    :: !branch_blockers
                else (
                  Hashtbl.replace plain_targets target ();
                  seen_write := true;
                  last_write :=
                    `Scalar
                      ( cell,
                        selected_branch = None && typ = Some "Uint<64>" );
                  pull query)
            | Some query -> pull query)
        | Wire_host_call -> (
            match host_pull instruction with
            | None -> ()
            | Some query -> pull query)
        | Wire_branch -> (
            (* Lane S: one synthetic write query per selected target,
               positioned at the branch (program order for the declare
               walk). The epilogue reads the merged target-wire binding. *)
            match scan_branch_selected_writes circuit instruction with
            | Branch_selected_no_ledger_effect -> ()
            | Branch_selected_blocker blocker ->
                branch_blockers := blocker :: !branch_blockers
            | Branch_selected_targets targets ->
                List.iter
                  (fun target ->
                    if Hashtbl.mem synth_targets target then
                      branch_blockers :=
                        ("official-irsource-branch-selected-retargeted:"
                       ^ instruction.instruction_id ^ ":" ^ target)
                        :: !branch_blockers
                    else if Hashtbl.mem plain_targets target then
                      branch_blockers :=
                        ("official-irsource-branch-selected-mixed-plain:"
                       ^ instruction.instruction_id ^ ":" ^ target)
                        :: !branch_blockers
                    else (
                      match ledger_cell_of_wire circuit ledger_cells target with
                      | None -> incr unresolved_cells
                      | Some cell ->
                          Hashtbl.replace synth_targets target ();
                          seen_write := true;
                          last_write := `Scalar (cell, false);
                          pull
                            (Q_write
                               {
                                 assign_instruction = instruction;
                                 ledger_wire_id = target;
                                 cell;
                                 value_wire_id = target;
                                 typ = wire_type_opt circuit target;
                                 selected_branch = Some instruction;
                               })))
                          targets)
        | Wire_map_insert -> (
            (* Lane M2b/E3: map inserts are transcript writes — the
               push/push/ins/ins program emits in the epilogue, so they
               set the same seen_write order flag as scalar writes.
               M4 C1 precise: record this insert as the most-recent
               write, so only a present-read of this same cell with no
               later write between classifies as read-your-write. *)
            match map_insert_pull instruction with
            | None -> ()
            | Some query ->
                (match query with
                | Q_map_insert { cell; _ } -> last_write := `Map cell
                | _ -> ());
                seen_write := true;
                pull query)
        | _ -> ())))
    circuit.instructions;
  ( List.rev !queries,
    !order_ok,
    !shared_ok,
    !unresolved_cells,
    List.rev !branch_blockers )

(* Bind a read-modify-write result to the selected old map value and key. *)
let map_read_modify_binding_blockers circuit queries =
  let assigned_source wire_id =
    match first_producer_for_wire circuit wire_id with
    | Some { opcode = Wire_assign; encoder_payload = Some payload; _ } ->
        json_string_value "sourceExpressionInputWireId" payload
    | Some ({ opcode = Expr_reference; _ } as instruction) ->
        Option.bind (reference_source_and_output instruction) fst
    | _ -> None
  in
  let rec same_expression_wire seen left right =
    if left = right then true
    else if List.mem left seen then false
    else
      match assigned_source left with
      | Some source -> same_expression_wire (left :: seen) source right
      | None ->
          (match assigned_source right with
          | Some source -> same_expression_wire (right :: seen) left source
          | None -> false)
  in
  let rec expression_producer seen wire_id =
    if List.mem wire_id seen then None
    else
      match first_producer_for_wire circuit wire_id with
      | Some ({ opcode = Wire_assign; encoder_payload = Some payload; _ }) ->
          Option.bind (json_string_value "sourceExpressionInputWireId" payload)
            (expression_producer (wire_id :: seen))
      | Some ({ opcode = Expr_reference; _ } as instruction) ->
          Option.bind (reference_source_and_output instruction)
            (fun (source, _output) ->
              Option.bind source (expression_producer (wire_id :: seen)))
      | producer -> producer
  in
  let same_wire left right =
    left = right
    || List.mem right (equivalent_reference_wire_ids circuit left)
    || List.mem left (equivalent_reference_wire_ids circuit right)
    || same_expression_wire [] left right
  in
  let map_queries = List.filter (function Q_witness _ -> false | _ -> true) queries in
  let read_at index =
    match List.nth_opt map_queries index with
    | Some (Q_map_read read) ->
        Some (read.cell, read.key_wire_id, read.output_wire_id, read.value_type)
    | _ -> None
  in
  let transfer_sequence_is_bound () =
    match map_queries with
    | [ Q_map_read source_old; Q_map_read target_old;
        Q_map_insert source_write; Q_map_insert target_write;
        Q_map_read target_fresh ] ->
        let read_matches read write =
          match read, write with
          | Q_map_read read, Q_map_insert write ->
              read.cell = write.cell
              && same_wire read.key_wire_id write.key_wire_id
              && read.key_type = Some "Bytes<32>"
              && read.value_type = Some "Uint<64>"
              && write.key_type = Some "Bytes<32>"
              && write.value_type = Some "Uint<64>"
          | _ -> false
        in
        let arithmetic_rhs write old_output_wire expected =
          match write with
          | Q_map_insert write -> (match expression_producer [] write.value_wire_id with
          | Some ({ opcode = Expr_binary_op; encoder_payload = Some payload; _ } as producer) ->
              let op =
                Option.value (json_string_value "operatorKind" payload)
                  ~default:(Option.value (json_string_value "operator" payload) ~default:"")
                |> uint_arithmetic_operator_canonical
                |> Option.value ~default:""
              in
              let left = json_string_value "leftInputWireId" payload in
              let right = json_string_value "rightInputWireId" payload in
              let arithmetic_before_writes =
                let position id =
                  let rec loop i = function
                    | [] -> max_int
                    | (instruction : instruction) :: rest ->
                        if instruction.instruction_id = id then i else loop (i + 1) rest
                  in loop 0 circuit.instructions
                in
                position producer.instruction_id < position source_write.insert_instruction.instruction_id
                && position producer.instruction_id < position target_write.insert_instruction.instruction_id
              in
              if op = expected
                 && Option.fold ~none:false ~some:(same_wire old_output_wire) left
                 && arithmetic_before_writes
              then right else None
          | Some _ -> None
          | _ -> None)
          | _ -> None
        in
        let key_cell_shape =
          (source_old.cell = target_old.cell
           && not (same_wire source_old.key_wire_id target_old.key_wire_id))
          || (source_old.cell = 0 && target_old.cell = 1
              && same_wire source_old.key_wire_id target_old.key_wire_id)
        in
        let checks = [
          key_cell_shape;
          source_old.key_type = Some "Bytes<32>" && target_old.key_type = Some "Bytes<32>";
          source_old.value_type = Some "Uint<64>" && target_old.value_type = Some "Uint<64>";
          read_matches (Q_map_read source_old) (Q_map_insert source_write);
          read_matches (Q_map_read target_old) (Q_map_insert target_write);
          target_fresh.cell = target_write.cell && same_wire target_fresh.key_wire_id target_write.key_wire_id;
          target_fresh.key_type = Some "Bytes<32>" && target_fresh.value_type = Some "Uint<64>";
          source_write.read_modify && source_write.read_modify_operator = Some "-";
          target_write.read_modify && target_write.read_modify_operator = Some "+";
          (match arithmetic_rhs (Q_map_insert source_write) source_old.output_wire_id "subtract",
                 arithmetic_rhs (Q_map_insert target_write) target_old.output_wire_id "add" with
           | Some source_delta, Some target_delta -> same_wire source_delta target_delta
           | _ -> false)
        ] in
        List.for_all Fun.id checks
    | _ -> false
  in
  let transfer_bound = transfer_sequence_is_bound () in
  map_queries
  |> List.mapi (fun index query -> (index, query))
  |> List.filter_map (fun (index, query) ->
         match query with
         | Q_map_insert
             ({ read_modify = true; read_modify_operator = Some operator; _ } as write)
           ->
             let expected_op = if operator = "+" then "add" else "subtract" in
             let arithmetic_binds_old =
               match first_producer_for_wire circuit write.value_wire_id with
               | Some { opcode = Expr_binary_op; encoder_payload = Some payload; _ } ->
                   let source_op =
                     Option.value (json_string_value "operatorKind" payload)
                       ~default:(Option.value
                         (json_string_value "operator" payload) ~default:"")
                     |> uint_arithmetic_operator_canonical
                     |> Option.value ~default:""
                   in
                   let left = json_string_value "leftInputWireId" payload in
                   let read_is_left_operand
                       (_cell, _key, output_wire, _value_type) =
                     Option.fold ~none:false ~some:(same_wire output_wire) left
                   in
                   source_op = expected_op
                   && Option.fold ~none:false ~some:read_is_left_operand
                        (read_at (index - 1))
               | _ -> false
             in
             let ordered_binding =
               match (read_at (index - 1), read_at (index + 1)) with
               | Some (old_cell, old_key, _old_value, old_type),
                 Some (result_cell, result_key, _result_value, _result_type) ->
                   old_cell = write.cell
                   && result_cell = write.cell
                   && same_wire old_key write.key_wire_id
                   && same_wire result_key write.key_wire_id
                   && old_type = Some "Uint<64>"
                   && write.value_type = Some "Uint<64>"
                   && write.key_type = Some "Bytes<32>"
                   && arithmetic_binds_old
               | _ -> false
             in
             if ordered_binding || transfer_bound then None
             else Some "official-irsource-map-read-modify-old-value-binding-unproven"
         | _ -> None)
  |> unique_strings

(* Lane S: proof-input widths are byte widths per field chunk
   (e.g. Bytes<64> -> [2; 31; 31]); the field count is the list length
   and the alignment length is the sum. Must mirror
   ValueReprAlignedValue field encoding (31-byte LE chunks, reversed). *)
let transcript_field_count widths = List.length widths

let transcript_alignment_length widths = List.fold_left ( + ) 0 widths

let hex_of_small_int value = Printf.sprintf "%02X" value

(* Lane S: declare one transcript op: opcode immediate plus already-bound
   value vars, then verify exactly those fields. Follows compactc's
   per-op pi_skip grouping (the proven shape). *)
let emit_transcript_op ctx ~guard ~opcode value_vars =
  let opcode_var = emit_load_imm ctx (hex_of_small_int opcode) in
  emit_declare_pub_input ctx opcode_var;
  List.iter (emit_declare_pub_input ctx) value_vars;
  emit_pi_skip ctx guard (1 + List.length value_vars)

let emit_transcript_imm ctx hex = emit_load_imm ctx hex

(* Lane S: transcript query widths. Field-typed cells encode per upstream
   transient-crypto fab.rs: AlignmentAtom::Field has field_len 1 and bin_len
   FR_BYTES (32), and its field_repr is a single Fr (value_atom_as_field);
   the query program declares one value var with byte_length 32. All other
   types use the standard widths. *)
let transcript_query_widths typ =
  match typ with
  | Some "Field" -> Ok [ 32 ]
  | _ -> field_byte_widths_for_type typ

(* Lane B amendment: vector-typed ledger/witness wires carry their length
   in the wire record (occurs), not in the (length-less) type string.
   On scalar-path failure, consult the record exactly as the proof-input
   planner does; keep the scalar reason on any failure, so scalar
   queries and occurs-absent wires observe byte-identical behavior.
   Only previously-blockered vector queries can newly succeed. *)
let transcript_query_widths_for_wire circuit wire_id typ =
  match transcript_query_widths typ with
  | Ok _ as ok -> ok
  | Error scalar_reason -> (
      match vector_element_type typ with
      | None -> Error scalar_reason
      | Some _ -> (
          match wire_by_id_tables (dependency_tables circuit) wire_id with
          | None -> Error scalar_reason
          | Some wire -> (
              match wire_vector_field_byte_widths wire with
              | Ok _ as ok -> ok
              | Error _ -> Error scalar_reason)))

(* Lane S: dup/idx/popeq program for one ledger read. Result vars hold the
   popeq result fields in field order. Encodings per onchain-vm ops.rs
   [Op::field_repr] + transient-crypto fab.rs [AlignedValue::field_repr]:
   dup -> [0x30]; idx(path=[cell]) -> [0x50, 1, 1, cell];
   popeq(u8 result tag) -> [0x0c, 1, N, result...] for a Bytes<N> result. *)
let emit_transcript_read_block ctx ~guard ~cell ~byte_length result_vars =
  emit_transcript_op ctx ~guard ~opcode:0x30 [];
  let cell_var = emit_transcript_imm ctx (hex_of_small_int cell) in
  let one_a = emit_transcript_imm ctx "01" in
  let one_b = emit_transcript_imm ctx "01" in
  emit_transcript_op ctx ~guard ~opcode:0x50 [ one_a; one_b; cell_var ];
  let one_c = emit_transcript_imm ctx "01" in
  let len_var = emit_transcript_imm ctx (hex_of_small_int byte_length) in
  emit_transcript_op ctx ~guard ~opcode:0x0C (one_c :: len_var :: result_vars)

(* Lane S: push/push/ins program for one ledger write. Value vars hold the
   written value fields in field order. push -> [0x10|0x11, Cell=1,
   atoms=1, len, fields...]; ins -> [0x91]. *)
let emit_transcript_write_block ctx ~guard ~cell ~byte_length value_vars =
  let cell_var = emit_transcript_imm ctx (hex_of_small_int cell) in
  let one_a = emit_transcript_imm ctx "01" in
  let one_b = emit_transcript_imm ctx "01" in
  let one_c = emit_transcript_imm ctx "01" in
  emit_transcript_op ctx ~guard ~opcode:0x10 [ one_a; one_b; one_c; cell_var ];
  let one_d = emit_transcript_imm ctx "01" in
  let one_e = emit_transcript_imm ctx "01" in
  let len_var = emit_transcript_imm ctx (hex_of_small_int byte_length) in
  emit_transcript_op ctx ~guard ~opcode:0x11
    (one_d :: one_e :: len_var :: value_vars);
  emit_transcript_op ctx ~guard ~opcode:0x91 []

(* Lane M2b/E3: dup/idx/idx/popeq program for one map read (C1 read
   capture, ANALYSIS §2.1/2.2). The KEY enters the second Idx path as a
   Value (a disclosed key is fixed at gather time), so its field vars
   ride that op's value vars; the popeq claims the result fields. Field
   encodings per onchain-vm ops.rs [Op::field_repr]:
   dup -> [0x30]; idx(path=[Value(v)]) -> [0x50, 1, byteLen(v),
   fields(v)...]; popeq(u8 result) -> [0x0c, 1, byteLen(result),
   result...]. Public inputs enter the preimage in op order: key fields
   (second idx) then claimed-result fields (popeq). *)
let emit_transcript_map_read_block ctx ~guard ~cell ~key_byte_length
    ~value_byte_length key_vars result_vars =
  emit_transcript_op ctx ~guard ~opcode:0x30 [];
  let cell_var = emit_transcript_imm ctx (hex_of_small_int cell) in
  let one_a = emit_transcript_imm ctx "01" in
  let one_b = emit_transcript_imm ctx "01" in
  emit_transcript_op ctx ~guard ~opcode:0x50 [ one_a; one_b; cell_var ];
  let one_c = emit_transcript_imm ctx "01" in
  let key_len_var =
    emit_transcript_imm ctx (hex_of_small_int key_byte_length)
  in
  emit_transcript_op ctx ~guard ~opcode:0x50 (one_c :: key_len_var :: key_vars);
  let one_d = emit_transcript_imm ctx "01" in
  let value_len_var =
    emit_transcript_imm ctx (hex_of_small_int value_byte_length)
  in
  emit_transcript_op ctx ~guard ~opcode:0x0C
    (one_d :: value_len_var :: result_vars)

(* Lane M2b/E3: idx(pushPath)/push/push/ins/ins program for one map
   insert (C1 insert capture, ANALYSIS §2.1): idx{pushPath} -> [0x70, 1,
   1, cell]; push{storage:false} (key) -> [0x10, 1, 1, byteLen(key),
   key fields...]; push{storage:true} (value) -> [0x11, 1, 1,
   byteLen(value), value fields...]; ins -> [0x91]; ins{cached} ->
   [0xa1]. Key and value fields are declared as public inputs. *)
let emit_transcript_map_insert_block ctx ~guard ~cell ~key_byte_length
    ~value_byte_length key_vars value_vars =
  let cell_var = emit_transcript_imm ctx (hex_of_small_int cell) in
  let one_a = emit_transcript_imm ctx "01" in
  let one_b = emit_transcript_imm ctx "01" in
  emit_transcript_op ctx ~guard ~opcode:0x70 [ one_a; one_b; cell_var ];
  let one_c = emit_transcript_imm ctx "01" in
  let one_d = emit_transcript_imm ctx "01" in
  let key_len_var =
    emit_transcript_imm ctx (hex_of_small_int key_byte_length)
  in
  emit_transcript_op ctx ~guard ~opcode:0x10
    (one_c :: one_d :: key_len_var :: key_vars);
  let one_e = emit_transcript_imm ctx "01" in
  let one_f = emit_transcript_imm ctx "01" in
  let value_len_var =
    emit_transcript_imm ctx (hex_of_small_int value_byte_length)
  in
  emit_transcript_op ctx ~guard ~opcode:0x11
    (one_e :: one_f :: value_len_var :: value_vars);
  emit_transcript_op ctx ~guard ~opcode:0x91 [];
  emit_transcript_op ctx ~guard ~opcode:0xA1 []

(* Lane M2b/E3: memory backing for a transcript value wire. A disclosed
   map key aliases the public-input wire through Expr_reference rows;
   at prologue time the alias itself is not yet lowered, so fall back
   to an equivalent reference wire's binding (the input leg). *)
let transcript_bound_memory ctx circuit wire_id =
  match wire_memory ctx wire_id with
  | Ok indices -> Ok indices
  | Error _ -> (
      match
        equivalent_reference_wire_ids circuit wire_id
        |> List.find_map (fun candidate ->
               match wire_memory ctx candidate with
               | Ok indices -> Some indices
               | Error _ -> None)
      with
      | Some indices -> Ok indices
      | None -> Error "official-irsource-map-transcript-value-unbound")

(* Read-your-write transcript reads, keyed by their reference instruction
   id. A scalar or map read whose cell was written by the MOST RECENT
   write in query order — a write of that same cell
   with no later Q_write or other-cell Q_map_insert between — must emit
   its read program AFTER the insert program to match gather op order:
   the prologue binds it (public-input result vars, constraints, wire
   memory; lowering requires the output bound) but defers block emission
   to the epilogue, which walks queries in order. Non-deferred reads
   emit in the prologue exactly as before. This is the same
   most-recent-write classification as the walk's last_write rule; both
   derive from query order over write kind/cell, so they always agree.
   A cumulative inserted set would wrongly defer insertA;insertB;readA
   and insertA;scalarwrite;readA — both stay refused, never deferred. *)
let deferred_transcript_read_ids queries =
  let last_write : [ `None | `Scalar of int | `Map of int ] ref = ref `None in
  let deferred = Hashtbl.create 8 in
  List.iter
    (function
      | Q_map_insert { cell; _ } -> last_write := `Map cell
      | Q_write { cell; _ } -> last_write := `Scalar cell
      | Q_read { ref_instruction; cell; _ } -> (
          match !last_write with
          | `Scalar written_cell when written_cell = cell ->
              Hashtbl.replace deferred ref_instruction.instruction_id ()
          | _ -> ())
      | Q_map_read { ref_instruction; cell; _ } -> (
          match !last_write with
          | `Map written_cell when written_cell = cell ->
              Hashtbl.replace deferred ref_instruction.instruction_id ()
          | _ -> ())
      | _ -> ())
    queries;
  deferred

(* Per-occurrence deferred-read binding is not implemented. The plan can
   intern identical reads to one instruction/output wire, so a repeated
   read after the write would make both queries consume the final binding.
   Refuse repeated deferred instruction/output-wire occurrences until
   per-occurrence binding is implemented. *)
let repeated_deferred_read_blockers queries =
  let deferred = deferred_transcript_read_ids queries in
  if Hashtbl.length deferred = 0 then []
  else
    let has_deferred_map_read =
      List.exists (function
        | Q_map_read { ref_instruction; _ } ->
            Hashtbl.mem deferred ref_instruction.instruction_id
        | _ -> false) queries
    in
    let instruction_counts = Hashtbl.create 8 in
    let output_counts = Hashtbl.create 8 in
    List.iter
      (function
        | Q_read { ref_instruction; output_wire_id; _ } ->
            let instruction_id = ref_instruction.instruction_id in
            Hashtbl.replace instruction_counts instruction_id
              (1
              + (Hashtbl.find_opt instruction_counts instruction_id
                |> Option.value ~default:0));
            Hashtbl.replace output_counts output_wire_id
              (1
              + (Hashtbl.find_opt output_counts output_wire_id
                |> Option.value ~default:0))
        | Q_map_read { ref_instruction; output_wire_id; _ } ->
            let instruction_id = ref_instruction.instruction_id in
            Hashtbl.replace instruction_counts instruction_id
              (1
              + (Hashtbl.find_opt instruction_counts instruction_id
                |> Option.value ~default:0));
            Hashtbl.replace output_counts output_wire_id
              (1
              + (Hashtbl.find_opt output_counts output_wire_id
                |> Option.value ~default:0))
        | _ -> ())
      queries;
    let repeated =
      Hashtbl.fold (fun _ count acc -> acc || count > 1) instruction_counts false
      || Hashtbl.fold (fun _ count acc -> acc || count > 1) output_counts false
    in
    if repeated then
      [if has_deferred_map_read then
         "official-irsource-repeated-map-read-unlowered"
       else "official-irsource-repeated-ledger-read-unlowered"]
    else []

(* Lane S: skeleton prologue — bind ledger reads via PublicInput ops and
   witness returns via PrivateInput ops (in query order), constrain them,
   and declare every read program. Write programs wait for the epilogue
   (their value vars bind during lowering). Returns the guard var. *)
let emit_transcript_skeleton_prologue ctx circuit queries =
  let guard = emit_load_imm ctx "01" in
  (* Read-your-write reads bind here but emit in the epilogue. *)
  let deferred_reads = deferred_transcript_read_ids queries in
  let widths_or_blocker wire_id typ =
    match transcript_query_widths_for_wire circuit wire_id typ with
    | Error reason ->
        add_ir_source_blocker ctx reason;
        None
    | Ok widths -> Some widths
  in
  let constrain_all indices widths =
    List.iter2 (fun index width -> emit_constrain_bits ctx index (width * 8))
      indices widths
  in
  List.iter
    (function
      | Q_read { ref_instruction; ledger_wire_id; output_wire_id; cell; typ; _ } -> (
          match widths_or_blocker ledger_wire_id typ with
          | None -> ()
          | Some widths ->
              let result_vars =
                List.map
                  (fun _ -> emit_public_input ctx None)
                  widths
              in
              constrain_all result_vars widths;
              let deferred = Hashtbl.mem deferred_reads ref_instruction.instruction_id in
              if deferred then (
                set_wire_memory ctx ~binding_kind:"ledger-read-after-write-public-input"
                  circuit output_wire_id widths result_vars;
                Hashtbl.replace ctx.deferred_ledger_read_indices
                  ref_instruction.instruction_id result_vars)
              else (
                set_wire_memory ctx ~binding_kind:"ledger-read-public-input"
                  circuit ledger_wire_id widths result_vars;
                emit_transcript_read_block ctx ~guard ~cell
                  ~byte_length:(transcript_alignment_length widths)
                  result_vars))
      | Q_map_read
          {
            ref_instruction;
            key_wire_id;
            key_type;
            output_wire_id;
            value_type;
            cell;
            _;
          } -> (
          (* M4 C1: a deferred read-your-write binds exactly as a normal
             read (result vars, constraints, wire memory) but its program
             block emits in the epilogue, after the insert program. *)
          let deferred =
            Hashtbl.mem deferred_reads ref_instruction.instruction_id
          in
          match
            (widths_or_blocker key_wire_id key_type,
             widths_or_blocker output_wire_id value_type)
          with
          | Some key_widths, Some value_widths -> (
              match transcript_bound_memory ctx circuit key_wire_id with
              | Error reason -> add_ir_source_blocker ctx reason
              | Ok key_vars
                when List.length key_vars
                     <> transcript_field_count key_widths ->
                  add_ir_source_blocker ctx
                    "official-irsource-map-read-key-width-mismatch"
              | Ok key_vars ->
                  let result_vars =
                    List.map
                      (fun _ -> emit_public_input ctx None)
                      value_widths
                  in
                  constrain_all result_vars value_widths;
                  set_wire_memory ctx ~binding_kind:"ledger-read-public-input"
                    circuit output_wire_id value_widths result_vars;
                  if not deferred then
                    emit_transcript_map_read_block ctx ~guard ~cell
                      ~key_byte_length:(transcript_alignment_length key_widths)
                      ~value_byte_length:
                        (transcript_alignment_length value_widths)
                      key_vars result_vars)
          | _ -> ())
      | Q_witness { wire_id; typ; _ } -> (
          match widths_or_blocker wire_id typ with
          | None -> ()
          | Some widths ->
              let result_vars =
                List.map
                  (fun _ -> emit_private_input ctx None)
                  widths
              in
              constrain_all result_vars widths;
              set_wire_memory ctx
                ~binding_kind:"witness-callback-return-private-input" circuit
                wire_id widths result_vars)
      | Q_write _ | Q_map_insert _ -> ())
    queries;
  guard

(* Lane S: skeleton epilogue — declare every write program with the value
   vars recorded at assign-lowering time. Runs after lowering so all value
   wires are bound; declares follow walk order regardless of lowering
   order. *)
let emit_transcript_skeleton_epilogue ctx circuit guard queries =
  let widths_or_insert_blocker wire_id typ =
    match transcript_query_widths_for_wire circuit wire_id typ with
    | Error reason ->
        add_ir_source_blocker ctx reason;
        None
    | Ok widths -> Some widths
  in
  (* Read-your-write reads deferred by the prologue emit here,
     in query order — after the insert program they follow. *)
  let deferred_reads = deferred_transcript_read_ids queries in
  List.iter
    (function
      | Q_write
          {
            assign_instruction;
            cell;
            typ;
            ledger_wire_id;
            selected_branch;
            _;
          } -> (
          match transcript_query_widths_for_wire circuit ledger_wire_id typ with
          | Error reason -> add_ir_source_blocker ctx reason
          | Ok widths -> (
              (* Lane S: synthetic (branch-selected) writes read the live
                 merged target-wire binding — the merge binds it during
                 lowering; plain writes use the value vars recorded at
                 assign-lowering time. *)
              let bound =
                match selected_branch with
                | Some _ -> wire_memory ctx ledger_wire_id
                | None -> (
                    match
                      Hashtbl.find_opt ctx.write_value_indices
                        assign_instruction.instruction_id
                    with
                    | None ->
                        Error
                          ("official-irsource-write-value-unbound:"
                         ^ assign_instruction.instruction_id)
                    | Some value_vars -> Ok value_vars)
              in
              match bound with
              | Error reason -> add_ir_source_blocker ctx reason
              | Ok value_vars
                when List.length value_vars
                     <> transcript_field_count widths ->
                  add_ir_source_blocker ctx
                    ("official-irsource-write-value-width-mismatch:"
                   ^ ledger_wire_id)
              | Ok value_vars ->
                  emit_transcript_write_block ctx ~guard ~cell
                    ~byte_length:(transcript_alignment_length widths)
                    value_vars))
      | Q_map_insert
          {
            key_wire_id;
            value_wire_id;
            key_type;
            value_type;
            cell;
            _;
          } -> (
          match
            (widths_or_insert_blocker key_wire_id key_type,
             widths_or_insert_blocker value_wire_id value_type)
          with
          | Some key_widths, Some value_widths -> (
              match
                ( transcript_bound_memory ctx circuit key_wire_id,
                  transcript_bound_memory ctx circuit value_wire_id )
              with
              | Error reason, _ | _, Error reason ->
                  add_ir_source_blocker ctx reason
              | Ok key_vars, Ok value_vars ->
                  if
                    List.length key_vars
                    <> transcript_field_count key_widths
                  then
                    add_ir_source_blocker ctx
                      "official-irsource-map-insert-key-width-mismatch";
                  if
                    List.length value_vars
                    <> transcript_field_count value_widths
                  then
                    add_ir_source_blocker ctx
                      "official-irsource-map-insert-value-width-mismatch";
                  if
                    List.length key_vars = transcript_field_count key_widths
                    && List.length value_vars
                       = transcript_field_count value_widths
                  then
                    emit_transcript_map_insert_block ctx ~guard ~cell
                      ~key_byte_length:(transcript_alignment_length key_widths)
                      ~value_byte_length:
                        (transcript_alignment_length value_widths)
                      key_vars value_vars)
          | _ -> ())
      | Q_read { ref_instruction; ledger_wire_id; cell; typ; _ } ->
          if Hashtbl.mem deferred_reads ref_instruction.instruction_id then
            (match Hashtbl.find_opt ctx.deferred_ledger_read_indices
                     ref_instruction.instruction_id,
                   transcript_query_widths_for_wire circuit ledger_wire_id typ with
             | Some result_vars, Ok widths
               when List.length result_vars = transcript_field_count widths ->
                 emit_transcript_read_block ctx ~guard ~cell
                   ~byte_length:(transcript_alignment_length widths) result_vars
             | None, _ -> add_ir_source_blocker ctx
                 "official-irsource-ledger-read-value-unbound"
             | _, Error reason -> add_ir_source_blocker ctx reason
             | _ -> add_ir_source_blocker ctx
                 "official-irsource-ledger-read-value-width-mismatch")
      | Q_map_read
          {
            ref_instruction;
            key_wire_id;
            key_type;
            output_wire_id;
            value_type;
            cell;
            _;
          } -> (
          (* M4 C1: only deferred read-your-writes emit here; ordinary
             reads already emitted in the prologue. The output wire was
             bound (with constraints) in the prologue, so re-derive the
             same widths/vars and emit the read program in query order,
             after the insert program. *)
          if Hashtbl.mem deferred_reads ref_instruction.instruction_id then
            match
              ( widths_or_insert_blocker key_wire_id key_type,
                widths_or_insert_blocker output_wire_id value_type )
            with
            | Some key_widths, Some value_widths -> (
                match
                  ( transcript_bound_memory ctx circuit key_wire_id,
                    wire_memory ctx output_wire_id )
                with
                | Error reason, _ | _, Error reason ->
                    add_ir_source_blocker ctx reason
                | Ok key_vars, Ok result_vars ->
                    if
                      List.length key_vars
                      <> transcript_field_count key_widths
                    then
                      add_ir_source_blocker ctx
                        "official-irsource-map-read-key-width-mismatch";
                    if
                      List.length result_vars
                      <> transcript_field_count value_widths
                    then
                      add_ir_source_blocker ctx
                        "official-irsource-map-read-value-width-mismatch";
                    if
                      List.length key_vars
                      = transcript_field_count key_widths
                      && List.length result_vars
                         = transcript_field_count value_widths
                    then
                      emit_transcript_map_read_block ctx ~guard ~cell
                        ~key_byte_length:
                          (transcript_alignment_length key_widths)
                        ~value_byte_length:
                          (transcript_alignment_length value_widths)
                        key_vars result_vars)
            | _ -> ())
      | Q_witness _ -> ())
    queries

(* Lane S: index-access over a transcript-bound value (ledger read or
   witness return) consumes the per-byte split binding, which only the
   legacy input leg provides; the transcript binds chunked vectors. Such
   circuits stay on legacy until chunk-aware indexing is modeled. *)
let index_access_over_transcript_bound_value circuit =
  let transcript_bound =
    circuit.ledger_read_wire_ids @ circuit.witness_callback_return_wire_ids
  in
  List.exists
    (fun (instruction : instruction) ->
      match (instruction.opcode, instruction.encoder_payload) with
      | Expr_index_access, Some payload -> (
          match json_string_value "receiverInputWireId" payload with
          | Some receiver -> List.mem receiver transcript_bound
          | None -> false)
      | _ -> false)
    circuit.instructions

(* Lane A (pure-circuit fail-closed, compactc parity): stable loud
   blocker for circuits the platform can never prove (no ledger wires
   => no public-transcript ops). Pinned literally in tests. NOTE: the
   WO proposed "midnight-pure-circuit-platform-unprovable"; this uses
   the official-irsource- namespace instead per the repo's stable-token
   law (MZK-N emitter blocker guard — extending the guard's prefix set
   would be assertion weakening, forbidden by the WO). *)
let platform_unprovable_pure_circuit_blocker =
  "official-irsource-pure-circuit-platform-unprovable"

(* Raw memory index -> (compact type, wire slot count) reverse map from
   the wire memory bindings recorded during lowering. Feeds v3 per-slot
   input typing (a slot whose wire spans more than one slot is a
   decomposed native-scalar slot) and per-output-instruction typing. *)
let v3_index_type_map ctx circuit =
  let map = Hashtbl.create 64 in
  Hashtbl.iter
    (fun wire_id indices ->
      match wire_by_id_tables (dependency_tables circuit) wire_id with
      | Some wire -> (
          match wire.typ with
          | Some typ ->
              let slots = List.length indices in
              List.iter
                (fun index -> Hashtbl.replace map index (typ, slots))
                indices
          | None -> ())
      | None -> ())
    ctx.wire_indices;
  map

let v3_input_slot_types ~num_inputs ctx circuit =
  let index_types = v3_index_type_map ctx circuit in
  List.init num_inputs (fun index ->
      match Hashtbl.find_opt index_types index with
      | None -> None
      | Some (typ, _) -> Some typ)

(* Per-slot decomposed-span flags parallel to v3_input_slot_types: true
   when the slot's wire spans more than one slot. *)
let v3_input_slot_multi ~num_inputs ctx circuit =
  let index_types = v3_index_type_map ctx circuit in
  List.init num_inputs (fun index ->
      match Hashtbl.find_opt index_types index with
      | None -> false
      | Some (_, slots) -> slots > 1)

(* ABI-to-v3 wire framing sidecar for the candidate map: one row per input
   wire (ordered by first slot), recording the compact type, the mapped v3
   type name, its encoded length, and the allocated slot span. Only wires
   bound in the input leg (every slot below num_inputs) are listed;
   temporary bindings at and above num_inputs stay out. *)
let v3_input_wire_types ~num_inputs ctx circuit =
  let seen = Hashtbl.create 16 in
  let rows = ref [] in
  Hashtbl.iter
    (fun wire_id indices ->
      let slots = List.sort compare indices in
      match slots with
      | [] -> ()
      | first :: _ when not (Hashtbl.mem seen wire_id) -> (
          if not (List.for_all (fun slot -> slot < num_inputs) slots) then ()
          else (
            Hashtbl.replace seen wire_id ();
          match wire_by_id_tables (dependency_tables circuit) wire_id with
          | None -> ()
          | Some wire -> (
              let compact_type = wire.typ in
              let v3type =
                match compact_type with
                | Some typ -> Midnight_ir.zkir_v3_type_of_compact_type typ
                | None -> None
              in
              let type_name, encoded_len =
                match v3type with
                | Some v3type ->
                    ( Midnight_ir.zkir_v3_type_to_string v3type,
                      Midnight_ir.zkir_v3_encoded_len v3type )
                | None -> ("Scalar<BLS12-381>", 1)
              in
              rows :=
                `Assoc
                  [
                    ("wire", `String wire_id);
                    ( "compactType",
                      match compact_type with
                      | Some typ -> `String typ
                      | None -> `Null );
                    ("v3type", `String type_name);
                    ("encodedLen", `Int encoded_len);
                    ("slots", `Int (List.length slots));
                    ("slotStart", `Int first);
                  ]
                :: !rows)))
      | _ -> ())
    ctx.wire_indices;
  List.sort
    (fun left right ->
      let slot_start json =
        match json with
        | `Assoc fields -> (
            match List.assoc_opt "slotStart" fields with
            | Some (`Int n) -> n
            | _ -> max_int)
        | _ -> max_int
      in
      compare (slot_start left) (slot_start right))
    !rows

let v3_output_operands ctx circuit instructions =
  let index_types = v3_index_type_map ctx circuit in
  List.filter_map
    (function
      | `Assoc fields -> (
          match List.assoc_opt "op" fields with
          | Some (`String "output") -> (
              match List.assoc_opt "var" fields with
              | Some (`Int var) -> (
                  match Hashtbl.find_opt index_types var with
                  | None -> Some (var, None)
                  | Some (typ, _) -> Some (var, Some typ))
              | _ -> None)
          | _ -> None)
      | _ -> None)
    instructions

(* ledger-v9 map-key gate for the v3 path: every Map<K, V> wire key must
   satisfy EncodingShape via MapKey (nested Vector/Map keys are rejected).
   Returns blocker strings so the v3 candidate fails closed while v2
   behavior is untouched. *)
let v3_map_key_blockers circuit =
  List.filter_map
    (fun (wire : wire) ->
      match wire.typ with
      | None -> None
      | Some typ -> (
          match map_type_parts (Some typ) with
          | None -> None
          | Some (key_type, _) -> (
              match Midnight_ir.validate_map_key_for_ledger_v9 key_type with
              | Ok () -> None
              | Error _ ->
                  Some
                    ("official-irsource-v9-map-key-unsupported:" ^ key_type))))
    circuit.wires

let official_ir_source_candidate_json ?ir_minor ?ir_major ~contract ?(search_index_compacts = [])
    ?(source_shape_blockers = []) ?(ledger_cells = []) circuit =
  let ir_major = match ir_major with
    | None -> ir_major_version_from_env ()
    | Some (2 | 3 as major) -> major
    | Some _ -> invalid_arg "Unsupported ZKIR IR major (want 2 or 3)"
  in
  let ir_minor = match ir_minor with
    | None -> ir_minor_version_from_env ~ir_major ()
    | Some (0 | 1 as minor) -> minor
    | Some _ -> invalid_arg "Unsupported ZKIR IR minor"
  in
  let ir_version = ir_source_version_string ir_major ir_minor in
  let name = circuit_name circuit in
  (* Lane S: transcript-binding model trigger. Ledger/witness circuits
     bind per proof-server 8.0.3 rules; pure circuits and exotic-input
     (data_constr) circuits keep legacy behavior bit-identically.
     Lane M2b/E3: map circuits are NO LONGER forced legacy — map reads
     and disclosed map inserts bind through their own transcript query
     programs, and a map shape that cannot be transcript-bound fails
     closed in lowering instead of silently staying legacy. *)
  let ( transcript_queries,
        queries_order_ok,
        queries_shared_ok,
        queries_unresolved,
        queries_branch_blockers ) =
    collect_transcript_queries circuit ledger_cells
  in
  let uses_ledger_wires =
    circuit.ledger_read_wire_ids <> [] || circuit.ledger_write_wire_ids <> []
  in
  let uses_witness_inputs = witness_callback_return_inputs circuit <> [] in
  let uses_exotic_inputs =
    data_constr_extraction_inputs circuit <> []
    || index_access_over_transcript_bound_value circuit
  in
  let transcript_binding =
    (uses_ledger_wires || uses_witness_inputs) && not uses_exotic_inputs
  in
  let transcript_blockers =
    if not transcript_binding then []
    else
      (if queries_order_ok then []
       else [ "official-irsource-query-order-interleaved" ])
      @ (if queries_shared_ok then []
         else [ "official-irsource-shared-ledger-use" ])
      @ (if queries_unresolved = 0 then []
         else [ "official-irsource-ledger-cell-unresolved" ])
      @ queries_branch_blockers
      @ (if
           List.exists
             (fun query ->
               let instruction =
                 match query with
                 | Q_read { ref_instruction; _ } -> ref_instruction
                 | Q_map_read { ref_instruction; _ } -> ref_instruction
                 | Q_write { assign_instruction; _ } -> assign_instruction
                 | Q_map_insert { insert_instruction; _ } -> insert_instruction
                 | Q_witness { host_instruction; _ } -> host_instruction
               in
               instruction_is_branch_arm circuit instruction)
             transcript_queries
         then [ "official-irsource-conditional-query-unlowered" ]
         else [])
      @ map_read_modify_binding_blockers circuit transcript_queries
      @ repeated_deferred_read_blockers transcript_queries
  in
  (* The ledger-v9 map-key gate applies only on the explicit v3 path;
     the default v2 route never sees these blockers. *)
  let v9_blockers =
    if ir_major <> 3 then [] else v3_map_key_blockers circuit
  in
  let initial_blockers =
    circuit.structural_blockers
    @
    (circuit_validation_issues circuit
    |> List.map (fun issue -> issue.reason))
    @ transcript_blockers @ v9_blockers
  in
  if initial_blockers <> [] then
    {
      ir_source_ready = false;
      ir_source_blockers =
        unique_strings (source_shape_blockers @ initial_blockers);
      ir_source_json = None;
      ir_source_text = "";
      ir_source_map = None;
      ir_source_path = None;
      ir_source_map_path = None;
      ir_source_instruction_count = 0;
      ir_source_num_inputs = 0;
    }
  else
    let public_input_widths =
      circuit.public_input_wire_ids
      |> List.filter_map (fun wire_id ->
             wire_proof_input_plan_widths ~public:true circuit wire_id)
    in
    let ledger_read_widths =
      circuit.ledger_read_wire_ids
      |> List.filter_map (fun wire_id ->
             wire_proof_input_plan_widths ~public:true circuit wire_id)
    in
    let witness_widths =
      witness_callback_return_inputs circuit
      |> List.filter_map (fun (_instruction_id, _callback_name, wire_id,
                              _return_type, _widths) ->
             (* DEF-E-20: the slot plan, not the tuple's chunked widths,
                is authoritative — a byte-split-only Bytes<N> return
                allocates per-byte widths. *)
             wire_proof_input_plan_widths ~public:false circuit wire_id)
    in
    (* Lane S: under transcript binding, num_inputs covers the input leg
       only (preimage.inputs); ledger/witness values arrive via transcript
       vectors. Legacy concatenation is preserved bit-identically below.
       Lane M2b/E3: the phantom map-lookup exotic legs are gone — map
       reads/inserts that bind arrive via transcript vectors, and the
       legacy fallback fails closed in lowering instead of padding
       num_inputs with phantom widths. *)
    let exotic_widths =
      (data_constr_extraction_inputs circuit
        |> List.map
             (fun (_instruction_id, _function_name, _wire_id, _result_type, widths) ->
               widths))
    in
    let proof_input_widths =
      if transcript_binding then public_input_widths
      else public_input_widths @ ledger_read_widths @ witness_widths @ exotic_widths
    in
    let num_inputs = proof_input_widths |> List.concat |> List.length in
    let ctx = make_ir_source_context ~num_inputs ~search_index_compacts in
    ctx.transcript_binding_model <- transcript_binding;
    (* DEF-E-20: the initializer returns the number of input slots it
       actually allocated; it used to be ignored, so a count/alloc drift
       seeded ctx.next_index low and aliased live inputs. Fail closed on
       any disagreement instead of emitting a miswired circuit. *)
    let allocated_inputs = initialize_proof_inputs ctx circuit in
    if allocated_inputs <> num_inputs then
      let count_mismatch_blocker =
        Printf.sprintf
          "official-irsource-proof-input-count-mismatch:declared=%d:allocated=%d"
          num_inputs allocated_inputs
      in
      {
        ir_source_ready = false;
        ir_source_blockers =
          unique_strings
            (source_shape_blockers @ [ count_mismatch_blocker ]);
        ir_source_json = None;
        ir_source_text = "";
        ir_source_map = None;
        ir_source_path = None;
        ir_source_map_path = None;
        ir_source_instruction_count = 0;
        ir_source_num_inputs = num_inputs;
      }
    else begin
        (* Lane S: transcript skeleton prologue (input ops + read programs)
           before lowering; epilogue (write programs) after, once value
           wires are bound. *)
        let transcript_guard =
          if transcript_binding then
            Some
              (emit_transcript_skeleton_prologue ctx circuit transcript_queries)
          else None
        in
        initialize_constants ctx circuit;
        lower_ir_source_instructions ctx circuit circuit.instructions;
        (match transcript_guard with
        | None -> ()
        | Some guard ->
            emit_transcript_skeleton_epilogue ctx circuit guard
              transcript_queries);
        let source_shape_blockers =
          filter_promoted_source_shape_blockers ctx source_shape_blockers
        in
        let blockers = unique_strings (source_shape_blockers @ ctx.blockers) in
        if blockers <> [] then
      {
        ir_source_ready = false;
        ir_source_blockers = blockers;
        ir_source_json = None;
        ir_source_text = "";
        ir_source_map = None;
        ir_source_path = None;
        ir_source_map_path = None;
        ir_source_instruction_count = List.length ctx.instructions_rev;
        ir_source_num_inputs = num_inputs;
      }
    else
      let instructions = List.rev ctx.instructions_rev in
      let ir_json =
        if ir_major = 3 then
          (* ZKIR v3 IrSource envelope: per-slot typed inputs (each
             decomposed slot is a native scalar; only single-slot wires
             keep their own v3 type name, matching TypedIdentifier
             { name, type } in zkir-v3/src/ir.rs); outputs mirroring the
             emitted output instructions exactly; instructions with
             %-prefixed SSA names (%in for inputs), canonical 0x
             immediates, copy for immediates, in-place fused impact groups,
             and emission-time destination slots validated by
             validate_v3_ssa_ir. Communication commitment covers
             raw P.inputs ++ encode(omega) (recorded in the candidate map). *)
          let dests = List.rev ctx.ir_source_dest_log_rev in
          `Assoc
            [
              ( "version",
                `Assoc [ ("major", `Int 3); ("minor", `Int ir_minor) ] );
              ("do_communications_commitment", `Bool true);
              ( "inputs",
                `List
                  (v3_typed_inputs ~num_inputs
                     ~slot_types:
                       (v3_input_slot_types ~num_inputs ctx circuit)
                     ~slot_multi:
                       (v3_input_slot_multi ~num_inputs ctx circuit)) );
              ( "outputs",
                `List
                  (v3_typed_outputs ~return_type:circuit.return_type
                     ~output_operands:
                       (v3_output_operands ctx circuit instructions)) );
              ( "instructions",
                `List (v3_instructions_of_v2 ~num_inputs ~dests instructions)
              );
            ]
        else
          `Assoc
            [
              ("version",
                `Assoc [ ("major", `Int 2); ("minor", `Int ir_minor) ] );
              ("do_communications_commitment", `Bool true);
              ("num_inputs", `Int num_inputs);
              ("instructions", `List instructions);
            ]
      in
      let ir_text = Midnight_ir.pp_json ir_json in
      let ir_digest, ir_digest_algorithm = digest_json (`String ir_text) in
      let path = official_ir_source_candidate_path ~ir_major name in
      let map_path = official_ir_source_candidate_map_path ~ir_major name in
      let ir_source_tag =
        if ir_major = 3 then "ir-source[v3-generic]" else "ir-source[v2-generic]"
      in
      let instruction_tag =
        if ir_major = 3 then "ir-instruction[v3]" else "ir-instruction[v2]"
      in
      let map_format =
        if ir_major = 3 then "cabol-official-irsource-json-v3-candidate-map"
        else "cabol-official-irsource-json-v2-candidate-map"
      in
      let ir_map =
        `Assoc
          ([
            ("format", `String map_format);
            ("version", `Int 1);
            ("target", `String "MIDNIGHT-ZKIR-V1");
            ("artifactKind", `String map_format);
            ("officialZkir", `Bool false);
            ("rawZkirEmitted", `Bool false);
            ("candidateIsOfficialZkir", `Bool false);
            ("contract", `String contract);
            ("circuit", `String name);
            ("sourceOfficialTextAstFormat", `String "cabol-official-direct-zkir-text-ast");
            ("irSourceVersion", `String ir_version);
            ("irSourceTag", `String ir_source_tag);
            ("instructionTag", `String instruction_tag);
            ("irSourceCandidatePath", `String path);
            ("irSourceCandidateMapPath", `String map_path);
            ("irSourceCandidateDigest", ir_digest);
            ("irSourceCandidateDigestAlgorithm", ir_digest_algorithm);
            ("numInputs", `Int num_inputs);
            ("instructionCount", `Int (List.length instructions));
            ("memorySlotCount", `Int ctx.next_index);
            ("memoryLayout", `List (List.rev ctx.memory_layout_rev));
            ( "instructionMappings",
              `List (List.rev ctx.instruction_mappings_rev) );
          ]
          @ (if ir_major = 3 then
               [
                 ("communicationCommitment", `String "raw P.inputs ++ encode(omega)");
                 ( "communicationCommitmentInputOrder",
                   `List [ `String "P.inputs"; `String "encode(omega)" ] );
                 ( "serdeFormat",
                   `String "serde-json-ir-source-v3-generic" );
                 ( "irSourceVersionTag",
                   `String ("ir-source-v" ^ ir_version) );
                 ( "eraDescriptor",
                   Official_external_contract.era_descriptor_json
                     Official_external_contract.V3_ledger9 );
                 (* ABI-to-v3 wire framing: per input wire (slot order) the
                    compact type, mapped v3 type, encoded length, and slot
                    span, so decomposed multi-field arguments stay
                    recoverable from the map sidecar. *)
                 ( "inputWireTypes",
                   `List (v3_input_wire_types ~num_inputs ctx circuit) );
               ]
             else [])
          )
      in
      (* Lane A (pure-circuit fail-closed): a circuit with no ledger
         wires emits no public-transcript ops (ledger/src/construct.rs
         collects the transcript from ledger interactions only), so the
         platform can never prove it — proof-server 8.0.3 bails with
         "Public transcript input mismatch" (zkir/src/ir_vm.rs PiSkip
         cross-check). compactc 0.31.1 marks this class
         pure:*/proof:false and emits no zkir/keys. Fail closed on the
         Ready claim while keeping the text IR itself emittable. *)
      let platform_unprovable = not uses_ledger_wires in
      {
        ir_source_ready = not platform_unprovable;
        ir_source_blockers =
          (if platform_unprovable then
             [ platform_unprovable_pure_circuit_blocker ]
           else []);
        ir_source_json = Some ir_json;
        ir_source_text = ir_text;
        ir_source_map = Some ir_map;
        ir_source_path = Some path;
        ir_source_map_path = Some map_path;
        ir_source_instruction_count = List.length instructions;
        ir_source_num_inputs = num_inputs;
      }
      end

let official_ir_source_candidate_validation_json ?ir_minor ?ir_major ~circuit result =
  let ir_major = match ir_major with
    | None -> ir_major_version_from_env ()
    | Some (2 | 3 as major) -> major
    | Some _ -> invalid_arg "Unsupported ZKIR IR major (want 2 or 3)"
  in
  let ir_minor = match ir_minor with
    | None -> ir_minor_version_from_env ~ir_major ()
    | Some (0 | 1 as minor) -> minor
    | Some _ -> invalid_arg "Unsupported ZKIR IR minor"
  in
  let ir_version, ir_tag, in_tag, format =
    if ir_major = 3 then
      ( ir_source_version_string 3 ir_minor,
        "ir-source[v3-generic]",
        "ir-instruction[v3]",
        "cabol-official-irsource-json-v3-candidate-validation" )
    else
      ("2.1", "ir-source[v2-generic]", "ir-instruction[v2]",
       "cabol-official-irsource-json-v2-candidate-validation")
  in
  `Assoc
    [
      ("format", `String format);
      ("version", `Int 1);
      ("target", `String "MIDNIGHT-ZKIR-V1");
      ("validatorGated", `Bool true);
      ("irSourceJsonVersion", `String ir_version);
      ("irSourceTag", `String ir_tag);
      ("instructionTag", `String in_tag);
      ("internalShapeReady", `Bool result.ir_source_ready);
      ("externalValidationImplemented", `Bool false);
      ("readyForExternalValidation", `Bool result.ir_source_ready);
      ("readyForOfficialZkir", `Bool false);
      ("numInputs", `Int result.ir_source_num_inputs);
      ("instructionCount", `Int result.ir_source_instruction_count);
      ("blockers", string_list_json result.ir_source_blockers);
      ( "witnessPrivateInputLowering",
        `List (witness_private_input_lowering_json circuit) );
      ( "dataConstrExtractionLowering",
        `List (data_constr_lowering_evidence_json circuit) );
      ( "mapLookupEvidenceLowering",
        `List (map_lookup_lowering_evidence_json circuit) );
    ]

let circuit_official_text_candidate_json ?ir_minor ?ir_major ~contract ~source_official_emitter
    ?(search_index_compacts = []) ?(source_shape_blockers = [])
    ?(ledger_cells = []) circuit =
  let ast =
    if circuit.structural_blockers = [] then
      Some (official_text_circuit_ast ~contract circuit)
    else None
  in
  let ast_json = Option.map official_text_ast_json ast in
  let ast_digest, ast_digest_algorithm =
    match ast_json with
    | None -> (`Null, `Null)
    | Some ast_json -> digest_json ast_json
  in
  let text =
    match ast with None -> "" | Some ast -> official_text_candidate_text ast
  in
  let validation = official_text_candidate_validation_json circuit ast text in
  let ready = bool_field_or_false "readyForOfficialTextCandidate" validation in
  let compact_name = circuit_name circuit in
  let digest, digest_algorithm =
    if ready then digest_json (`String text) else (`Null, `Null)
  in
  let ir_major_resolved = match ir_major with
    | None -> ir_major_version_from_env ()
    | Some (2 | 3 as major) -> major
    | Some _ -> invalid_arg "Unsupported ZKIR IR major (want 2 or 3)"
  in
  let ir_minor_resolved = match ir_minor with
    | None -> ir_minor_version_from_env ~ir_major:ir_major_resolved ()
    | Some (0 | 1 as minor) -> minor
    | Some _ -> invalid_arg "Unsupported ZKIR IR minor"
  in
  let ir_version = ir_source_version_string ir_major_resolved ir_minor_resolved in
  let ir_format =
    if ir_major_resolved = 3 then "midnight-zkir-ir-source-json-v3"
    else "midnight-zkir-ir-source-json-v2"
  in
  let ir_source_candidate =
    official_ir_source_candidate_json ?ir_minor ?ir_major ~contract ~search_index_compacts
      ~source_shape_blockers ~ledger_cells circuit
  in
  let ir_source_digest, ir_source_digest_algorithm =
    if ir_source_candidate.ir_source_ready then
      digest_json (`String ir_source_candidate.ir_source_text)
    else (`Null, `Null)
  in
  `Assoc
    [
      ("sourceName", opt_string_json circuit.source_name);
      ("compactName", opt_string_json circuit.compact_name);
      ("returnType", opt_string_json circuit.return_type);
      ("officialTextCandidateReady", `Bool ready);
      ("officialZkir", `Bool false);
      ("rawZkirEmitted", `Bool false);
      ("officialFormatFinalized", `Bool false);
      ("officialTextAstBuilt", `Bool (Option.is_some ast));
      ("officialTextAst", opt_json ast_json);
      ("officialTextAstDigest", ast_digest);
      ("officialTextAstDigestAlgorithm", ast_digest_algorithm);
      ( "officialTextCandidatePath",
        if ready then `String (official_text_candidate_path compact_name)
        else `Null );
      ( "officialTextCandidateMapPath",
        if ready then `String (official_text_candidate_map_path compact_name)
        else `Null );
      ("officialTextCandidateValidation", validation);
      ( "officialTextCandidateLineCount",
        `Int
          (match ast with
          | None -> 0
          | Some ast -> official_text_ast_line_count ast) );
      ("officialTextCandidateByteLength", `Int (String.length text));
      ("officialTextCandidateDigest", digest);
      ("digestAlgorithm", digest_algorithm);
      ("officialTextCandidateText", if ready then `String text else `Null);
      ( "officialIrSourceJsonCandidateReady",
        `Bool ir_source_candidate.ir_source_ready );
      ("officialIrSourceJsonVersion", `String ir_version);
      ("officialIrSourceJsonFormat", `String ir_format);
      ( "officialIrSourceJsonCandidatePath",
        opt_string_json ir_source_candidate.ir_source_path );
      ( "officialIrSourceJsonCandidateMapPath",
        opt_string_json ir_source_candidate.ir_source_map_path );
      ( "officialIrSourceJsonCandidateValidation",
        official_ir_source_candidate_validation_json ?ir_minor ?ir_major
          ~circuit ir_source_candidate );
      ( "officialIrSourceJsonCandidateBlockers",
        string_list_json ir_source_candidate.ir_source_blockers );
      ( "officialIrSourceJsonCandidateInstructionCount",
        `Int ir_source_candidate.ir_source_instruction_count );
      ( "officialIrSourceJsonCandidateNumInputs",
        `Int ir_source_candidate.ir_source_num_inputs );
      ("officialIrSourceJsonCandidateDigest", ir_source_digest);
      ( "officialIrSourceJsonCandidateDigestAlgorithm",
        ir_source_digest_algorithm );
      ( "officialIrSourceJsonCandidate",
        opt_json ir_source_candidate.ir_source_json );
      ( "officialIrSourceJsonCandidateText",
        if ir_source_candidate.ir_source_ready then
          `String ir_source_candidate.ir_source_text
        else `Null );
      ( "officialIrSourceJsonCandidateMap",
        opt_json ir_source_candidate.ir_source_map );
      ( "officialTextCandidateMap",
        match ast with
        | Some ast when ready ->
            official_text_candidate_map_json ~source_official_emitter ast
              ast_digest
        | _ -> `Null );
    ]

let official_text_status rows =
  let ready_count =
    rows
    |> List.filter (fun row ->
           match assoc_bool "officialTextCandidateReady" row with
           | Some true -> true
           | _ -> false)
    |> List.length
  in
  if rows = [] then "no-official-text-candidate-circuits"
  else if ready_count = List.length rows then "official-text-candidate-ready"
  else if ready_count = 0 then "blocked-by-official-text-validation"
  else "partial-official-text-candidate-ready"

let official_text_ast_circuits rows =
  rows
  |> List.filter_map (fun row ->
         match
           (assoc_bool "officialTextAstBuilt" row, assoc_string "compactName" row)
         with
         | Some true, Some circuit -> Some circuit
         | _ -> None)

let official_text_candidate_file_rows rows =
  rows
  |> List.filter_map (fun row ->
         match
           ( assoc_bool "officialTextCandidateReady" row,
             assoc_string "compactName" row,
             assoc_string "officialTextCandidatePath" row,
             assoc_string "officialTextCandidateText" row )
         with
         | Some true, Some circuit, Some path, Some content ->
             Some (circuit, path, content)
         | _ -> None)

let official_text_candidate_map_file_rows rows =
  rows
  |> List.filter_map (fun row ->
         match
           ( assoc_bool "officialTextCandidateReady" row,
             assoc_string "compactName" row,
             assoc_string "officialTextCandidateMapPath" row,
             assoc "officialTextCandidateMap" row )
         with
         | Some true, Some circuit, Some path, Some (`Assoc _ as content) ->
             Some (circuit, path, Midnight_ir.pp_json content)
         | _ -> None)

let official_ir_source_candidate_file_rows rows =
  rows
  |> List.filter_map (fun row ->
         match
           ( assoc_bool "officialIrSourceJsonCandidateReady" row,
             assoc_string "compactName" row,
             assoc_string "officialIrSourceJsonCandidatePath" row,
             assoc_string "officialIrSourceJsonCandidateText" row )
         with
         | Some true, Some circuit, Some path, Some content ->
             Some (circuit, path, content)
         | _ -> None)

let official_ir_source_candidate_map_file_rows rows =
  rows
  |> List.filter_map (fun row ->
         match
           ( assoc_bool "officialIrSourceJsonCandidateReady" row,
             assoc_string "compactName" row,
             assoc_string "officialIrSourceJsonCandidateMapPath" row,
             assoc "officialIrSourceJsonCandidateMap" row )
         with
         | Some true, Some circuit, Some path, Some (`Assoc _ as content) ->
             Some (circuit, path, Midnight_ir.pp_json content)
         | _ -> None)

let official_serializer_contract_json ?official_serializer_pin rows =
  let ready_count =
    rows
    |> List.filter (fun row ->
           match assoc_bool "officialTextCandidateReady" row with
           | Some true -> true
           | _ -> false)
    |> List.length
  in
  let ast_count = List.length (official_text_ast_circuits rows) in
  let ir_source_ready_count =
    rows
    |> List.filter (fun row ->
           match assoc_bool "officialIrSourceJsonCandidateReady" row with
           | Some true -> true
           | _ -> false)
    |> List.length
  in
  let pin_valid_shape, pin_verified_official, pin_validation_status,
      pin_validation_failures, pin_validation =
    official_serializer_pin_validation_json official_serializer_pin
  in
  let pin_kind =
    match official_serializer_pin with Some pin -> pin.pin_kind | None -> ""
  in
  let official_linter_contract_pinned =
    pin_verified_official
    && String.equal pin_kind "official-zkir-linter-validation-contract"
  in
  let official_serializer_tool_contract_pinned =
    pin_verified_official
    &&
    (String.equal pin_kind "official-serializer-command-contract"
    || String.equal pin_kind "official-serializer-library-interface")
  in
  let official_grammar_pinned =
    pin_verified_official
    && String.equal pin_kind "official-text-zkir-grammar"
  in
  let serializer_contract_pinned =
    official_grammar_pinned || official_serializer_tool_contract_pinned
  in
  let pin_status =
    match official_serializer_pin, pin_valid_shape, pin_verified_official with
    | None, _, _ -> "blocked-no-public-official-zkir-contract"
    | Some _, false, _ -> "blocked-invalid-official-zkir-contract"
    | Some _, true, false -> "blocked-unverified-official-zkir-contract"
    | Some _, true, true when serializer_contract_pinned ->
        "pinned-official-zkir-contract"
    | Some _, true, true -> "blocked-verified-linter-without-serializer-contract"
  in
  let pin_decision_status =
    match official_serializer_pin, pin_valid_shape, pin_verified_official with
    | None, _, _ -> "awaiting-official-grammar-or-serializer-interface"
    | Some _, false, _ -> "rejected-invalid-official-serializer-pin"
    | Some _, true, false -> "validated-pin-shape-awaiting-official-verification"
    | Some _, true, true when serializer_contract_pinned ->
        "official-serializer-pin-accepted"
    | Some _, true, true ->
        "official-linter-pin-accepted-awaiting-serializer-contract"
  in
  let provided field =
    match official_serializer_pin with
    | Some pin -> field pin
    | None -> `Null
  in
  let pinned field =
    match official_serializer_pin with
    | Some pin when serializer_contract_pinned -> field pin
    | _ -> `Null
  in
  let pinned_list field =
    match official_serializer_pin with
    | Some pin when serializer_contract_pinned -> string_list_json (field pin)
    | _ -> `List []
  in
  let official_format_finalized = serializer_contract_pinned in
  let pin_blockers =
    match official_serializer_pin, pin_valid_shape, pin_verified_official with
    | None, _, _ ->
        [
          "official-zkir-grammar-unpinned";
          "official-zkir-public-contract-unpinned";
        ]
    | Some _, false, _ ->
        "official-zkir-serializer-pin-invalid" :: pin_validation_failures
    | Some _, true, false -> [ "official-zkir-serializer-pin-unverified" ]
    | Some _, true, true when serializer_contract_pinned -> []
    | Some _, true, true -> [ "official-zkir-serializer-contract-unpinned" ]
  in
  `Assoc
    [
      ("format", `String "cabol-official-direct-zkir-serializer-contract");
      ("version", `Int 1);
      ("target", `String "MIDNIGHT-ZKIR-V1");
      ("phase", `String "official-serializer-contract");
      ("status", `String "blocked-official-zkir-format-unimplemented");
      ("mzkSlice", `String "MZK-F");
      ( "externalContractDecision",
        official_external_contract_decision_json );
      ("pinStatus", `String pin_status);
      ("pinDecisionStatus", `String pin_decision_status);
      ("serializerPinProvided", `Bool (Option.is_some official_serializer_pin));
      ("serializerPinValidationStatus", `String pin_validation_status);
      ("serializerPinValidation", pin_validation);
      ( "serializerPinValidationFailures",
        string_list_json pin_validation_failures );
      ("serializerPinValidShape", `Bool pin_valid_shape);
      ("serializerPinVerifiedOfficial", `Bool pin_verified_official);
      ( "providedSerializerPinContract",
        provided (fun pin -> `String pin.contract_name) );
      ( "providedSerializerPinContractVersion",
        provided (fun pin -> `String pin.contract_version) );
      ("providedSerializerPinKind", provided (fun pin -> `String pin.pin_kind));
      ("pinnedOfficialContract", pinned (fun pin -> `String pin.contract_name));
      ( "pinnedOfficialContractVersion",
        pinned (fun pin -> `String pin.contract_version) );
      ( "pinnedOfficialSourceUri",
        pinned (fun pin -> opt_string_json pin.source_uri) );
      ( "pinnedOfficialContentDigest",
        pinned (fun pin -> opt_string_json pin.content_digest) );
      ( "pinnedOfficialSourceRepositoryRef",
        pinned (fun pin -> opt_string_json pin.source_repository_ref) );
      ( "pinnedOfficialCrateName",
        pinned (fun pin -> opt_string_json pin.crate_name) );
      ( "pinnedOfficialCrateVersion",
        pinned (fun pin -> opt_string_json pin.crate_version) );
      ( "pinnedOfficialIrFormat",
        pinned (fun pin -> opt_string_json pin.ir_format) );
      ( "officialTextGrammarVersion",
        pinned (fun pin -> opt_string_json pin.text_grammar_version) );
      ( "officialZkirInstructionSetVersion",
        pinned (fun pin -> opt_string_json pin.instruction_set_version) );
      ( "pinnedOfficialBinaryToolName",
        pinned (fun pin -> opt_string_json pin.binary_tool_name) );
      ( "pinnedOfficialSupportedCliSubcommands",
        pinned_list (fun pin -> pin.supported_cli_subcommands) );
      ( "pinnedOfficialAcceptedInputExtensions",
        pinned_list (fun pin -> pin.accepted_input_extensions) );
      ( "pinnedOfficialGeneratedOutputExtensions",
        pinned_list (fun pin -> pin.generated_output_extensions) );
      ("officialLinterContractPinned", `Bool official_linter_contract_pinned);
      ( "officialSerializerToolContractPinned",
        `Bool official_serializer_tool_contract_pinned );
      ( "candidateContractRole",
        `String "staging-candidate-only-not-official-zkir" );
      ( "requiredOfficialPinKind",
        `String
          "official-text-grammar-or-official-serializer-tool-interface" );
      ( "acceptedPinKinds",
        string_list_json
          [
            "official-text-zkir-grammar";
            "official-serializer-command-contract";
            "official-serializer-library-interface";
            "official-zkir-linter-validation-contract";
          ] );
      ( "publicDocumentationEvidence",
        `Assoc
          [
            ( "compactReference",
              `String
                "Compact produces proving circuits in ZKIR and uses a ZKIR compiler to produce proving keys." );
            ( "compactCompileArtifacts",
              `String
                "Current tutorials document compiler/, contract/, keys/, and zkir/ output directories." );
            ( "zkirLinterSurface",
              `String
                "Current tutorials expose compact-zkir-lint as an optional inspection tool over generated zkir/ directories." );
            ( "textGrammarAvailability",
              `String
                "The public midnight-ledger zkir crate defines a serde JSON IR and zkir CLI contract. CABOL emits untrusted IrSource JSON candidates for a closed pure-public subset, but has not validated or promoted them as official ZKIR by text emission alone." );
          ] );
      ( "observedOfficialArtifactContract",
        `Assoc
          [
            ( "publicZkirCrate",
              `String "midnightntwrk/midnight-ledger/zkir" );
            ( "selectedLedger",
              `String Official_external_contract.selected_ledger );
            ( "selectedLedgerPackageVersion",
              `String
                Official_external_contract.selected_ledger_package_version );
            ( "publicZkirCrateVersion",
              `String
                (Official_external_contract.selected_zkir_crate ^ " "
               ^ Official_external_contract.selected_zkir_crate_version) );
            ( "preReleaseZkirCrateVersion",
              `String
                (Official_external_contract.selected_zkir_crate ^ " "
               ^ Official_external_contract.pre_release_zkir_crate_version) );
            ( "preReleaseSelectionStatus",
              `String Official_external_contract.pre_release_selection_status );
            ("publicIrSourceTag", `String "ir-source[v2-generic]");
            ("publicInstructionTag", `String "ir-instruction[v2]");
            ("publicJsonVersionRange", `String "2.0..2.1");
            ("textZkirSuffix", `String ".zkir");
            ("sourceMapSuffix", `String ".zkir.map.json");
            ("binaryZkirSuffix", `String ".bzkir");
            ("proverKeySuffix", `String ".prover");
            ("verifierKeySuffix", `String ".verifier");
            ( "acceptedInputExtensions",
              string_list_json [ ".zkir"; ".zkir.map.json"; ".json" ] );
            ( "generatedOutputExtensions",
              string_list_json [ ".zkir"; ".zkir.map.json" ] );
            ( "proofArtifactOutputExtensions",
              string_list_json [ ".bzkir"; ".prover"; ".verifier" ] );
            ( "serializerCliSubcommands",
              string_list_json
                [ "mock-compile"; "mock-compile-many"; "compile"; "compile-many" ]
            );
            ( "managedArtifactDirectories",
              string_list_json [ "compiler"; "contract"; "keys"; "zkir" ] );
            ( "optionalLinterCommand",
              `String "compact-zkir-lint -r <managed-contract>/zkir" );
            ("observedLinterCircuitVersion", `String "v2");
          ] );
      ("officialScope", `String "deterministic-boundary-circuit-v1");
      ("candidateTextFormat", `String "cabol-official-direct-zkir-text-candidate");
      ("candidateAstFormat", `String "cabol-official-direct-zkir-text-ast");
      ( "candidateMapFormat",
        `String "cabol-official-direct-zkir-text-candidate-map" );
      ("candidateArtifactSuffix", `String ".zkir.candidate");
      ("officialArtifactSuffix", `String ".zkir");
      ("candidateIsOfficialZkir", `Bool false);
      ("officialZkir", `Bool false);
      ("rawZkirEmitted", `Bool false);
      ("officialFormatFinalized", `Bool official_format_finalized);
      ("officialGrammarPinned", `Bool official_grammar_pinned);
      (* Lane X: the OCaml JSON→bzkir serializer (Zkir_binary_emit,
         byte-equal to zkir-v2 jsonIrToBinary) is implemented; promotion
         invokes it behind the serializer tool + verified pin gate. *)
      ("officialSerializerImplemented", `Bool true);
      ("officialTextEmissionImplemented", `Bool false);
      ("officialIrSourceJsonWriterImplemented", `Bool true);
      ( "officialIrSourceJsonExternalValidationImplemented",
        `Bool false );
      ( "officialIrSourceJsonCandidateReadyCircuitCount",
        `Int ir_source_ready_count );
      ( "officialIrSourceJsonCandidateContract",
        `String "midnight-zkir-ir-source-json-v2.1" );
      ("readyForOfficialTextEmission", `Bool false);
      ("readyForOfficialZkir", `Bool false);
      ("sourceAstRequired", `Bool true);
      ("deterministicTraversalRequired", `Bool true);
      ("sourceReferenceMapRequired", `Bool true);
      ("payloadValidationRequired", `Bool true);
      ("unsupportedRowsFailClosed", `Bool true);
      ("candidateCircuitCount", `Int (List.length rows));
      ("candidateReadyCircuitCount", `Int ready_count);
      ("candidateBlockedCircuitCount", `Int (List.length rows - ready_count));
      ("officialTextAstBuiltCount", `Int ast_count);
      ("supportedCandidateOpcodes", supported_official_text_opcode_rows ());
      ( "blockers",
        string_list_json
          ([
             "official-zkir-format-unimplemented";
             (* Lane X: the OCaml serializer is implemented
                (Zkir_binary_emit); the serializer entry no longer
                blocks. *)
             "official-zkir-output-validation-unimplemented";
           ]
          @ pin_blockers) );
      ( "requiredBeforeOfficialEmission",
        string_list_json
          [
            "pin-official-zkir-grammar-or-tool-contract";
            "record-official-contract-version-and-instruction-set";
            "record-official-linter-or-serializer-validation-command";
            "implement-official-zkir-serializer";
            "validate-serializer-output-against-official-tooling";
            "define-binary-zkir-and-key-lifecycle";
          ] );
      ( "message",
        `String
          "CABOL has a deterministic official-text candidate AST and untrusted Midnight IrSource JSON candidates for a closed pure-public subset, but it has not validated or promoted official .zkir artifacts by text emission alone. Candidate files under direct-zkir/official-text/ are staging artifacts only." );
    ]

let source_shape_markers_of_text ?(search_index_compacts = []) text =
  let has needle = string_contains ~needle text in
  let references_search_index =
    List.exists
      (fun identifier -> string_references_compact_identifier ~identifier text)
      search_index_compacts
  in
  let add condition marker acc = if condition then marker :: acc else acc in
  []
  |> add (has "__perform_active") "dynamic-perform-marker"
  |> add (has "PERFORM-UNROLL-LIMIT" || has "PERFORM-ZERO-STEP")
       "perform-varying-dynamic"
  |> add (has "PERFORM-UNTIL-UNROLL-LIMIT") "perform-until-dynamic"
  |> add (has "__dynamic_" && has "? false") "nested-exit-dynamic"
  |> add (has "STRING-DELIMITER-RANGE") "string-runtime-delimiter"
  |> add (has "STRING-POINTER-RANGE") "string-pointer"
  |> add (has "UNSTRING-DELIMITER-RANGE") "unstring-delimiter"
  |> add (has "UNSTRING-POINTER-RANGE") "unstring-pointer"
  |> add (has "INSPECT count") "inspect-tallying"
  |> add (has "INSPECT REPLACING") "inspect-replacing"
  |> add references_search_index "search-unrolled"
  |> add (has "?") "finite-conditional-expression"

let source_shape_markers_of_expression ?(search_index_compacts = [])
    (expr : Midnight_ir.expression) =
  source_shape_markers_of_text ~search_index_compacts expr.Midnight_ir.source
  @ source_shape_markers_of_text ~search_index_compacts expr.Midnight_ir.compact

let source_shape_markers_of_reject ?(search_index_compacts = []) code reason =
  source_shape_markers_of_text ~search_index_compacts code
  @
  match reason with
  | None -> []
  | Some reason -> source_shape_markers_of_text ~search_index_compacts reason

let expression_references_any_compact names (expr : Midnight_ir.expression) =
  List.exists
    (fun identifier ->
      string_references_compact_identifier ~identifier expr.Midnight_ir.source
      || string_references_compact_identifier ~identifier expr.Midnight_ir.compact)
    names

let expression_list_references_any_compact names exprs =
  List.exists (expression_references_any_compact names) exprs

let working_target_name working_compacts (expr : Midnight_ir.expression) =
  if string_list_contains expr.Midnight_ir.compact working_compacts then
    Some expr.Midnight_ir.compact
  else None

let add_unique_string value values =
  if string_list_contains value values then values else values @ [ value ]

let remove_string value values =
  List.filter (fun existing -> not (String.equal existing value)) values

let update_branch_merge_state_after_working_assignment working_compacts
    merged_names ~source_refs_merged target =
  match working_target_name working_compacts target with
  | None -> merged_names
  | Some target_name ->
      if source_refs_merged then add_unique_string target_name merged_names
      else remove_string target_name merged_names

let rec branch_assigned_working_names_of_statement working_compacts = function
  | Midnight_ir.Assign { target; disclosure = false; _ } -> (
      match working_target_name working_compacts target with
      | Some name -> [ name ]
      | None -> [])
  | Midnight_ir.HostCall { returning = Some returning; _ } -> (
      match working_target_name working_compacts returning with
      | Some name -> [ name ]
      | None -> [])
  | Midnight_ir.If { then_body; else_body; _ } ->
      branch_assigned_working_names_of_statements working_compacts then_body
      @ branch_assigned_working_names_of_statements working_compacts else_body
      |> unique_strings
  | Midnight_ir.Assign { disclosure = true; _ }
  | Midnight_ir.MapInsert _ | Midnight_ir.Reject _ | Midnight_ir.HostCall _
  | Midnight_ir.Display _ | Midnight_ir.Return _ | Midnight_ir.ExitCircuit _ ->
      []

and branch_assigned_working_names_of_statements working_compacts statements =
  statements
  |> List.concat_map (branch_assigned_working_names_of_statement working_compacts)
  |> unique_strings

let working_assignment_row working_compacts = function
  | Midnight_ir.Assign { target; source; disclosure = false; _ } -> (
      match working_target_name working_compacts target with
      | Some target_name -> Some (target_name, source)
      | None -> None)
  | Midnight_ir.Assign { disclosure = true; _ }
  | Midnight_ir.MapInsert _ | Midnight_ir.Reject _ | Midnight_ir.HostCall _
  | Midnight_ir.Display _ | Midnight_ir.Return _ | Midnight_ir.ExitCircuit _
  | Midnight_ir.If _ ->
      None

let working_assignment_rows working_compacts statements =
  let rec loop acc = function
    | [] -> Some (List.rev acc)
    | Midnight_ir.Display _ :: rest -> loop acc rest
    | statement :: rest -> (
        match working_assignment_row working_compacts statement with
        | Some row -> loop (row :: acc) rest
        | None -> None)
  in
  loop [] statements

let working_assignment_names rows =
  rows |> List.map fst |> List.sort String.compare

let expression_references_other_branch_targets branch_targets target_name source =
  let other_targets = remove_string target_name branch_targets in
  expression_references_any_compact other_targets source

let working_assignment_sources_cross_reference_targets branch_targets rows =
  rows
  |> List.exists (fun (target_name, source) ->
         expression_references_other_branch_targets branch_targets target_name
           source)

let supported_branch_working_merge_names working_compacts then_body else_body =
  match
    ( working_assignment_rows working_compacts then_body,
      working_assignment_rows working_compacts else_body )
  with
  | Some (_ :: _ as then_rows), Some (_ :: _ as else_rows) ->
      let then_names = working_assignment_names then_rows in
      let else_names = working_assignment_names else_rows in
      if
        List.length then_rows = List.length else_rows
        && not (string_list_has_duplicates then_names)
        && not (string_list_has_duplicates else_names)
        && then_names = else_names
        && not
             (working_assignment_sources_cross_reference_targets then_names
                (then_rows @ else_rows))
      then then_names
      else []
  | _ -> []

let mutable_branch_state_merge_marker refs_merged =
  if refs_merged then [ "mutable-branch-state-merge" ] else []

let rec source_shape_markers_of_statement ~working_compacts
    ~search_index_compacts merged_names = function
  | Midnight_ir.Assign { target; source; _ } ->
      let source_refs_merged =
        expression_references_any_compact merged_names source
      in
      ( source_shape_markers_of_expression ~search_index_compacts target
        @ source_shape_markers_of_expression ~search_index_compacts source
        @ mutable_branch_state_merge_marker source_refs_merged,
        update_branch_merge_state_after_working_assignment working_compacts
          merged_names ~source_refs_merged target )
  | Midnight_ir.MapInsert { key; value; _ } ->
      let refs_merged =
        expression_list_references_any_compact merged_names [ key; value ]
      in
      ( source_shape_markers_of_expression ~search_index_compacts key
        @ source_shape_markers_of_expression ~search_index_compacts value
        @ mutable_branch_state_merge_marker refs_merged,
        merged_names )
  | Midnight_ir.If { condition; then_body; else_body; _ } ->
      let then_markers, _then_merged =
        source_shape_markers_of_statements ~working_compacts
          ~search_index_compacts merged_names then_body
      in
      let else_markers, _else_merged =
        source_shape_markers_of_statements ~working_compacts
          ~search_index_compacts merged_names else_body
      in
      let branch_assigned =
        branch_assigned_working_names_of_statements working_compacts
          (then_body @ else_body)
      in
      let supported_branch_assigned =
        supported_branch_working_merge_names working_compacts then_body else_body
      in
      let unsupported_branch_assigned =
        branch_assigned
        |> List.filter (fun name ->
               not (string_list_contains name supported_branch_assigned))
      in
      ( source_shape_markers_of_expression ~search_index_compacts condition
        @ mutable_branch_state_merge_marker
            (expression_references_any_compact merged_names condition)
        @ then_markers @ else_markers,
        unique_strings (merged_names @ unsupported_branch_assigned) )
  | Midnight_ir.Reject { code; reason; _ } ->
      (source_shape_markers_of_reject ~search_index_compacts code reason, merged_names)
  | Midnight_ir.HostCall { args; returning; _ } ->
      let args_ref_merged =
        expression_list_references_any_compact merged_names args
      in
      ( List.concat_map
          (source_shape_markers_of_expression ~search_index_compacts)
          args
        @
        (match returning with
        | None -> []
        | Some returning ->
            source_shape_markers_of_expression ~search_index_compacts returning)
        @ mutable_branch_state_merge_marker args_ref_merged,
        match returning with
        | None -> merged_names
        | Some returning ->
            update_branch_merge_state_after_working_assignment working_compacts
              merged_names ~source_refs_merged:args_ref_merged returning )
  | Midnight_ir.Display { message; _ } ->
      ( source_shape_markers_of_expression ~search_index_compacts message
        @ mutable_branch_state_merge_marker
            (expression_references_any_compact merged_names message),
        merged_names )
  | Midnight_ir.Return { value; _ } ->
      ( source_shape_markers_of_expression ~search_index_compacts value
        @ mutable_branch_state_merge_marker
            (expression_references_any_compact merged_names value),
        merged_names )
  | Midnight_ir.ExitCircuit _ -> ([], merged_names)

and source_shape_markers_of_statements ~working_compacts ~search_index_compacts
    merged_names statements =
  List.fold_left
    (fun (markers, merged_names) statement ->
      let statement_markers, next_merged =
        source_shape_markers_of_statement ~working_compacts
          ~search_index_compacts merged_names statement
      in
      (markers @ statement_markers, next_merged))
    ([], merged_names) statements

let official_ir_source_source_shape_blockers_for_circuit
    ~working_compacts ~search_index_compacts (circuit : Midnight_ir.circuit) =
  let markers, _merged_names =
    source_shape_markers_of_statements ~working_compacts ~search_index_compacts
      [] circuit.Midnight_ir.body
  in
  let markers = unique_strings markers in
  let has marker = string_list_contains marker markers in
  let dynamic_loop =
    has "dynamic-perform-marker" || has "perform-varying-dynamic"
    || has "perform-until-dynamic"
  in
  let add condition blocker acc = if condition then blocker :: acc else acc in
  (* R7-FOLLOWUP (M3 decision, kept refusal at the time): the
     unroll-limit guard trap (If (active && !until) [Reject],
     midnight_ir.ml dynamic_loop_overflow_check) had no IrSource
     lowering, so lifting these two blockers would silently drop the
     overflow trap. R7 GUARD-RANGE (M2+M3) is the allowed revisit: the
     guard now lowers to a genuine conditional assert
     (lower_branch_reject_guard_instruction, M1 abort idiom) and Uint
     +/* are pinned exact-or-abort. The blockers below are KEPT as the
     fail-closed default; they lift only via
     source_shape_blocker_promoted_by_reject_guard (assert actually
     emitted + no branch-arm-shape refusal + otherwise blocker-free).
     Never delete these lines. *)
  []
  |> add (has "perform-varying-dynamic")
       "official-irsource-source-perform-varying-dynamic-unroll-not-lowered"
  |> add (has "perform-until-dynamic")
       "official-irsource-source-perform-until-dynamic-unroll-not-lowered"
  |> add (has "nested-exit-dynamic")
       "official-irsource-source-nested-exit-perform-dynamic-control-not-lowered"
  |> add (has "search-unrolled")
       "official-irsource-source-search-unrolled-control-not-lowered"
  |> add (has "search-unrolled" && has "finite-conditional-expression")
       "official-irsource-source-search-dynamic-table-materialization-not-lowered"
  |> add (has "mutable-branch-state-merge")
       "official-irsource-source-mutable-branch-state-merge-not-lowered"
  |> add (dynamic_loop && has "string-runtime-delimiter")
       "official-irsource-source-dynamic-string-runtime-delimiter-not-lowered"
  |> add (dynamic_loop && has "string-pointer")
       "official-irsource-source-dynamic-string-pointer-not-lowered"
  |> add (dynamic_loop && has "unstring-delimiter")
       "official-irsource-source-dynamic-unstring-delimiter-not-lowered"
  |> add (dynamic_loop && has "unstring-pointer")
       "official-irsource-source-dynamic-unstring-pointer-not-lowered"
  |> add (dynamic_loop && has "inspect-tallying")
       "official-irsource-source-dynamic-inspect-tallying-not-lowered"
  |> add (dynamic_loop && has "inspect-replacing")
       "official-irsource-source-dynamic-inspect-replacing-not-lowered"
  |> unique_strings

let official_ir_source_source_shape_blockers_by_circuit (ir : Midnight_ir.t) =
  let working_compacts =
    ir.Midnight_ir.declarations
    |> List.filter_map (fun (decl : Midnight_ir.declaration) ->
           match decl.Midnight_ir.storage with
           | Midnight_ir.Working -> Some decl.Midnight_ir.compact_name
           | Midnight_ir.Ledger | Midnight_ir.Witness | Midnight_ir.Linkage -> None)
  in
  let search_index_compacts =
    ir.Midnight_ir.synthetic_values
    |> List.filter_map (fun value ->
           match value.Midnight_ir.synthetic_kind with
           | Midnight_ir.OccursIndex -> Some value.Midnight_ir.synthetic_compact_name
           | Midnight_ir.LoopTemp -> None)
  in
  ir.Midnight_ir.circuits
  |> List.map (fun (circuit : Midnight_ir.circuit) ->
         ( circuit.Midnight_ir.compact_name,
           official_ir_source_source_shape_blockers_for_circuit
             ~working_compacts ~search_index_compacts circuit ))

let official_text_json
    ?ir_minor
    ?ir_major
    ?official_serializer_pin
    ?(source_encoder_input = "contract.direct-zkir-encoder-input.json")
    ?(source_official_emitter = "contract.direct-zkir-official-emitter.json")
    ?(source_official_emitter_map =
      "contract.direct-zkir-official-emitter.map.json") ir =
  let encoder_input = Direct_zkir_encoder_input.to_yojson ir in
  let model = model_of_encoder_input ~source_encoder_input encoder_input in
  let contract = Option.value model.contract ~default:"<unknown-contract>" in
  let source_shape_blockers_by_circuit =
    official_ir_source_source_shape_blockers_by_circuit ir
  in
  let search_index_compacts =
    ir.Midnight_ir.synthetic_values
    |> List.filter_map (fun value ->
           match value.Midnight_ir.synthetic_kind with
           | Midnight_ir.OccursIndex ->
               Some value.Midnight_ir.synthetic_compact_name
           | Midnight_ir.LoopTemp -> None)
  in
  let source_shape_blockers_for_circuit circuit =
    match circuit.compact_name with
    | None -> []
    | Some compact_name ->
        Option.value
          (List.assoc_opt compact_name source_shape_blockers_by_circuit)
          ~default:[]
  in
  (* Lane S: ledger cell order is declaration order (verified against
     compactc layout; same rule Lane R uses). compact_name -> cell index. *)
  let ledger_cells =
    ir.Midnight_ir.declarations
    |> List.filter (fun (decl : Midnight_ir.declaration) ->
           decl.Midnight_ir.storage = Midnight_ir.Ledger)
    |> List.mapi (fun index (decl : Midnight_ir.declaration) ->
           (decl.Midnight_ir.compact_name, index))
  in
  let rows =
    List.map
      (fun circuit ->
        circuit_official_text_candidate_json ?ir_minor ?ir_major ~contract ~source_official_emitter
          ~search_index_compacts
          ~source_shape_blockers:(source_shape_blockers_for_circuit circuit)
          ~ledger_cells circuit)
      model.circuits
  in
  let ast_circuits = official_text_ast_circuits rows in
  let files = official_text_candidate_file_rows rows in
  let map_files = official_text_candidate_map_file_rows rows in
  let ir_source_files = official_ir_source_candidate_file_rows rows in
  let ir_source_map_files = official_ir_source_candidate_map_file_rows rows in
  let serializer_contract =
    official_serializer_contract_json ?official_serializer_pin rows
  in
  `Assoc
    [
      ("format", `String "cabol-official-direct-zkir-text-candidate");
      ("version", `Int 1);
      ("target", `String "MIDNIGHT-ZKIR-V1");
      ("status", `String (official_text_status rows));
      ("artifactKind", `String "cabol-official-direct-text-candidate");
      ("officialZkir", `Bool false);
      ("rawZkirEmitted", `Bool false);
      ("officialFormatFinalized", `Bool false);
      ("officialSerializerContract", serializer_contract);
      ( "officialSerializerContractStatus",
        field_or_null "status" serializer_contract );
      ( "officialSerializerBlockers",
        field_or_null "blockers" serializer_contract );
      ( "officialSerializerPinStatus",
        field_or_null "pinStatus" serializer_contract );
      ( "officialSerializerPinDecisionStatus",
        field_or_null "pinDecisionStatus" serializer_contract );
      ( "serializerPinProvided",
        field_or_null "serializerPinProvided" serializer_contract );
      ( "serializerPinValidationStatus",
        field_or_null "serializerPinValidationStatus" serializer_contract );
      ( "serializerPinValidationFailures",
        field_or_null "serializerPinValidationFailures" serializer_contract );
      ( "serializerPinValidShape",
        field_or_null "serializerPinValidShape" serializer_contract );
      ( "serializerPinVerifiedOfficial",
        field_or_null "serializerPinVerifiedOfficial" serializer_contract );
      ( "providedSerializerPinContract",
        field_or_null "providedSerializerPinContract" serializer_contract );
      ( "providedSerializerPinContractVersion",
        field_or_null "providedSerializerPinContractVersion" serializer_contract );
      ( "providedSerializerPinKind",
        field_or_null "providedSerializerPinKind" serializer_contract );
      ( "pinnedOfficialSerializerContract",
        field_or_null "pinnedOfficialContract" serializer_contract );
      ( "pinnedOfficialSerializerContractVersion",
        field_or_null "pinnedOfficialContractVersion" serializer_contract );
      ( "pinnedOfficialSourceUri",
        field_or_null "pinnedOfficialSourceUri" serializer_contract );
      ( "pinnedOfficialContentDigest",
        field_or_null "pinnedOfficialContentDigest" serializer_contract );
      ( "pinnedOfficialSourceRepositoryRef",
        field_or_null "pinnedOfficialSourceRepositoryRef" serializer_contract );
      ( "pinnedOfficialCrateName",
        field_or_null "pinnedOfficialCrateName" serializer_contract );
      ( "pinnedOfficialCrateVersion",
        field_or_null "pinnedOfficialCrateVersion" serializer_contract );
      ( "pinnedOfficialIrFormat",
        field_or_null "pinnedOfficialIrFormat" serializer_contract );
      ( "officialTextGrammarVersion",
        field_or_null "officialTextGrammarVersion" serializer_contract );
      ( "officialZkirInstructionSetVersion",
        field_or_null "officialZkirInstructionSetVersion" serializer_contract );
      ( "pinnedOfficialBinaryToolName",
        field_or_null "pinnedOfficialBinaryToolName" serializer_contract );
      ( "pinnedOfficialSupportedCliSubcommands",
        field_or_null "pinnedOfficialSupportedCliSubcommands"
          serializer_contract );
      ( "pinnedOfficialAcceptedInputExtensions",
        field_or_null "pinnedOfficialAcceptedInputExtensions"
          serializer_contract );
      ( "pinnedOfficialGeneratedOutputExtensions",
        field_or_null "pinnedOfficialGeneratedOutputExtensions"
          serializer_contract );
      ( "candidateIsOfficialZkir",
        field_or_null "candidateIsOfficialZkir" serializer_contract );
      ( "officialGrammarPinned",
        field_or_null "officialGrammarPinned" serializer_contract );
      ( "officialSerializerImplemented",
        field_or_null "officialSerializerImplemented" serializer_contract );
      ( "officialIrSourceJsonWriterImplemented",
        field_or_null "officialIrSourceJsonWriterImplemented"
          serializer_contract );
      ( "officialIrSourceJsonExternalValidationImplemented",
        field_or_null "officialIrSourceJsonExternalValidationImplemented"
          serializer_contract );
      ( "officialIrSourceJsonCandidateReadyCircuitCount",
        field_or_null "officialIrSourceJsonCandidateReadyCircuitCount"
          serializer_contract );
      ( "officialIrSourceJsonCandidateContract",
        field_or_null "officialIrSourceJsonCandidateContract"
          serializer_contract );
      ("officialTextAstBuiltCount", `Int (List.length ast_circuits));
      ("officialTextAstCircuits", string_list_json ast_circuits);
      ("officialTextCandidateEmitted", `Bool (files <> []));
      ( "officialIrSourceJsonCandidateEmitted",
        `Bool (ir_source_files <> []) );
      ("sourceEncoderInput", `String source_encoder_input);
      ("sourceOfficialEmitter", `String source_official_emitter);
      ("sourceOfficialEmitterMap", `String source_official_emitter_map);
      ("contract", opt_string_json model.contract);
      ( "officialTextCandidateFiles",
        `List (List.map (fun (_circuit, path, _content) -> `String path) files)
      );
      ( "officialTextCandidateMapFiles",
        `List
          (List.map (fun (_circuit, path, _content) -> `String path) map_files)
      );
      ( "officialTextCandidateCircuits",
        string_list_json (List.map (fun (circuit, _path, _content) -> circuit) files)
      );
      ( "officialIrSourceJsonCandidateFiles",
        `List
          (List.map
             (fun (_circuit, path, _content) -> `String path)
             ir_source_files) );
      ( "officialIrSourceJsonCandidateMapFiles",
        `List
          (List.map
             (fun (_circuit, path, _content) -> `String path)
             ir_source_map_files) );
      ( "officialIrSourceJsonCandidateCircuits",
        string_list_json
          (List.map
             (fun (circuit, _path, _content) -> circuit)
             ir_source_files) );
      ("circuits", `List rows);
      ( "message",
        `String
          "CABOL emitted validator-gated official-direct text candidates for pure-public circuits. These candidates are not official Midnight ZKIR and do not replace Compact-generated .zkir/.bzkir artifacts." );
    ]

let map_lookup_evidence_lowering_summary_json text =
  let evidence_rows =
    assoc_list "circuits" text
    |> List.concat_map (fun circuit ->
           let circuit_name =
             Option.value (assoc_string "compactName" circuit)
               ~default:"<unknown-circuit>"
           in
           let validation =
             field_or_null "officialIrSourceJsonCandidateValidation" circuit
           in
           assoc_list "mapLookupEvidenceLowering" validation
           |> List.map (fun row -> (circuit_name, row)))
  in
  let blockers =
    evidence_rows
    |> List.concat_map (fun (_circuit, row) ->
           assoc_string_list "candidateBlockers" row)
    |> List.sort_uniq String.compare
  in
  let circuits =
    evidence_rows
    |> List.map fst |> List.sort_uniq String.compare
  in
  let blocked_count =
    evidence_rows
    |> List.filter (fun (_circuit, row) ->
           match assoc_string "loweringStatus" row with
           | Some status -> String.starts_with ~prefix:"blocked-" status
           | None -> false)
    |> List.length
  in
  let preview_row (circuit, row) =
    `Assoc
      [
        ("circuit", `String circuit);
        ("instructionId", field_or_null "instructionId" row);
        ("wireOpcode", field_or_null "wireOpcode" row);
        ("loweringKind", field_or_null "loweringKind" row);
        ("loweringStatus", field_or_null "loweringStatus" row);
        ("proofInputPolicy", field_or_null "proofInputPolicy" row);
        ("transcriptBound", field_or_null "transcriptBound" row);
        ( "transcriptBindingMechanism",
          field_or_null "transcriptBindingMechanism" row );
        ("mapReadOpProgram", field_or_null "mapReadOpProgram" row);
        ( "mapReadPublicInputOrder",
          field_or_null "mapReadPublicInputOrder" row );
        ("mapReadKeyDisclosed", field_or_null "mapReadKeyDisclosed" row);
        ("mapWireLedgerBacked", field_or_null "mapWireLedgerBacked" row);
        ("mapType", field_or_null "mapType" row);
        ("declaredKeyType", field_or_null "declaredKeyType" row);
        ("declaredValueType", field_or_null "declaredValueType" row);
        ("keyType", field_or_null "keyType" row);
        ("valueType", field_or_null "valueType" row);
        ("duplicateKeyPolicyStatus",
          field_or_null "duplicateKeyPolicyStatus" row );
        ("adapterBoundEvidence", field_or_null "adapterBoundEvidence" row);
        ("requiredEvidence", field_or_null "requiredEvidence" row);
        ("candidateBlockers", field_or_null "candidateBlockers" row);
      ]
  in
  `Assoc
    [
      ("format", `String "cabol-map-lookup-evidence-lowering-summary");
      ("version", `Int 1);
      ("target", `String "MIDNIGHT-ZKIR-V1");
      ("status", `String (if evidence_rows = [] then "absent" else "present"));
      ("officialZkirPromoted", `Bool false);
      ("rowCount", `Int (List.length evidence_rows));
      ("blockedRowCount", `Int blocked_count);
      ("circuits", string_list_json circuits);
      ("candidateBlockerCount", `Int (List.length blockers));
      ("candidateBlockers", string_list_json blockers);
      ("rows", `List (List.map preview_row evidence_rows));
      ( "promotionPolicy",
        `String "fail-closed-until-official-map-membership-semantics" );
    ]

let official_text_summary_json
    ?(artifact = "contract.direct-zkir-official-text.json") text =
  `Assoc
    [
      ("format", `String "cabol-official-direct-zkir-text-candidate-summary");
      ("version", `Int 1);
      ("artifact", `String artifact);
      ("status", field_or_null "status" text);
      ("officialZkir", field_or_null "officialZkir" text);
      ("rawZkirEmitted", field_or_null "rawZkirEmitted" text);
      ("officialFormatFinalized", field_or_null "officialFormatFinalized" text);
      ( "officialSerializerContract",
        field_or_null "officialSerializerContract" text );
      ( "officialSerializerContractStatus",
        field_or_null "officialSerializerContractStatus" text );
      ( "officialSerializerBlockers",
        field_or_null "officialSerializerBlockers" text );
      ( "officialSerializerPinStatus",
        field_or_null "officialSerializerPinStatus" text );
      ( "officialSerializerPinDecisionStatus",
        field_or_null "officialSerializerPinDecisionStatus" text );
      ( "serializerPinProvided",
        field_or_null "serializerPinProvided" text );
      ( "serializerPinValidationStatus",
        field_or_null "serializerPinValidationStatus" text );
      ( "serializerPinValidationFailures",
        field_or_null "serializerPinValidationFailures" text );
      ( "serializerPinValidShape",
        field_or_null "serializerPinValidShape" text );
      ( "serializerPinVerifiedOfficial",
        field_or_null "serializerPinVerifiedOfficial" text );
      ( "providedSerializerPinContract",
        field_or_null "providedSerializerPinContract" text );
      ( "providedSerializerPinContractVersion",
        field_or_null "providedSerializerPinContractVersion" text );
      ( "providedSerializerPinKind",
        field_or_null "providedSerializerPinKind" text );
      ( "pinnedOfficialSerializerContract",
        field_or_null "pinnedOfficialSerializerContract" text );
      ( "pinnedOfficialSerializerContractVersion",
        field_or_null "pinnedOfficialSerializerContractVersion" text );
      ( "pinnedOfficialSourceUri",
        field_or_null "pinnedOfficialSourceUri" text );
      ( "pinnedOfficialContentDigest",
        field_or_null "pinnedOfficialContentDigest" text );
      ( "pinnedOfficialSourceRepositoryRef",
        field_or_null "pinnedOfficialSourceRepositoryRef" text );
      ( "pinnedOfficialCrateName",
        field_or_null "pinnedOfficialCrateName" text );
      ( "pinnedOfficialCrateVersion",
        field_or_null "pinnedOfficialCrateVersion" text );
      ( "pinnedOfficialIrFormat",
        field_or_null "pinnedOfficialIrFormat" text );
      ( "officialTextGrammarVersion",
        field_or_null "officialTextGrammarVersion" text );
      ( "officialZkirInstructionSetVersion",
        field_or_null "officialZkirInstructionSetVersion" text );
      ( "pinnedOfficialBinaryToolName",
        field_or_null "pinnedOfficialBinaryToolName" text );
      ( "pinnedOfficialSupportedCliSubcommands",
        field_or_null "pinnedOfficialSupportedCliSubcommands" text );
      ( "pinnedOfficialAcceptedInputExtensions",
        field_or_null "pinnedOfficialAcceptedInputExtensions" text );
      ( "pinnedOfficialGeneratedOutputExtensions",
        field_or_null "pinnedOfficialGeneratedOutputExtensions" text );
      ("candidateIsOfficialZkir", field_or_null "candidateIsOfficialZkir" text);
      ("officialGrammarPinned", field_or_null "officialGrammarPinned" text);
      ( "officialSerializerImplemented",
        field_or_null "officialSerializerImplemented" text );
      ( "officialIrSourceJsonWriterImplemented",
        field_or_null "officialIrSourceJsonWriterImplemented" text );
      ( "officialIrSourceJsonExternalValidationImplemented",
        field_or_null "officialIrSourceJsonExternalValidationImplemented" text );
      ( "officialIrSourceJsonCandidateReadyCircuitCount",
        field_or_null "officialIrSourceJsonCandidateReadyCircuitCount" text );
      ( "officialIrSourceJsonCandidateContract",
        field_or_null "officialIrSourceJsonCandidateContract" text );
      ( "officialTextAstBuiltCount",
        field_or_null "officialTextAstBuiltCount" text );
      ("officialTextAstCircuits", field_or_null "officialTextAstCircuits" text);
      ( "officialTextCandidateEmitted",
        field_or_null "officialTextCandidateEmitted" text );
      ( "officialIrSourceJsonCandidateEmitted",
        field_or_null "officialIrSourceJsonCandidateEmitted" text );
      ( "officialTextCandidateCircuits",
        field_or_null "officialTextCandidateCircuits" text );
      ( "officialIrSourceJsonCandidateCircuits",
        field_or_null "officialIrSourceJsonCandidateCircuits" text );
      ( "officialTextCandidateFiles",
        field_or_null "officialTextCandidateFiles" text );
      ( "officialTextCandidateMapFiles",
        field_or_null "officialTextCandidateMapFiles" text );
      ( "officialIrSourceJsonCandidateFiles",
        field_or_null "officialIrSourceJsonCandidateFiles" text );
      ( "officialIrSourceJsonCandidateMapFiles",
        field_or_null "officialIrSourceJsonCandidateMapFiles" text );
      ( "mapLookupEvidenceLoweringSummary",
        map_lookup_evidence_lowering_summary_json text );
    ]

let official_text_candidate_files ir =
  official_text_json ir |> assoc_list "circuits"
  |> official_text_candidate_file_rows

let official_text_candidate_map_files ir =
  official_text_json ir |> assoc_list "circuits"
  |> official_text_candidate_map_file_rows

let official_ir_source_candidate_files ?ir_minor ?ir_major ir =
  official_text_json ?ir_minor ?ir_major ir |> assoc_list "circuits"
  |> official_ir_source_candidate_file_rows

let official_ir_source_candidate_map_files ?ir_minor ?ir_major ir =
  official_text_json ?ir_minor ?ir_major ir |> assoc_list "circuits"
  |> official_ir_source_candidate_map_file_rows

let render_official_text ?ir_minor ?ir_major ?official_serializer_pin ?source_encoder_input
    ?source_official_emitter ?source_official_emitter_map ir =
  official_text_json ?ir_minor ?ir_major ?official_serializer_pin ?source_encoder_input
    ?source_official_emitter ?source_official_emitter_map ir
  |> Midnight_ir.pp_json
