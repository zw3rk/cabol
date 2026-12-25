open Cabol_common.Ast

module Frontend_validator = Cabol_validation.Validator

type compile_result = {
  ir : Midnight_ir.t;
  compact_source : string;
  diagnostics : Midnight_ir.diagnostic list;
  artifact_manifest : string;
  output_dir : string;
}

type toolchain_report = {
  diagnostic : Midnight_ir.diagnostic option;
  manifest : Yojson.Safe.t;
}

type backend_mode =
  | Compact_managed_zkir
  | Experimental_direct_handoff
  | Official_direct_zkir

let midnight_abi_version = "cabol-midnight-abi-v1"

let midnight_abi_schema_version = 3

let midnight_abi_artifact_name = "contract.midnight-abi.json"

let official_proof_runner_replay_artifact_name =
  "contract.midnight-proof-runner-replay.json"

(* M47: this used to be a private hand-rolled SHA-256 (~130 lines) with
   only circular test coverage; it now delegates to the canonical
   digestif-backed implementation in Cabol_common.Sha256. *)
let sha256_hex input = Cabol_common.Sha256.hex_string input

let official_proof_tool_env_var = "CABOL_MIDNIGHT_OFFICIAL_PROOF_TOOL"

let official_proof_tool_version_arg_env_var =
  "CABOL_MIDNIGHT_OFFICIAL_PROOF_TOOL_VERSION_ARG"

let official_proof_tool_default_version_arg = "--version"

let official_proof_tool_contract_pin_env_var =
  "CABOL_MIDNIGHT_OFFICIAL_PROOF_TOOL_CONTRACT_PIN"

let official_proof_runner_env_var = "CABOL_MIDNIGHT_OFFICIAL_PROOF_RUNNER"

let official_proof_runner_version_arg_env_var =
  "CABOL_MIDNIGHT_OFFICIAL_PROOF_RUNNER_VERSION_ARG"

let official_proof_runner_default_version_arg = "--version"

let official_proof_runner_replay_input_env_var =
  "CABOL_MIDNIGHT_OFFICIAL_REPLAY_INPUT"

let official_proof_runner_contract_verified_env_var =
  "CABOL_MIDNIGHT_OFFICIAL_PROOF_RUNNER_CONTRACT_VERIFIED"

let official_proof_runner_contract_pin_env_var =
  "CABOL_MIDNIGHT_OFFICIAL_PROOF_RUNNER_CONTRACT_PIN"

let official_proof_runner_contract_name_env_var =
  "CABOL_MIDNIGHT_OFFICIAL_PROOF_RUNNER_CONTRACT_NAME"

let official_proof_runner_contract_version_env_var =
  "CABOL_MIDNIGHT_OFFICIAL_PROOF_RUNNER_CONTRACT_VERSION"

let official_proof_runner_contract_authority_env_var =
  "CABOL_MIDNIGHT_OFFICIAL_PROOF_RUNNER_CONTRACT_AUTHORITY"

let official_serializer_tool_env_var =
  "CABOL_MIDNIGHT_OFFICIAL_SERIALIZER_TOOL"

let official_serializer_tool_version_arg_env_var =
  "CABOL_MIDNIGHT_OFFICIAL_SERIALIZER_TOOL_VERSION_ARG"

let official_serializer_tool_default_version_arg = "--version"

let backend_mode_name = function
  | Compact_managed_zkir -> "compact-managed-zkir"
  | Experimental_direct_handoff -> "experimental-direct-handoff"
  | Official_direct_zkir -> "official-direct-zkir"

let direct_backend_mode_name = "experimental-direct-handoff"

let default_backend_mode = Official_direct_zkir

(* FLIP (user-directed 2026-10-02, "Flip; then verify/confirm!"): the
   default Midnight backend is now Official_direct_zkir. This supersedes
   the 2026-10-01 "default stays" decision below. Evidence basis: G5
   preprod direct cycle PASS (c17b9c1a5), R7-on-direct IrSource Ready
   (170908eb4), Lane X (b9562d6b8), Lane S (2a4e131b5), Lane V parity
   (34a72438e), G4 devnet cycle (3c6f8ea71). Compact_managed_zkir stays
   selectable and unchanged as the reference route; per-compile trust
   in official artifacts is still gated by official_direct_success
   (serializer promotion + proof-tool lifecycle + verified proof-runner
   replay + digest binding). Prior note, kept for provenance — Lane X
   item 4: official-direct-zkir was promoted to a selectable backend
   mode (controller decision APPROVED, WO 2026-10-01) with the default
   staying Compact_managed_zkir. *)
let supported_backend_modes =
  [ Compact_managed_zkir; Experimental_direct_handoff; Official_direct_zkir ]

let unavailable_backend_modes = []

let backend_mode_status = function
  | Compact_managed_zkir | Experimental_direct_handoff | Official_direct_zkir
    ->
      "selected"

let effective_backend_mode = function
  | Compact_managed_zkir -> Some Compact_managed_zkir
  | Experimental_direct_handoff -> Some Experimental_direct_handoff
  | Official_direct_zkir -> Some Official_direct_zkir

let backend_mode_status_for_compile ~official_direct_success:_ backend_mode =
  backend_mode_status backend_mode

let effective_backend_mode_for_compile ~official_direct_success:_ backend_mode =
  effective_backend_mode backend_mode

let supported_backend_modes_for_compile ~official_direct_success:_ =
  supported_backend_modes

let unavailable_backend_modes_for_compile ~official_direct_success:_ =
  unavailable_backend_modes

let official_direct_available_for_compile ~backend_mode
    ~official_direct_success =
  backend_mode = Official_direct_zkir && official_direct_success

type generated_artifacts = {
  compiler_files : string list;
  contract_files : string list;
  direct_zkir_files : string list;
  keys_files : string list;
  zkir_files : string list;
}

let ensure_dir path =
  let rec loop path =
    if path = "" || path = Filename.dirname path then ()
    else if Sys.file_exists path then ()
    else (
      loop (Filename.dirname path);
      Unix.mkdir path 0o755)
  in
  loop path

let write_file path content =
  ensure_dir (Filename.dirname path);
  let oc = open_out path in
  Fun.protect
    ~finally:(fun () -> close_out_noerr oc)
    (fun () -> output_string oc content)

let command_exists exe =
  Sys.command
    (Printf.sprintf "command -v %s >/dev/null 2>&1" (Filename.quote exe))
  = 0

let normalized_command_opt = function
  | Some value ->
      let value = String.trim value in
      if value = "" then None else Some value
  | _ -> None

let configured_command name = normalized_command_opt (Sys.getenv_opt name)

let configured_bool name =
  match normalized_command_opt (Sys.getenv_opt name) with
  | Some value -> (
      match String.lowercase_ascii value with
      | "1" | "true" | "yes" | "on" -> true
      | _ -> false)
  | None -> false

let env_is_set name =
  match Sys.getenv_opt name with
  | Some "" | None -> false
  | Some _ -> true

let option_string_json = function Some value -> `String value | None -> `Null

let option_int_json = function Some value -> `Int value | None -> `Null

let option_bool_json = function Some value -> `Bool value | None -> `Null

let directory_exists path = Sys.file_exists path && Sys.is_directory path

let relative_path ~root path =
  (* DEF-E-16: a trailing separator on root (e.g. `-o build/`) made the
     prefix carry a doubled separator that Filename.concat never emits, so
     every path came back unstripped and required-artifact accounting read
     the wrong names after a successful toolchain run. Strip all trailing
     separators (keeping a bare "/" as the single separator). *)
  let dir_sep = Filename.dir_sep in
  let sep_len = String.length dir_sep in
  let rec strip r =
    let n = String.length r in
    if
      n > 1 && n >= sep_len && String.sub r (n - sep_len) sep_len = dir_sep
    then strip (String.sub r 0 (n - sep_len))
    else r
  in
  let root = strip root in
  let prefix =
    (* a bare "/" is already the single separator *)
    if root = "/" then dir_sep else root ^ dir_sep
  in
  let prefix_len = String.length prefix in
  if String.length path >= prefix_len && String.sub path 0 prefix_len = prefix
  then String.sub path prefix_len (String.length path - prefix_len)
  else path

let files_under ~root subdir =
  let base = Filename.concat root subdir in
  let rec collect dir =
    Sys.readdir dir |> Array.to_list |> List.sort String.compare
    |> List.concat_map (fun entry ->
         let path = Filename.concat dir entry in
         if Sys.is_directory path then collect path
         else [ relative_path ~root path ])
  in
  if directory_exists base then collect base else []

let generated_artifacts output_dir =
  {
    compiler_files = files_under ~root:output_dir "compiler";
    contract_files = files_under ~root:output_dir "contract";
    direct_zkir_files = files_under ~root:output_dir "direct-zkir";
    keys_files = files_under ~root:output_dir "keys";
    zkir_files = files_under ~root:output_dir "zkir";
  }

let string_list_json values =
  `List (List.map (fun value -> `String value) values)

let backend_mode_list_json modes =
  `List (List.map (fun mode -> `String (backend_mode_name mode)) modes)

let backend_mode_opt_json = function
  | None -> `Null
  | Some mode -> `String (backend_mode_name mode)

let official_external_contract_decision_json =
  Official_external_contract.decision_json

let official_direct_generation_decision_json =
  `Assoc
    [
      ("format", `String "cabol-official-direct-generation-decision");
      ("version", `Int 1);
      ("target", `String "MIDNIGHT-ZKIR-V1");
      ("decisionStatus", `String "decided");
      ( "decision",
        `String "hybrid-cabol-text-serializer-delegated-proof-artifacts" );
      ( "primaryTextZkirPath",
        `String "cabol-owned-official-zkir-text-serializer" );
      ( "primaryBinaryAndKeyPath",
        `String "delegated-official-midnight-zkir-tool" );
      ( "compactToolchainRole",
        (* FLIP 2026-10-02: compact-managed is the selectable reference
           route; official-direct-zkir is the default. *)
        `String "reference-route" );
      ( "fallbackPolicy",
        `String "compact-managed-zkir-reference-only-no-official-success" );
      ( "libraryBindingPolicy",
        `String
          "allowed-only-if-it-implements-the-same-versioned-tool-contract" );
      ( "officialTextGate",
        `String "official-zkir-grammar-or-serializer-contract-pinned" );
      ( "proofToolGate",
        `String
          "official-tool-version-probed-and-required-outputs-validated" );
      ( "proofRunnerGate",
        `String
          "official-proof-artifacts-version-probed-runner-and-replay-inputs-validated"
      );
      ( "versionProbePolicy",
        `String "probe-before-invocation-after-official-serializer-ready" );
      ( "externalContractDecision",
        official_external_contract_decision_json );
      ( "commandContract",
        `Assoc
          [
            ("kind", `String "external-command-or-library-binding");
            ("commandEnvVar", `String official_proof_tool_env_var);
            ( "versionArgEnvVar",
              `String official_proof_tool_version_arg_env_var );
            ( "defaultVersionArgument",
              `String official_proof_tool_default_version_arg );
            ( "configuredCommandMeaning",
              `String
                "official Midnight ZKIR proof artifact generator consuming CABOL official .zkir text and ABI metadata" );
          ] );
      ( "proofRunnerCommandContract",
        `Assoc
          [
            ("kind", `String "external-command-or-library-binding");
            ("commandEnvVar", `String official_proof_runner_env_var);
            ( "versionArgEnvVar",
              `String official_proof_runner_version_arg_env_var );
            ( "replayInputEnvVar",
              `String official_proof_runner_replay_input_env_var );
            ( "contractPinEnvVar",
              `String official_proof_runner_contract_pin_env_var );
            ( "contractVerifiedEnvVar",
              `String official_proof_runner_contract_verified_env_var );
            ( "contractNameEnvVar",
              `String official_proof_runner_contract_name_env_var );
            ( "contractVersionEnvVar",
              `String official_proof_runner_contract_version_env_var );
            ( "contractAuthorityEnvVar",
              `String official_proof_runner_contract_authority_env_var );
            ( "defaultVersionArgument",
              `String official_proof_runner_default_version_arg );
            ( "configuredCommandMeaning",
              `String
                "official Midnight proof runner consuming CABOL ABI, current official proof artifacts, and explicit replay input values" );
            ( "contractVerificationPolicy",
              `String
                "official success requires a valid official proof-runner pin; the legacy boolean flag is reported but not trusted" );
          ] );
      ( "requiredInputs",
        string_list_json
          [
            "official-zkir-text";
            "official-zkir-source-map";
            "midnight-abi";
            "proof-plan";
          ] );
      (* Lane X item 2: the tool owns keys only; bzkir is a
         serializer-owned input to the tool invocation. *)
      ( "requiredOutputs",
        string_list_json [ "prover-key"; "verifier-key" ] );
      ( "serializerOwnedOutputs",
        string_list_json [ "binary-zkir" ] );
      ( "artifactSuffixes",
        `Assoc
          [
            ("textZkir", `String ".zkir");
            ("binaryZkir", `String ".bzkir");
            ("proverKey", `String ".prover");
            ("verifierKey", `String ".verifier");
            ("sourceMap", `String ".zkir.map.json");
          ] );
      ( "determinismExpectations",
        string_list_json
          [
            "same official text zkir and abi inputs produce byte-stable proof artifacts for a pinned tool version";
            "all output files are written under direct-zkir/official/";
            "CABOL records byte length and digest before trusting any official output";
            "stale or pre-existing official outputs are never trusted for the current compile";
          ] );
      ( "errorClassification",
        `Assoc
          [
            ("sourceAndLowering", `String "compile");
            ("adapterInputs", `String "input-adapter");
            ("witnessReturns", `String "proof-setup");
            ("officialTextSerialization", `String "official-zkir-serializer");
            ("toolDiscovery", `String "official-proof-tool-discovery");
            ("toolVersionProbe", `String "official-proof-tool-version");
            ( "proofArtifactLifecycle",
              `String "official-proof-artifact-lifecycle" );
            ("proofGeneration", `String "proof-generation");
            ("contractReject", `String "contract-reject");
            ("verification", `String "verifier-reject");
          ] );
      ( "publicDocsEvidence",
        `Assoc
          [
            ( "compactCompileArtifacts",
              `String
                "Midnight docs describe compact compile as producing zkir/, keys/, contract/, and compiler/ artifacts." );
            ( "proofServerRole",
              `String
                "Midnight docs describe the local proof server as required for local transaction proof generation." );
          ] );
    ]

let backend_mode_policy_json ?(official_direct_success = false) requested_mode =
  let official_direct_available =
    official_direct_available_for_compile ~backend_mode:requested_mode
      ~official_direct_success
  in
  `Assoc
    [
      ("format", `String "cabol-midnight-backend-mode-policy");
      ("version", `Int 1);
      ("target", `String "MIDNIGHT-ZKIR-V1");
      ("requestedMode", `String (backend_mode_name requested_mode));
      ( "status",
        `String
          (backend_mode_status_for_compile ~official_direct_success
             requested_mode) );
      ( "effectiveMode",
        backend_mode_opt_json
          (effective_backend_mode_for_compile ~official_direct_success
             requested_mode) );
      ("defaultMode", `String (backend_mode_name default_backend_mode));
      ( "supportedModes",
        backend_mode_list_json
          (supported_backend_modes_for_compile ~official_direct_success) );
      ( "unavailableModes",
        backend_mode_list_json
          (unavailable_backend_modes_for_compile ~official_direct_success) );
      ("officialDirectAvailable", `Bool official_direct_available);
      ("compactManagedAvailable", `Bool true);
      ("experimentalDirectHandoffAvailable", `Bool true);
      ("officialDirectGenerationDecision", official_direct_generation_decision_json);
      ("selectionSource", `String "compiler-api");
      ( "message",
        `String
          (match requested_mode with
          | Compact_managed_zkir ->
              "CABOL uses Compact-managed ZKIR/key generation as the default Midnight backend while experimental direct handoff artifacts are emitted for analysis."
          | Experimental_direct_handoff ->
              "CABOL emits experimental direct-ZKIR handoff artifacts for analysis; they are not official Midnight ZKIR and rawZkirEmitted remains false."
          | Official_direct_zkir ->
              if official_direct_success then
                "official-direct-zkir is selected for this compile because official text/source-map, binary ZKIR, keys, replay input validation, proof generation, and verifier acceptance all passed under verified contracts."
              else
                "official-direct-zkir is selected for this compile but official artifacts were not trusted because the serializer/key/proof-runner gate chain did not fully pass. Supported subset: transcript-path circuits proven through proof-server 8.0.3 (Lane S/G4 evidence); legacy-path carve-outs for map inserts and index-access-over-transcript; map membership (MZK-K, upstream-blocked) and R7 unrolled loops (CURRENT-LIMITATIONS §6) stay open.") );
    ]

let bytes_length_of_compact_type compact_type =
  if
    String.length compact_type >= 8
    && String.sub compact_type 0 6 = "Bytes<"
    && compact_type.[String.length compact_type - 1] = '>'
  then
    try
      Some
        (String.sub compact_type 6 (String.length compact_type - 7)
        |> int_of_string)
    with _ -> None
  else None

let exact_byte_length_json compact_type =
  match bytes_length_of_compact_type compact_type with
  | None -> `Null
  | Some n -> `Int n

let compact_type_starts_with compact_type prefix =
  let prefix_len = String.length prefix in
  String.length compact_type >= prefix_len
  && String.sub compact_type 0 prefix_len = prefix

let uint_bits_of_compact_type compact_type =
  let prefix = "Uint<" in
  let prefix_len = String.length prefix in
  if
    String.length compact_type > prefix_len
    && String.sub compact_type 0 prefix_len = prefix
    && compact_type.[String.length compact_type - 1] = '>'
  then
    try
      let bits =
        String.sub compact_type prefix_len
          (String.length compact_type - prefix_len - 1)
        |> int_of_string
      in
      if bits > 0 then Some bits else None
    with _ -> None
  else None

(* DEF-E-19: byte widths are source-controlled (PIC X(N)); above this cap
   the widths metadata is no longer meaningful and constructing it would
   dominate the compile, so it degrades to "no widths". *)
let proof_field_width_cap = 1_048_576

let repeat_int count value =
  (* iterative: the previous non-tail recursion overflowed the stack on
     source-controlled widths (PIC X(100000000) ≈ 3.2M frames) *)
  let rec build acc remaining =
    if remaining <= 0 then acc else build (value :: acc) (remaining - 1)
  in
  build [] count

let proof_field_byte_widths_for_bytes width =
  if width <= 0 then None
  else if width > proof_field_width_cap then None
  else if width <= 31 then Some [ width ]
  else
    let full_chunks = width / 31 in
    let remainder = width mod 31 in
    Some
      ((if remainder = 0 then [] else [ remainder ])
      @ repeat_int full_chunks 31)

let proof_field_byte_widths_for_compact_type compact_type =
  match bytes_length_of_compact_type compact_type with
  | Some width -> proof_field_byte_widths_for_bytes width
  | None -> (
      match uint_bits_of_compact_type compact_type with
      | Some bits when bits mod 8 = 0 -> Some [ bits / 8 ]
      | Some _ -> None
      | None when String.equal compact_type "Boolean" -> Some [ 1 ]
      | None when String.equal compact_type "Field" -> Some [ 32 ]
      | None -> None)

let proof_field_byte_widths_json compact_type =
  match proof_field_byte_widths_for_compact_type compact_type with
  | Some widths -> `List (List.map (fun width -> `Int width) widths)
  | None -> `Null

let semantic_value_digest_algorithm =
  "sha256-normalized-proof-output-value-fingerprint-v1"

let semantic_value_digest = sha256_hex

let vector_element_type compact_type =
  let prefix = "Vector<" in
  let prefix_len = String.length prefix in
  if
    String.length compact_type > prefix_len
    && String.sub compact_type 0 prefix_len = prefix
    && compact_type.[String.length compact_type - 1] = '>'
  then
    Some
      (String.sub compact_type prefix_len
         (String.length compact_type - prefix_len - 1)
      |> String.trim)
  else None

let boundary_kind compact_type =
  if compact_type_starts_with compact_type "Bytes<" then "bytes"
  else if compact_type_starts_with compact_type "Uint<" then "uint"
  else if String.equal compact_type "Boolean" then "boolean"
  else if String.equal compact_type "Field" then "field"
  else if compact_type_starts_with compact_type "Map<" then "map"
  else if Option.is_some (vector_element_type compact_type) then "vector"
  else if String.equal compact_type "[]" then "unit"
  else "unknown"

let byte_length_policy_json usage compact_type =
  match bytes_length_of_compact_type compact_type with
  | None -> `Null
  | Some _ ->
      `String
        (match usage with
        | Some OctetVector -> "exact"
        | _ -> "max")

let minimum_integer_json compact_type =
  if compact_type_starts_with compact_type "Uint<" then `Int 0 else `Null

let field_payload_required_json compact_type =
  `Bool (String.equal compact_type "Field")

let abi_boundary_fields ?usage compact_type =
  let vector_element_type = vector_element_type compact_type in
  [
    ("boundaryKind", `String (boundary_kind compact_type));
    ("byteLengthPolicy", byte_length_policy_json usage compact_type);
    ("minimumInteger", minimum_integer_json compact_type);
    ("fieldPayloadRequired", field_payload_required_json compact_type);
    ( "vectorElementType",
      match vector_element_type with
      | None -> `Null
      | Some element_type -> `String element_type );
    ( "vectorElementKind",
      match vector_element_type with
      | None -> `Null
      | Some element_type -> `String (boundary_kind element_type) );
  ]
  @ Field_policy.boundary_metadata_fields ?usage compact_type

let compact_type_of_map_type = function
  | MapBytestring -> "Bytes<32>"
  | MapInteger -> "Uint<64>"
  | MapData -> "Field"

let usage_of_map_type = function
  | MapBytestring -> Some OctetVector
  | MapInteger -> None
  | MapData -> Some Data

let map_component_boundary_json map_type =
  let compact_type = compact_type_of_map_type map_type in
  `Assoc
    ([
       ("mapType", `String (Midnight_ir.map_type_to_string map_type));
       ("compactType", `String compact_type);
       ("exactByteLength", exact_byte_length_json compact_type);
     ]
    @ abi_boundary_fields ?usage:(usage_of_map_type map_type) compact_type)

let map_boundary_json (map_decl : map_decl) =
  `Assoc
    [
      ("key", map_component_boundary_json map_decl.key_type);
      ("value", map_component_boundary_json map_decl.value_type);
    ]

let generated_artifacts_to_yojson artifacts =
  `Assoc
    [
      ("compiler", string_list_json artifacts.compiler_files);
      ("contract", string_list_json artifacts.contract_files);
      ("directZkir", string_list_json artifacts.direct_zkir_files);
      ("keys", string_list_json artifacts.keys_files);
      ("zkir", string_list_json artifacts.zkir_files);
    ]

let has_artifact paths expected =
  paths |> List.exists (fun path -> String.equal path expected)

let artifact_is_nonempty ~output_dir path =
  let full_path = Filename.concat output_dir path in
  try (Unix.stat full_path).Unix.st_size > 0 with _ -> false

let artifact_size ~output_dir path =
  let full_path = Filename.concat output_dir path in
  try
    let stat = Unix.stat full_path in
    if stat.Unix.st_kind = Unix.S_REG then Some stat.Unix.st_size else None
  with _ -> None

let artifact_digest ~output_dir path =
  let full_path = Filename.concat output_dir path in
  let timings = Phase_timings.from_env () in
  try
    let stat = Unix.stat full_path in
    if stat.Unix.st_kind = Unix.S_REG then
      Some
        (Phase_timings.with_phase timings Artifact_md5
           (fun () -> Digest.file full_path)
        |> Digest.to_hex)
    else None
  with _ -> None

let file_sha256_digest path =
  let timings = Phase_timings.from_env () in
  try
    let stat = Unix.stat path in
    if stat.Unix.st_kind = Unix.S_REG then
      Some
        (Phase_timings.with_phase timings File_sha256_read (fun () ->
           let ic = open_in_bin path in
           Fun.protect
             ~finally:(fun () -> close_in_noerr ic)
             (fun () -> really_input_string ic (in_channel_length ic)))
        |> fun contents ->
        Phase_timings.with_phase timings File_sha256_hash
          (fun () -> sha256_hex contents))
    else None
  with _ -> None

let artifact_sha256_digest ~output_dir path =
  file_sha256_digest (Filename.concat output_dir path)

let artifact_status_json ~output_dir path =
  let byte_length = artifact_size ~output_dir path in
  let content_digest = artifact_digest ~output_dir path in
  `Assoc
    [
      ("path", `String path);
      ("present", `Bool (byte_length <> None));
      ( "byteLength",
        match byte_length with Some size -> `Int size | None -> `Null );
      ( "nonEmpty",
        `Bool
          (match byte_length with Some size -> size > 0 | None -> false) );
      ( "contentDigest",
        match content_digest with
        | Some digest -> `String digest
        | None -> `Null );
      ( "digestAlgorithm",
        match content_digest with
        | Some _ -> `String "md5"
        | None -> `Null );
    ]

let artifact_sha256_status_json ~output_dir path =
  let byte_length = artifact_size ~output_dir path in
  let content_digest = artifact_sha256_digest ~output_dir path in
  `Assoc
    [
      ("path", `String path);
      ("present", `Bool (byte_length <> None));
      ( "byteLength",
        match byte_length with Some size -> `Int size | None -> `Null );
      ( "nonEmpty",
        `Bool
          (match byte_length with Some size -> size > 0 | None -> false) );
      ( "contentDigest",
        match content_digest with
        | Some digest -> `String digest
        | None -> `Null );
      ( "digestAlgorithm",
        match content_digest with
        | Some _ -> `String "sha256"
        | None -> `Null );
    ]

let artifact_status_with_expected_json ~output_dir ~content path =
  let expected_digest = Digest.string content |> Digest.to_hex in
  match artifact_status_json ~output_dir path with
  | `Assoc fields ->
      let actual_digest =
        match List.assoc_opt "contentDigest" fields with
        | Some (`String digest) -> Some digest
        | _ -> None
      in
      `Assoc
        (fields
        @ [
            ("expectedContentDigest", `String expected_digest);
            ("expectedDigestAlgorithm", `String "md5");
            ( "matchesExpectedContentDigest",
              `Bool
                (match actual_digest with
                | Some actual -> String.equal actual expected_digest
                | None -> false) );
          ])
  | status -> status

type direct_zkir_rendered_artifacts = {
  plan : string;
  boundary : string;
  draft : string;
  wire_program : string;
  encoder_input : string;
  official_emitter : string;
  official_emitter_map : string;
  official_text : string;
  raw_preview : string;
  raw_encoder : string;
  raw_text : string;
  raw_artifact : string;
  comparison : string;
}

type direct_zkir_sidecar_files = {
  raw_preview_files : (string * string * string) list;
  raw_preview_map_files : (string * string * string) list;
  raw_preview_program_files : (string * string * string) list;
  raw_encoder_files : (string * string * string) list;
  official_text_candidate_files : (string * string * string) list;
  official_text_candidate_map_files : (string * string * string) list;
  official_ir_source_candidate_files : (string * string * string) list;
  official_ir_source_candidate_map_files : (string * string * string) list;
  raw_text_candidate_files : (string * string * string) list;
  raw_text_candidate_map_files : (string * string * string) list;
  raw_artifact_files : (string * string * string) list;
  raw_artifact_map_files : (string * string * string) list;
}

let direct_zkir_artifact_expected_contents rendered =
  [
    ("contract.direct-zkir-plan.json", rendered.plan);
    ("contract.direct-zkir-boundary.json", rendered.boundary);
    ("contract.direct-zkir-draft.json", rendered.draft);
    ("contract.direct-zkir-wire-program.json", rendered.wire_program);
    ("contract.direct-zkir-encoder-input.json", rendered.encoder_input);
    ( "contract.direct-zkir-official-emitter.json",
      rendered.official_emitter );
    ( "contract.direct-zkir-official-emitter.map.json",
      rendered.official_emitter_map );
    ("contract.direct-zkir-official-text.json", rendered.official_text);
    ("contract.direct-zkir-raw-preview.json", rendered.raw_preview);
    ("contract.direct-zkir-raw-encoder.json", rendered.raw_encoder);
    ("contract.direct-zkir-raw-text.json", rendered.raw_text);
    ("contract.direct-zkir-raw-artifact.json", rendered.raw_artifact);
    ("contract.direct-zkir-comparison.json", rendered.comparison);
  ]

let direct_zkir_artifact_statuses_json ~output_dir expected_contents =
  `List
    (List.map
       (fun (path, content) ->
         artifact_status_with_expected_json ~output_dir ~content path)
       expected_contents)

let assoc name = function
  | `Assoc fields -> List.assoc_opt name fields
  | _ -> None

let assoc_string name json =
  match assoc name json with Some (`String value) -> Some value | _ -> None

let assoc_bool name json =
  match assoc name json with Some (`Bool value) -> value | _ -> false

let assoc_int name json =
  match assoc name json with Some (`Int value) -> value | _ -> 0

let assoc_list name json =
  match assoc name json with Some (`List values) -> values | _ -> []

let parse_artifact_json text = Yojson.Safe.from_string text

let direct_zkir_sidecar_files_from_json ~encoder_input_json
    ~official_text_json ~raw_preview_json ~raw_encoder_json ~raw_text_json
    ~raw_artifact_json =
  let source_plan = "contract.direct-zkir-plan.json" in
  let source_draft = "contract.direct-zkir-draft.json" in
  let source_wire_program = "contract.direct-zkir-wire-program.json" in
  let source_encoder_input = "contract.direct-zkir-encoder-input.json" in
  let source_raw_preview = "contract.direct-zkir-raw-preview.json" in
  let source_raw_encoder = "contract.direct-zkir-raw-encoder.json" in
  let source_raw_text = "contract.direct-zkir-raw-text.json" in
  let source_boundary = "contract.direct-zkir-boundary.json" in
  let encoder_circuit_rows = assoc_list "circuits" encoder_input_json in
  let raw_preview_rows = assoc_list "circuits" raw_preview_json in
  let raw_encoder_rows = assoc_list "circuits" raw_encoder_json in
  let raw_text_rows = assoc_list "circuits" raw_text_json in
  let raw_artifact_rows = assoc_list "circuits" raw_artifact_json in
  let contract json =
    Option.value (assoc_string "contract" json) ~default:"<unknown>"
  in
  let raw_preview_files =
    Direct_zkir_raw_preview.preview_file_rows raw_preview_rows
  in
  let raw_preview_map_files =
    Direct_zkir_raw_preview.preview_map_file_rows ~source_plan ~source_draft
      ~source_wire_program ~source_encoder_input
      (contract raw_preview_json) encoder_circuit_rows raw_preview_rows
  in
  let raw_preview_program_files =
    Direct_zkir_raw_preview.preview_program_file_rows ~source_plan
      ~source_draft ~source_wire_program ~source_encoder_input
      (contract raw_preview_json) encoder_circuit_rows raw_preview_rows
  in
  let raw_encoder_files =
    Direct_zkir_raw_encoder.raw_encoder_file_rows ~source_plan ~source_draft
      ~source_wire_program ~source_encoder_input ~source_raw_preview
      (contract raw_encoder_json) raw_encoder_rows
  in
  let official_text_rows = assoc_list "circuits" official_text_json in
  let official_text_candidate_files =
    Direct_zkir_emit.official_text_candidate_file_rows official_text_rows
  in
  let official_text_candidate_map_files =
    Direct_zkir_emit.official_text_candidate_map_file_rows official_text_rows
  in
  let official_ir_source_candidate_files =
    Direct_zkir_emit.official_ir_source_candidate_file_rows official_text_rows
  in
  let official_ir_source_candidate_map_files =
    Direct_zkir_emit.official_ir_source_candidate_map_file_rows
      official_text_rows
  in
  let raw_text_candidate_files =
    Direct_zkir_raw_text.raw_text_candidate_file_rows raw_text_rows
  in
  let raw_text_candidate_map_files =
    Direct_zkir_raw_text.raw_text_candidate_map_file_rows ~source_plan
      ~source_draft ~source_wire_program ~source_encoder_input
      ~source_raw_preview ~source_raw_encoder
      (contract raw_text_json) raw_text_rows
  in
  let raw_artifact_files =
    Direct_zkir_raw_artifact.raw_artifact_file_rows raw_artifact_rows
  in
  let raw_artifact_map_files =
    Direct_zkir_raw_artifact.raw_artifact_map_file_rows ~source_raw_text
      ~source_boundary (contract raw_artifact_json) raw_artifact_rows
  in
  {
    raw_preview_files;
    raw_preview_map_files;
    raw_preview_program_files;
    raw_encoder_files;
    official_text_candidate_files;
    official_text_candidate_map_files;
    official_ir_source_candidate_files;
    official_ir_source_candidate_map_files;
    raw_text_candidate_files;
    raw_text_candidate_map_files;
    raw_artifact_files;
    raw_artifact_map_files;
  }

let field_or_null name json = Option.value (assoc name json) ~default:`Null

let bool_field_or_default name ~default json =
  match field_or_null name json with `Bool value -> value | _ -> default

let nested_list_count object_field list_field json =
  match assoc object_field json with
  | Some object_json -> List.length (assoc_list list_field object_json)
  | None -> 0

let local_proof_return_value_present json =
  match assoc "localProofOutputs" json with
  | Some outputs -> (
      match assoc "returnValue" outputs with
      | Some return_value -> assoc_bool "present" return_value
      | None -> false)
  | None -> false

let project_fields names = function
  | `Assoc fields ->
      `Assoc
        (names
        |> List.map (fun name ->
               (name, Option.value (List.assoc_opt name fields) ~default:`Null)))
  | _ -> `Assoc []

let count_json_rows pred rows =
  List.fold_left (fun count row -> if pred row then count + 1 else count) 0 rows

let sum_json_int name rows =
  List.fold_left (fun sum row -> sum + assoc_int name row) 0 rows

let circuit_compact_names rows =
  rows |> List.filter_map (assoc_string "compactName")

let direct_handoff_ready row =
  assoc_bool "eligible" row && assoc_bool "draftReady" row
  && assoc_bool "wireProgramReady" row
  && assoc_bool "rawPreviewReady" row
  && assoc_bool "rawEncoderReady" row
  && assoc_bool "rawTextCandidateReady" row
  && assoc_bool "rawArtifactReady" row
  && assoc_bool "rawArtifactBoundaryMetadataPresent" row
  && assoc_bool "directSidecarsMatchDigests" row
  && assoc_bool "directPayloadDigestIntegrity" row
  && assoc_bool "directSourceInstructionRefIntegrity" row

let direct_handoff_circuit_summary row =
  let ready = direct_handoff_ready row in
  match row with
  | `Assoc _ ->
      `Assoc
        [
          ("sourceName", field_or_null "sourceName" row);
          ("compactName", field_or_null "compactName" row);
          ("eligible", `Bool (assoc_bool "eligible" row));
          ("directReadyForHandoff", `Bool ready);
          ("handoffBlockState", field_or_null "comparisonState" row);
          ("comparisonResult", field_or_null "comparisonResult" row);
          ("managedReferenceKind", field_or_null "managedReferenceKind" row);
          ("requiredForProof", `Bool (assoc_bool "requiredForProof" row));
          ( "rawArtifactProofRequired",
            field_or_null "rawArtifactProofRequired" row );
          ( "rawArtifactProofSurface",
            field_or_null "rawArtifactProofSurface" row );
          ( "rawArtifactProofArtifactPolicy",
            field_or_null "rawArtifactProofArtifactPolicy" row );
          ("draftReady", `Bool (assoc_bool "draftReady" row));
          ("wireProgramReady", `Bool (assoc_bool "wireProgramReady" row));
          ("rawPreviewReady", `Bool (assoc_bool "rawPreviewReady" row));
          ("rawEncoderReady", `Bool (assoc_bool "rawEncoderReady" row));
          ( "rawTextCandidateReady",
            `Bool (assoc_bool "rawTextCandidateReady" row) );
          ("rawArtifactReady", `Bool (assoc_bool "rawArtifactReady" row));
          ( "rawArtifactBoundaryMetadataPresent",
            `Bool (assoc_bool "rawArtifactBoundaryMetadataPresent" row) );
          ( "rawArtifactPublicInputBoundaryCount",
            field_or_null "rawArtifactPublicInputBoundaryCount" row );
          ( "rawArtifactLedgerReadBoundaryCount",
            field_or_null "rawArtifactLedgerReadBoundaryCount" row );
          ( "rawArtifactLedgerWriteBoundaryCount",
            field_or_null "rawArtifactLedgerWriteBoundaryCount" row );
          ( "rawArtifactWitnessCallbackCount",
            field_or_null "rawArtifactWitnessCallbackCount" row );
          ( "rawArtifactWitnessCallbackArgumentWireCount",
            field_or_null "rawArtifactWitnessCallbackArgumentWireCount" row );
          ( "rawArtifactWitnessCallbackReturnWireCount",
            field_or_null "rawArtifactWitnessCallbackReturnWireCount" row );
          ( "rawArtifactWitnessStorageWireCount",
            field_or_null "rawArtifactWitnessStorageWireCount" row );
          ( "rawArtifactLocalProofEntryArgumentCount",
            field_or_null "rawArtifactLocalProofEntryArgumentCount" row );
          ( "rawArtifactLocalProofLedgerSnapshotCount",
            field_or_null "rawArtifactLocalProofLedgerSnapshotCount" row );
          ( "rawArtifactLocalProofWitnessReturnCount",
            field_or_null "rawArtifactLocalProofWitnessReturnCount" row );
          ( "rawArtifactLocalProofLedgerWriteCount",
            field_or_null "rawArtifactLocalProofLedgerWriteCount" row );
          ( "rawArtifactLocalProofReturnValuePresent",
            `Bool (assoc_bool "rawArtifactLocalProofReturnValuePresent" row) );
          ( "rawArtifactReturnBoundaryPresent",
            `Bool (assoc_bool "rawArtifactReturnBoundaryPresent" row) );
          ( "rawArtifactRejectionPointCount",
            field_or_null "rawArtifactRejectionPointCount" row );
          ( "rawArtifactDisplayDiagnosticCount",
            field_or_null "rawArtifactDisplayDiagnosticCount" row );
          ( "directSidecarsMatchDigests",
            `Bool (assoc_bool "directSidecarsMatchDigests" row) );
          ( "directPayloadDigestIntegrity",
            `Bool (assoc_bool "directPayloadDigestIntegrity" row) );
          ( "rawPreviewPayloadDigestsMatchPayloads",
            `Bool (assoc_bool "rawPreviewPayloadDigestsMatchPayloads" row) );
          ( "rawEncoderPayloadDigestsMatchPayloads",
            `Bool (assoc_bool "rawEncoderPayloadDigestsMatchPayloads" row) );
          ( "rawTextCandidatePayloadDigestsMatchPayloads",
            `Bool
              (assoc_bool "rawTextCandidatePayloadDigestsMatchPayloads" row)
          );
          ( "rawArtifactPayloadDigestsMatchPayloads",
            `Bool (assoc_bool "rawArtifactPayloadDigestsMatchPayloads" row) );
          ( "directPayloadDigestsMatchPayloads",
            `Bool (assoc_bool "directPayloadDigestsMatchPayloads" row) );
          ( "rawArtifactSourceInstructionRefExpectedCount",
            field_or_null "rawArtifactSourceInstructionRefExpectedCount" row );
          ( "rawArtifactSourceInstructionRefCount",
            field_or_null "rawArtifactSourceInstructionRefCount" row );
          ( "rawArtifactSourceInstructionRefsComplete",
            `Bool (assoc_bool "rawArtifactSourceInstructionRefsComplete" row)
          );
          ( "wireProgramSourceInstructionRefExpectedCount",
            field_or_null "wireProgramSourceInstructionRefExpectedCount" row );
          ( "wireProgramSourceInstructionRefCount",
            field_or_null "wireProgramSourceInstructionRefCount" row );
          ( "wireProgramSourceInstructionRefsComplete",
            `Bool (assoc_bool "wireProgramSourceInstructionRefsComplete" row)
          );
          ( "directSourceInstructionRefsComplete",
            `Bool (assoc_bool "directSourceInstructionRefsComplete" row) );
          ( "directSourceInstructionRefsMatch",
            `Bool (assoc_bool "directSourceInstructionRefsMatch" row) );
          ( "directSourceInstructionRefsMatchWireProgram",
            `Bool
              (assoc_bool "directSourceInstructionRefsMatchWireProgram" row)
          );
          ( "directSourceInstructionRefIntegrity",
            `Bool (assoc_bool "directSourceInstructionRefIntegrity" row) );
        ]
  | _ ->
      `Assoc
        [
          ("eligible", `Bool false);
          ("directReadyForHandoff", `Bool false);
        ]

let raw_artifact_validation_fields raw_artifact =
  let validation =
    Option.value (assoc "directRawArtifactValidation" raw_artifact) ~default:`Null
  in
  let validation_field name = field_or_null name validation in
  [
    ("rawArtifactStatus", field_or_null "status" raw_artifact);
    ( "directRawArtifactEmitted",
      field_or_null "directRawArtifactEmitted" raw_artifact );
    ( "directRawArtifactReadyForHandoff",
      validation_field "readyForDirectRawArtifact" );
    ( "directRawArtifactCircuitCount",
      validation_field "directRawArtifactCircuitCount" );
    ( "directRawArtifactPayloadDigestExpectedCount",
      validation_field "directRawArtifactPayloadDigestExpectedCount" );
    ( "directRawArtifactPayloadDigestCount",
      validation_field "directRawArtifactPayloadDigestCount" );
    ( "directRawArtifactPayloadDigestCompleteCircuitCount",
      validation_field "directRawArtifactPayloadDigestCompleteCircuitCount" );
    ( "directRawArtifactPayloadDigestsComplete",
      validation_field "directRawArtifactPayloadDigestsComplete" );
    ( "directRawArtifactPayloadDigestPayloadMatchCircuitCount",
      validation_field "directRawArtifactPayloadDigestPayloadMatchCircuitCount"
    );
    ( "directRawArtifactPayloadDigestsMatchPayloads",
      validation_field "directRawArtifactPayloadDigestsMatchPayloads" );
    ( "directRawArtifactPayloadDigestRawEncoderMatchCircuitCount",
      validation_field
        "directRawArtifactPayloadDigestRawEncoderMatchCircuitCount" );
    ( "directRawArtifactPayloadDigestsMatchRawEncoder",
      validation_field "directRawArtifactPayloadDigestsMatchRawEncoder" );
    ( "directRawArtifactBoundaryMetadataCompleteCircuitCount",
      validation_field "directRawArtifactBoundaryMetadataCompleteCircuitCount"
    );
    ( "directRawArtifactBoundaryMetadataPresent",
      validation_field "directRawArtifactBoundaryMetadataPresent" );
    ( "directRawArtifactSourceInstructionRefCount",
      validation_field "directRawArtifactSourceInstructionRefCount" );
    ( "directRawArtifactWireProgramSourceInstructionRefCount",
      validation_field "directRawArtifactWireProgramSourceInstructionRefCount"
    );
    ( "directRawArtifactSourceInstructionRefCompleteCircuitCount",
      validation_field
        "directRawArtifactSourceInstructionRefCompleteCircuitCount" );
    ( "directRawArtifactWireProgramSourceInstructionRefCompleteCircuitCount",
      validation_field
        "directRawArtifactWireProgramSourceInstructionRefCompleteCircuitCount"
    );
    ( "directRawArtifactSourceInstructionRefsComplete",
      validation_field "directRawArtifactSourceInstructionRefsComplete" );
    ( "directRawArtifactSourceInstructionRefWireMatchCircuitCount",
      validation_field
        "directRawArtifactSourceInstructionRefWireMatchCircuitCount" );
    ( "directRawArtifactSourceInstructionRefsMatchWireProgram",
      validation_field
        "directRawArtifactSourceInstructionRefsMatchWireProgram" );
  ]

let direct_zkir_handoff_manifest_summary_json ~raw_artifact comparison =
  let circuits = assoc_list "circuits" comparison in
  let eligible row = assoc_bool "eligible" row in
  let ready row = direct_handoff_ready row in
  let eligible_count = count_json_rows eligible circuits in
  let handoff_ready_count = count_json_rows ready circuits in
  let handoff_blocked_count = eligible_count - handoff_ready_count in
  let handoff_status =
    if eligible_count = 0 then "no-direct-eligible-circuits"
    else if handoff_ready_count = eligible_count then
      "ready-for-experimental-handoff"
    else if handoff_ready_count > 0 then "partial-experimental-handoff"
    else "blocked-before-experimental-handoff"
  in
  let eligible_rows = List.filter eligible circuits in
  let ready_rows = List.filter ready circuits in
  let blocked_rows =
    List.filter (fun row -> eligible row && not (ready row)) circuits
  in
  `Assoc
    ([
      ("format", `String "cabol-direct-zkir-handoff-manifest-summary");
      ("version", `Int 1);
      ("target", `String "MIDNIGHT-ZKIR-V1");
      ("stage", `String "experimental-raw-artifact");
      ("artifact", `String "contract.direct-zkir-raw-artifact.json");
      ("comparisonArtifact", `String "contract.direct-zkir-comparison.json");
      ("officialZkir", `Bool false);
      ("rawZkirEmitted", field_or_null "rawZkirEmitted" comparison);
      ("managedReferenceRequiredForHandoff", `Bool false);
      ("status", `String handoff_status);
      ("comparisonStatus", field_or_null "status" comparison);
      ("eligibleCircuitCount", `Int eligible_count);
      ( "ineligibleCircuitCount",
        `Int (List.length circuits - eligible_count) );
      ("handoffReadyCircuitCount", `Int handoff_ready_count);
      ("handoffBlockedCircuitCount", `Int handoff_blocked_count);
      ( "draftReadyCircuitCount",
        `Int (count_json_rows (assoc_bool "draftReady") eligible_rows) );
      ( "wireProgramReadyCircuitCount",
        `Int
          (count_json_rows (assoc_bool "wireProgramReady") eligible_rows) );
      ( "rawPreviewReadyCircuitCount",
        `Int
          (count_json_rows (assoc_bool "rawPreviewReady") eligible_rows) );
      ( "rawEncoderReadyCircuitCount",
        `Int
          (count_json_rows (assoc_bool "rawEncoderReady") eligible_rows) );
      ( "rawTextCandidateReadyCircuitCount",
        `Int
          (count_json_rows
             (assoc_bool "rawTextCandidateReady")
             eligible_rows) );
      ( "rawArtifactReadyCircuitCount",
        `Int
          (count_json_rows (assoc_bool "rawArtifactReady") eligible_rows) );
      ( "rawArtifactBoundaryMetadataReadyCircuitCount",
        `Int
          (count_json_rows
             (assoc_bool "rawArtifactBoundaryMetadataPresent")
             eligible_rows) );
      ( "rawArtifactProvableZkirCircuitCount",
        `Int
          (count_json_rows
             (fun row ->
               match assoc_string "rawArtifactProofSurface" row with
               | Some value -> String.equal value "provable-zkir"
               | None -> false)
             circuits) );
      ( "rawArtifactPureRuntimeCircuitCount",
        `Int
          (count_json_rows
             (fun row ->
               match assoc_string "rawArtifactProofSurface" row with
               | Some value -> String.equal value "pure-runtime"
               | None -> false)
             circuits) );
      ( "rawArtifactImpureWitnessRuntimeCircuitCount",
        `Int
          (count_json_rows
             (fun row ->
               match assoc_string "rawArtifactProofSurface" row with
               | Some value -> String.equal value "impure-witness-runtime"
               | None -> false)
             circuits) );
      ( "rawArtifactRejectionPointCount",
        `Int (sum_json_int "rawArtifactRejectionPointCount" eligible_rows) );
      ( "rawArtifactDisplayDiagnosticCount",
        `Int
          (sum_json_int "rawArtifactDisplayDiagnosticCount" eligible_rows) );
      ( "rawArtifactPublicInputBoundaryCount",
        `Int (sum_json_int "rawArtifactPublicInputBoundaryCount" circuits) );
      ( "rawArtifactLedgerReadBoundaryCount",
        `Int (sum_json_int "rawArtifactLedgerReadBoundaryCount" circuits) );
      ( "rawArtifactLedgerWriteBoundaryCount",
        `Int (sum_json_int "rawArtifactLedgerWriteBoundaryCount" circuits) );
      ( "rawArtifactWitnessCallbackCount",
        `Int (sum_json_int "rawArtifactWitnessCallbackCount" circuits) );
      ( "rawArtifactWitnessCallbackArgumentWireCount",
        `Int
          (sum_json_int "rawArtifactWitnessCallbackArgumentWireCount" circuits)
      );
      ( "rawArtifactWitnessCallbackReturnWireCount",
        `Int
          (sum_json_int "rawArtifactWitnessCallbackReturnWireCount" circuits)
      );
      ( "rawArtifactWitnessStorageWireCount",
        `Int (sum_json_int "rawArtifactWitnessStorageWireCount" circuits) );
      ( "rawArtifactLocalProofEntryArgumentCount",
        `Int
          (sum_json_int "rawArtifactLocalProofEntryArgumentCount" circuits) );
      ( "rawArtifactLocalProofLedgerSnapshotCount",
        `Int
          (sum_json_int "rawArtifactLocalProofLedgerSnapshotCount" circuits) );
      ( "rawArtifactLocalProofWitnessReturnCount",
        `Int
          (sum_json_int "rawArtifactLocalProofWitnessReturnCount" circuits) );
      ( "rawArtifactLocalProofLedgerWriteCount",
        `Int
          (sum_json_int "rawArtifactLocalProofLedgerWriteCount" circuits) );
      ( "rawArtifactLocalProofReturnValuePresentCount",
        `Int
          (count_json_rows
             (assoc_bool "rawArtifactLocalProofReturnValuePresent")
             circuits) );
      ( "sidecarIntegrityReadyCircuitCount",
        `Int
          (count_json_rows
             (assoc_bool "directSidecarsMatchDigests")
             eligible_rows) );
      ( "payloadDigestIntegrityReadyCircuitCount",
        `Int
          (count_json_rows
             (assoc_bool "directPayloadDigestIntegrity")
             eligible_rows) );
      ( "payloadDigestPayloadMatchReadyCircuitCount",
        `Int
          (count_json_rows
             (assoc_bool "directPayloadDigestsMatchPayloads")
             eligible_rows) );
      ( "rawPreviewPayloadDigestPayloadMatchReadyCircuitCount",
        `Int
          (count_json_rows
             (assoc_bool "rawPreviewPayloadDigestsMatchPayloads")
             eligible_rows) );
      ( "rawEncoderPayloadDigestPayloadMatchReadyCircuitCount",
        `Int
          (count_json_rows
             (assoc_bool "rawEncoderPayloadDigestsMatchPayloads")
             eligible_rows) );
      ( "rawTextCandidatePayloadDigestPayloadMatchReadyCircuitCount",
        `Int
          (count_json_rows
             (assoc_bool "rawTextCandidatePayloadDigestsMatchPayloads")
             eligible_rows) );
      ( "rawArtifactPayloadDigestPayloadMatchReadyCircuitCount",
        `Int
          (count_json_rows
             (assoc_bool "rawArtifactPayloadDigestsMatchPayloads")
             eligible_rows) );
      ( "wireProgramSourceInstructionRefReadyCircuitCount",
        `Int
          (count_json_rows
             (assoc_bool "wireProgramSourceInstructionRefsComplete")
             eligible_rows) );
      ( "sourceInstructionRefWireMatchReadyCircuitCount",
        `Int
          (count_json_rows
             (assoc_bool "directSourceInstructionRefsMatchWireProgram")
             eligible_rows) );
      ( "sourceInstructionRefIntegrityReadyCircuitCount",
        `Int
          (count_json_rows
             (assoc_bool "directSourceInstructionRefIntegrity")
             eligible_rows) );
      ("handoffReadyCircuits", string_list_json (circuit_compact_names ready_rows));
      ( "handoffBlockedCircuits",
        string_list_json (circuit_compact_names blocked_rows) );
      ("circuitResults", `List (List.map direct_handoff_circuit_summary circuits));
    ]
    @ raw_artifact_validation_fields raw_artifact)

let official_direct_comparison_gate_json comparison =
  let proof_circuits =
    match field_or_null "proofCircuits" comparison with
    | `List rows ->
        rows
        |> List.filter_map (function `String circuit -> Some circuit | _ -> None)
    | _ -> []
  in
  let proof_circuit_count = List.length proof_circuits in
  let comparison_summary = field_or_null "comparisonSummary" comparison in
  let byte_available_count =
    assoc_int "byteComparisonAvailableCount" comparison_summary
  in
  let byte_match_count =
    assoc_int "byteComparisonMatchCount" comparison_summary
  in
  let byte_mismatch_count =
    assoc_int "byteComparisonMismatchCount" comparison_summary
  in
  let release_available_count =
    assoc_int "releaseEligibleByteComparisonAvailableCount" comparison_summary
  in
  let release_match_count =
    assoc_int "releaseEligibleByteComparisonMatchCount" comparison_summary
  in
  let release_ineligible_match_count =
    assoc_int "releaseIneligibleByteComparisonMatchCount" comparison_summary
  in
  let controlled_reference_match_count =
    assoc_int "controlledReferenceByteMatchCount" comparison_summary
  in
  let compact_managed_reference_match_count =
    assoc_int "compactManagedReferenceByteMatchCount" comparison_summary
  in
  let official_direct_reference_match_count =
    assoc_int "officialDirectReferenceByteMatchCount" comparison_summary
  in
  let byte_comparison_status =
    if proof_circuit_count = 0 then "not-required-no-proof-circuits"
    else if byte_mismatch_count > 0 then
      "blocked-compact-direct-byte-mismatch"
    else if
      byte_match_count = proof_circuit_count
      && byte_available_count = proof_circuit_count
    then "compact-direct-byte-comparison-passed"
    else if byte_available_count = 0 then "comparison-evidence-unavailable"
    else "compact-direct-byte-comparison-incomplete"
  in
  let status =
    if proof_circuit_count = 0 then "not-required-no-proof-circuits"
    else if byte_mismatch_count > 0 then
      "blocked-compact-direct-byte-mismatch"
    else if
      release_match_count = proof_circuit_count
      && release_available_count = proof_circuit_count
    then "compact-direct-release-comparison-passed"
    else if
      byte_match_count = proof_circuit_count
      && byte_available_count = proof_circuit_count
    then "blocked-release-ineligible-comparison-evidence"
    else if byte_available_count = 0 then "comparison-evidence-unavailable"
    else "compact-direct-byte-comparison-incomplete"
  in
  let failures =
    match status with
    | "not-required-no-proof-circuits"
    | "compact-direct-release-comparison-passed" ->
        []
    | "blocked-compact-direct-byte-mismatch" ->
        [ "official-direct-comparison-byte-mismatch" ]
    | "blocked-release-ineligible-comparison-evidence" ->
        [ "official-direct-comparison-release-provenance-ineligible" ]
    | "comparison-evidence-unavailable" ->
        [ "official-direct-comparison-evidence-unavailable" ]
    | _ -> [ "official-direct-comparison-incomplete" ]
  in
  let release_gate_satisfied = failures = [] in
  `Assoc
    [
      ("format", `String "cabol-official-direct-comparison-gate");
      ("version", `Int 1);
      ("target", `String "MIDNIGHT-ZKIR-V1");
      ("status", `String status);
      ("byteComparisonStatus", `String byte_comparison_status);
      ("comparisonArtifact", `String "contract.direct-zkir-comparison.json");
      ("comparisonStatus", field_or_null "status" comparison);
      ( "managedReferenceProvenance",
        field_or_null "managedReferenceProvenance" comparison );
      ( "managedReferenceTrustStatus",
        field_or_null "managedReferenceTrustStatus" comparison );
      ( "managedReferenceReleaseEligible",
        field_or_null "managedReferenceReleaseEligible" comparison );
      ("proofCircuits", string_list_json proof_circuits);
      ("proofCircuitCount", `Int proof_circuit_count);
      ("byteComparisonAvailableCount", `Int byte_available_count);
      ("byteComparisonMatchCount", `Int byte_match_count);
      ("byteComparisonMismatchCount", `Int byte_mismatch_count);
      ( "releaseEligibleByteComparisonAvailableCount",
        `Int release_available_count );
      ( "releaseEligibleByteComparisonMatchCount",
        `Int release_match_count );
      ( "releaseIneligibleByteComparisonMatchCount",
        `Int release_ineligible_match_count );
      ( "controlledReferenceByteMatchCount",
        `Int controlled_reference_match_count );
      ( "compactManagedReferenceByteMatchCount",
        `Int compact_managed_reference_match_count );
      ( "officialDirectReferenceByteMatchCount",
        `Int official_direct_reference_match_count );
      ("requiredForFullSupport", `Bool (proof_circuit_count > 0));
      ("releaseGateSatisfied", `Bool release_gate_satisfied);
      ("enforcedForOfficialSuccess", `Bool false);
      ( "promotionGateMode",
        `String
          "advisory-until-public-compact-comparison-is-required-v1" );
      ("failures", string_list_json failures);
    ]

let direct_zkir_comparison_manifest_summary_json comparison =
  let circuit_results =
    match assoc "circuits" comparison with
    | Some (`List circuits) ->
        circuits
        |> List.map
             (project_fields
                [
                  "sourceName";
                  "compactName";
                  "eligible";
                  "comparisonState";
                  "comparisonKind";
                  "comparisonResult";
                  "machineDiagnosticCount";
                  "managedReferenceProvenance";
                  "managedReferenceTrustStatus";
                  "managedReferenceReleaseEligible";
                  "managedReferenceKind";
                  "requiredForProof";
                  "byteComparisonAvailable";
                  "runtimeComparisonAvailable";
                  "releaseComparisonEligible";
                  "releaseComparisonBlockers";
                  "directPayloadDigestsComplete";
                  "directPayloadDigestsMatch";
                  "rawPreviewPayloadDigestsMatchPayloads";
                  "rawEncoderPayloadDigestsMatchPayloads";
                  "rawTextCandidatePayloadDigestsMatchPayloads";
                  "rawArtifactPayloadDigestsMatchPayloads";
                  "directPayloadDigestsMatchPayloads";
                  "directPayloadDigestIntegrity";
                  "rawArtifactSourceInstructionRefExpectedCount";
                  "rawArtifactSourceInstructionRefCount";
                  "rawArtifactSourceInstructionRefsComplete";
                  "wireProgramSourceInstructionRefExpectedCount";
                  "wireProgramSourceInstructionRefCount";
                  "directSourceInstructionRefsComplete";
                  "directSourceInstructionRefsMatch";
                  "wireProgramSourceInstructionRefsComplete";
                  "directSourceInstructionRefsMatchWireProgram";
                  "directSourceInstructionRefIntegrity";
                  "rawArtifactBoundaryMetadataPresent";
                  "rawArtifactPublicInputBoundaryCount";
                  "rawArtifactLedgerReadBoundaryCount";
                  "rawArtifactLedgerWriteBoundaryCount";
                  "rawArtifactWitnessCallbackCount";
                  "rawArtifactWitnessCallbackArgumentWireCount";
                  "rawArtifactWitnessCallbackReturnWireCount";
                  "rawArtifactWitnessStorageWireCount";
                  "rawArtifactLocalProofEntryArgumentCount";
                  "rawArtifactLocalProofLedgerSnapshotCount";
                  "rawArtifactLocalProofWitnessReturnCount";
                  "rawArtifactLocalProofLedgerWriteCount";
                  "rawArtifactLocalProofReturnValuePresent";
                  "rawArtifactReturnBoundaryPresent";
                  "rawArtifactRejectionPointCount";
                  "rawArtifactDisplayDiagnosticCount";
                  "directRawArtifactMatchesManagedTextZkir";
                ])
    | _ -> []
  in
  `Assoc
    [
      ("format", `String "cabol-direct-zkir-comparison-manifest-summary");
      ("version", `Int 1);
      ("target", `String "MIDNIGHT-ZKIR-V1");
      ("artifact", `String "contract.direct-zkir-comparison.json");
      ("status", field_or_null "status" comparison);
      ("rawZkirEmitted", field_or_null "rawZkirEmitted" comparison);
      ( "managedReferenceProvenance",
        field_or_null "managedReferenceProvenance" comparison );
      ( "managedReferenceTrustStatus",
        field_or_null "managedReferenceTrustStatus" comparison );
      ( "managedReferenceReleaseEligible",
        field_or_null "managedReferenceReleaseEligible" comparison );
      ( "managedReferenceProvenanceEvidence",
        field_or_null "managedReferenceProvenanceEvidence" comparison );
      ( "eligibleCircuits",
        field_or_null "eligibleCircuits" comparison );
      ("proofCircuits", field_or_null "proofCircuits" comparison);
      ("comparisonSummary", field_or_null "comparisonSummary" comparison);
      ( "machineDiagnosticCount",
        field_or_null "machineDiagnosticCount" comparison );
      ("machineDiagnostics", field_or_null "machineDiagnostics" comparison);
      ( "officialDirectComparisonGate",
        official_direct_comparison_gate_json comparison );
      ("circuitResults", `List circuit_results);
    ]

let direct_zkir_raw_preview_file_statuses_json ~output_dir ~preview_files
    ~preview_map_files ~preview_program_files =
  `List
    (preview_files
    |> List.map (fun (circuit, path, content) ->
           let map_status =
             preview_map_files
             |> List.find_opt (fun (map_circuit, _path, _content) ->
                    String.equal circuit map_circuit)
             |> Option.map (fun (_circuit, map_path, map_content) ->
                    artifact_status_with_expected_json ~output_dir
                      ~content:map_content map_path)
             |> Option.value ~default:`Null
           in
           let program_status =
             preview_program_files
             |> List.find_opt (fun (program_circuit, _path, _content) ->
                    String.equal circuit program_circuit)
             |> Option.map (fun (_circuit, program_path, program_content) ->
                    artifact_status_with_expected_json ~output_dir
                      ~content:program_content program_path)
             |> Option.value ~default:`Null
           in
           `Assoc
             [
               ("circuit", `String circuit);
               ( "preview",
                 artifact_status_with_expected_json ~output_dir ~content path
               );
               ("map", map_status);
               ("program", program_status);
             ]))

let direct_zkir_raw_encoder_file_statuses_json ~output_dir ~encoder_files =
  `List
    (encoder_files
     |> List.map (fun (circuit, path, content) ->
           `Assoc
             [
               ("circuit", `String circuit);
               ( "encoder",
                 artifact_status_with_expected_json ~output_dir ~content path
               );
             ]))

let direct_zkir_official_text_candidate_file_statuses_json ~output_dir
    ~candidate_files ~candidate_map_files =
  `List
    (candidate_files
    |> List.map (fun (circuit, path, content) ->
           let map_status =
             candidate_map_files
             |> List.find_opt (fun (map_circuit, _path, _content) ->
                    String.equal circuit map_circuit)
             |> Option.map (fun (_circuit, map_path, map_content) ->
                    artifact_status_with_expected_json ~output_dir
                      ~content:map_content map_path)
             |> Option.value ~default:`Null
           in
           `Assoc
             [
               ("circuit", `String circuit);
               ( "candidate",
                 artifact_status_with_expected_json ~output_dir ~content path
               );
               ("map", map_status);
             ]))

let direct_zkir_official_ir_source_candidate_file_statuses_json ~output_dir
    ~candidate_files ~candidate_map_files =
  `List
    (candidate_files
    |> List.map (fun (circuit, path, content) ->
           let map_status =
             candidate_map_files
             |> List.find_opt (fun (map_circuit, _path, _content) ->
                    String.equal circuit map_circuit)
             |> Option.map (fun (_circuit, map_path, map_content) ->
                    artifact_status_with_expected_json ~output_dir
                      ~content:map_content map_path)
             |> Option.value ~default:`Null
           in
           `Assoc
             [
               ("circuit", `String circuit);
               ( "candidate",
                 artifact_status_with_expected_json ~output_dir ~content path
               );
               ("map", map_status);
             ]))

let direct_zkir_raw_text_candidate_file_statuses_json ~output_dir
    ~candidate_files ~candidate_map_files =
  `List
    (candidate_files
    |> List.map (fun (circuit, path, content) ->
           let map_status =
             candidate_map_files
             |> List.find_opt (fun (map_circuit, _path, _content) ->
                    String.equal circuit map_circuit)
             |> Option.map (fun (_circuit, map_path, map_content) ->
                    artifact_status_with_expected_json ~output_dir
                      ~content:map_content map_path)
             |> Option.value ~default:`Null
           in
           `Assoc
             [
               ("circuit", `String circuit);
               ( "candidate",
                 artifact_status_with_expected_json ~output_dir ~content path
               );
               ("map", map_status);
             ]))

let direct_zkir_raw_artifact_file_statuses_json ~output_dir ~raw_artifact_json
    ~artifact_files ~artifact_map_files =
  let rows = assoc_list "circuits" raw_artifact_json in
  let find_row circuit =
    List.find_opt
      (fun row ->
        match assoc_string "compactName" row with
        | Some compact_name -> String.equal compact_name circuit
        | None -> false)
      rows
  in
  let validation_field name row =
    match assoc "directRawArtifactValidation" row with
    | Some validation -> field_or_null name validation
    | None -> `Null
  in
  let validation_bool name row =
    match validation_field name row with `Bool value -> value | _ -> false
  in
  let validation_int name row =
    match validation_field name row with `Int value -> value | _ -> 0
  in
  `List
    (artifact_files
    |> List.map (fun (circuit, path, content) ->
           let row = find_row circuit in
           let map_status =
             artifact_map_files
             |> List.find_opt (fun (map_circuit, _path, _content) ->
                    String.equal circuit map_circuit)
             |> Option.map (fun (_circuit, map_path, map_content) ->
                    artifact_status_with_expected_json ~output_dir
                      ~content:map_content map_path)
             |> Option.value ~default:`Null
           in
           `Assoc
             ([
                ("circuit", `String circuit);
                ( "artifact",
                  artifact_status_with_expected_json ~output_dir
                    ~content path );
                ("map", map_status);
              ]
             @
             match row with
             | Some row ->
                 [
                   ("sourceBoundary", field_or_null "sourceBoundary" row);
                   ( "rawArtifactBoundaryMetadataPresent",
                     `Bool
                       (validation_bool
                          "directRawArtifactBoundaryMetadataPresent"
                          row) );
                   ("rawArtifactProofRequired", field_or_null "proofRequired" row);
                   ("rawArtifactProofSurface", field_or_null "proofSurface" row);
                   ( "rawArtifactProofArtifactPolicy",
                     field_or_null "proofArtifactPolicy" row );
                   ( "rawArtifactLocalProofEntryArgumentCount",
                     `Int
                       (nested_list_count "localProofInputs" "entryArguments" row)
                   );
                   ( "rawArtifactLocalProofLedgerSnapshotCount",
                     `Int
                       (nested_list_count "localProofInputs" "ledgerSnapshots" row)
                   );
                   ( "rawArtifactLocalProofWitnessReturnCount",
                     `Int
                       (nested_list_count "localProofInputs" "witnessReturns" row)
                   );
                   ( "rawArtifactLocalProofLedgerWriteCount",
                     `Int
                       (nested_list_count "localProofOutputs" "ledgerWrites" row)
                   );
                   ( "rawArtifactLocalProofReturnValuePresent",
                     `Bool (local_proof_return_value_present row) );
                   ( "rawArtifactPublicInputBoundaryCount",
                     `Int (List.length (assoc_list "publicInputBoundaries" row))
                   );
                   ( "rawArtifactReturnBoundaryPresent",
                     `Bool
                       (match assoc "returnBoundary" row with
                       | Some (`Assoc _) -> true
                       | _ -> false) );
                   ( "rawArtifactRejectionPointCount",
                     `Int (List.length (assoc_list "rejectionPoints" row)) );
                   ( "rawArtifactDisplayDiagnosticCount",
                     `Int
                       (List.length (assoc_list "displayDiagnostics" row)) );
                   ( "rawArtifactPayloadDigestExpectedCount",
                     field_or_null
                       "directRawArtifactPayloadDigestExpectedCount"
                       row );
                   ( "rawArtifactPayloadDigestCount",
                     field_or_null "directRawArtifactPayloadDigestCount" row );
                   ( "rawArtifactPayloadDigestsComplete",
                     `Bool
                       (assoc_bool "directRawArtifactPayloadDigestsComplete" row)
                   );
                   ( "rawArtifactPayloadDigestsMatchPayloads",
                     `Bool
                       (assoc_bool
                          "directRawArtifactPayloadDigestsMatchPayloads"
                          row) );
                   ( "rawArtifactPayloadDigestsMatchRawEncoder",
                     `Bool
                       (validation_bool
                          "sourceRawTextCandidatePayloadDigestsMatchRawEncoder"
                          row) );
                   ( "rawArtifactSourceInstructionRefCount",
                     `Int
                       (validation_int
                          "sourceRawTextCandidateSourceInstructionRefCount"
                          row) );
                   ( "rawArtifactWireProgramSourceInstructionRefCount",
                     `Int
                       (validation_int "wireProgramSourceInstructionRefCount" row)
                   );
                   ( "rawArtifactSourceInstructionRefsComplete",
                     `Bool
                       (validation_bool
                          "sourceRawTextCandidateSourceInstructionRefsComplete"
                          row) );
                   ( "rawArtifactWireProgramSourceInstructionRefsComplete",
                     `Bool
                       (validation_bool
                          "wireProgramSourceInstructionRefsComplete"
                          row) );
                   ( "rawArtifactSourceInstructionRefsMatchWireProgram",
                     `Bool
                       (validation_bool
                          "sourceRawTextCandidateSourceInstructionRefsMatchWireProgram"
                          row) );
                 ]
             | None -> [])))

let proof_artifact_status_json ~output_dir circuit_name =
  let path suffix =
    Printf.sprintf "%s/%s.%s"
      (if suffix = "prover" || suffix = "verifier" then "keys" else "zkir")
      circuit_name suffix
  in
  `Assoc
    [
      ("circuit", `String circuit_name);
      ("zkir", artifact_status_json ~output_dir (path "zkir"));
      ("bzkir", artifact_status_json ~output_dir (path "bzkir"));
      ("proverKey", artifact_status_json ~output_dir (path "prover"));
      ("verifierKey", artifact_status_json ~output_dir (path "verifier"));
    ]

let proof_artifact_statuses_json ~output_dir proof_circuits =
  `List
    (List.map
       (proof_artifact_status_json ~output_dir)
       proof_circuits)

let compact_source_contract_json =
  `Assoc
    [
      ("sourcePath", `String "contract.compact");
      ( "languagePragma",
        `String (String.trim Compact_gen.language_pragma) );
      ( "languagePragmaRequirement",
        `String Compact_gen.language_pragma_requirement );
      ( "languageVersionRequirement",
        `String Compact_gen.language_version_requirement );
    ]

let required_artifact_problem ~output_dir paths expected =
  if not (has_artifact paths expected) then Some expected
  else if not (artifact_is_nonempty ~output_dir expected) then
    Some (expected ^ "(non-empty)")
  else None

let required_artifact_problems ~output_dir ~proof_circuits artifacts =
  let problems = ref [] in
  let require paths expected =
    match required_artifact_problem ~output_dir paths expected with
    | None -> ()
    | Some problem -> problems := problem :: !problems
  in
  require artifacts.compiler_files "compiler/contract-info.json";
  [ "contract/index.js"; "contract/index.d.ts"; "contract/index.js.map" ]
  |> List.iter (require artifacts.contract_files);
  proof_circuits
  |> List.iter (fun circuit_name ->
         require artifacts.zkir_files
           (Printf.sprintf "zkir/%s.zkir" circuit_name);
         require artifacts.zkir_files
           (Printf.sprintf "zkir/%s.bzkir" circuit_name);
         require artifacts.keys_files
           (Printf.sprintf "keys/%s.prover" circuit_name);
         require artifacts.keys_files
           (Printf.sprintf "keys/%s.verifier" circuit_name));
  List.rev !problems

let normalize_metadata_name name =
  String.uppercase_ascii name
  |> String.map (function '-' | '_' -> '_' | ch -> ch)

let rec metadata_tokens_of_json = function
  | `Assoc fields ->
      fields
      |> List.concat_map (fun (key, value) ->
             normalize_metadata_name key :: metadata_tokens_of_json value)
  | `List values -> List.concat_map metadata_tokens_of_json values
  | `Tuple values -> List.concat_map metadata_tokens_of_json values
  | `Variant (tag, value) ->
      normalize_metadata_name tag
      :: Option.value
           (Option.map metadata_tokens_of_json value)
           ~default:[]
  | `String value -> [ normalize_metadata_name value ]
  | `Null | `Bool _ | `Int _ | `Intlit _ | `Float _ | `Floatlit _ -> []

let unique_strings values =
  let seen = Hashtbl.create 16 in
  values
  |> List.filter (fun value ->
         if Hashtbl.mem seen value then false
         else (
           Hashtbl.add seen value ();
           true))

let duplicate_strings values =
  values
  |> List.filter (fun value ->
         List.length (List.filter (( = ) value) values) > 1)
  |> unique_strings

let contract_info_expected_names (ir : Midnight_ir.t) =
  let circuits =
    ir.circuits
    |> List.map (fun (circuit : Midnight_ir.circuit) -> circuit.compact_name)
  in
  let ledger =
    ir.declarations
    |> List.filter_map (fun (decl : Midnight_ir.declaration) ->
           if decl.storage = Midnight_ir.Ledger then Some decl.compact_name
           else None)
  in
  let rec witness_calls_of_statement = function
    | Midnight_ir.HostCall { compact_target; _ } -> [ compact_target ]
    | Midnight_ir.If { then_body; else_body; _ } ->
        List.concat_map witness_calls_of_statement then_body
        @ List.concat_map witness_calls_of_statement else_body
    | Midnight_ir.Assign _ | Midnight_ir.MapInsert _ | Midnight_ir.Reject _
    | Midnight_ir.Display _ | Midnight_ir.Return _ | Midnight_ir.ExitCircuit _ ->
        []
  in
  let witnesses =
    ir.circuits
    |> List.concat_map (fun (circuit : Midnight_ir.circuit) ->
           List.concat_map witness_calls_of_statement circuit.body)
  in
  unique_strings (circuits @ witnesses @ ledger)

let official_direct_artifact_circuits ~proof_circuits official_text =
  let candidate_circuits =
    assoc_list "officialTextCandidateCircuits" official_text
    |> List.filter_map (function `String value -> Some value | _ -> None)
  in
  unique_strings (candidate_circuits @ proof_circuits)

let official_direct_artifact_path circuit suffix =
  Printf.sprintf "direct-zkir/official/%s.%s" circuit suffix

let official_direct_existing_artifacts ~output_dir =
  files_under ~root:output_dir "direct-zkir/official"

type official_fake_tool_output_state =
  | FakeMissing
  | FakeEmpty
  | FakePresent of string
  | FakeStale of string

let fake_output_state_name = function
  | FakeMissing -> "missing"
  | FakeEmpty -> "empty"
  | FakePresent _ -> "present"
  | FakeStale _ -> "stale"

let official_fake_output_state_for_path outputs path =
  match List.assoc_opt path outputs with
  | Some state -> state
  | None -> FakeMissing

type official_fake_tool_lifecycle = {
  version_exit_code : int;
  version_stdout : string;
  compatible_version_prefix : string option;
  invocation_exit_code : int;
  outputs : (string * official_fake_tool_output_state) list;
}

type official_fake_serializer_lifecycle = {
  serializer_version_exit_code : int;
  serializer_version_stdout : string;
  serializer_compatible_version_prefix : string option;
  serializer_invocation_exit_code : int;
  serializer_validation_exit_code : int;
  serializer_outputs : (string * official_fake_tool_output_state) list;
}

let official_proof_tool_pin_kinds =
  [
    "official-proof-tool-command-contract";
    "official-proof-tool-library-interface";
    "official-proof-tool-validation-contract";
  ]

type official_proof_tool_pin = {
  proof_tool_pin_kind : string;
  proof_tool_contract_name : string;
  proof_tool_contract_version : string;
  proof_tool_authority : string;
  proof_tool_source_uri : string option;
  proof_tool_content_digest : string option;
  proof_tool_source_repository_ref : string option;
  proof_tool_binary_tool_name : string option;
  proof_tool_version_probe_command : string option;
  proof_tool_compile_command : string option;
  proof_tool_supported_cli_subcommands : string list;
  proof_tool_accepted_input_extensions : string list;
  proof_tool_generated_output_extensions : string list;
  proof_tool_verified_official : bool;
}

let official_proof_runner_pin_kinds =
  [
    "official-proof-runner-command-contract";
    "official-proof-runner-library-interface";
    "official-proof-runner-validation-contract";
  ]

type official_proof_runner_pin = {
  proof_runner_pin_kind : string;
  proof_runner_contract_name : string;
  proof_runner_contract_version : string;
  proof_runner_authority : string;
  proof_runner_source_uri : string option;
  proof_runner_content_digest : string option;
  proof_runner_source_repository_ref : string option;
  proof_runner_binary_tool_name : string option;
  proof_runner_version_probe_command : string option;
  proof_runner_prove_and_verify_command : string option;
  proof_runner_supported_cli_subcommands : string list;
  proof_runner_accepted_input_extensions : string list;
  proof_runner_generated_output_extensions : string list;
  proof_runner_verified_official : bool;
}

type official_proof_tool_config = {
  command : string option;
  version_arg : string option;
  fake_lifecycle : official_fake_tool_lifecycle option;
  tool_contract_pin : official_proof_tool_pin option;
  tool_contract_pin_source : string option;
  tool_contract_pin_error : string option;
}

type official_proof_runner_config = {
  runner_command : string option;
  runner_version_arg : string option;
  runner_replay_input_path : string option;
  runner_contract_verified : bool;
  runner_contract_name : string option;
  runner_contract_version : string option;
  runner_contract_authority : string option;
  runner_contract_pin : official_proof_runner_pin option;
  runner_contract_pin_source : string option;
  runner_contract_pin_error : string option;
}

type official_serializer_tool_config = {
  serializer_command : string option;
  serializer_version_arg : string option;
  serializer_fake_lifecycle : official_fake_serializer_lifecycle option;
}

(* M51: the fake lifecycle constructors moved to the workspace-private
   [Midnight_test_support] library; the installed interface no longer
   advertises them. *)

let make_official_proof_runner_pin ?source_uri ?content_digest
    ?source_repository_ref ?binary_tool_name ?version_probe_command
    ?prove_and_verify_command ?(supported_cli_subcommands = [])
    ?(accepted_input_extensions = []) ?(generated_output_extensions = [])
    ?(verified_official = false) ~pin_kind ~contract_name
    ~contract_version ~authority () =
  {
    proof_runner_pin_kind = pin_kind;
    proof_runner_contract_name = contract_name;
    proof_runner_contract_version = contract_version;
    proof_runner_authority = authority;
    proof_runner_source_uri = source_uri;
    proof_runner_content_digest = content_digest;
    proof_runner_source_repository_ref = source_repository_ref;
    proof_runner_binary_tool_name = binary_tool_name;
    proof_runner_version_probe_command = version_probe_command;
    proof_runner_prove_and_verify_command = prove_and_verify_command;
    proof_runner_supported_cli_subcommands = supported_cli_subcommands;
    proof_runner_accepted_input_extensions = accepted_input_extensions;
    proof_runner_generated_output_extensions = generated_output_extensions;
    proof_runner_verified_official = verified_official;
  }

let official_proof_runner_pin_to_json pin =
  `Assoc
    [
      ("format", `String "cabol-official-proof-runner-pin");
      ("version", `Int 1);
      ("target", `String "MIDNIGHT-ZKIR-V1");
      ("pinKind", `String pin.proof_runner_pin_kind);
      ("contractName", `String pin.proof_runner_contract_name);
      ("contractVersion", `String pin.proof_runner_contract_version);
      ("authority", `String pin.proof_runner_authority);
      ("sourceUri", option_string_json pin.proof_runner_source_uri);
      ("contentDigest", option_string_json pin.proof_runner_content_digest);
      ( "sourceRepositoryRef",
        option_string_json pin.proof_runner_source_repository_ref );
      ( "binaryToolName",
        option_string_json pin.proof_runner_binary_tool_name );
      ( "versionProbeCommand",
        option_string_json pin.proof_runner_version_probe_command );
      ( "proveAndVerifyCommand",
        option_string_json pin.proof_runner_prove_and_verify_command );
      ( "supportedCliSubcommands",
        string_list_json pin.proof_runner_supported_cli_subcommands );
      ( "acceptedInputExtensions",
        string_list_json pin.proof_runner_accepted_input_extensions );
      ( "generatedOutputExtensions",
        string_list_json pin.proof_runner_generated_output_extensions );
      ("verifiedOfficial", `Bool pin.proof_runner_verified_official);
    ]

let bind_result result f = match result with Ok value -> f value | Error _ as e -> e

let required_json_string_field field json =
  match assoc field json with
  | Some (`String value) -> Ok value
  | Some _ -> Error (field ^ "-must-be-string")
  | None -> Error (field ^ "-missing")

let required_json_int_field field json =
  match assoc field json with
  | Some (`Int value) -> Ok value
  | Some _ -> Error (field ^ "-must-be-integer")
  | None -> Error (field ^ "-missing")

let required_json_bool_field field json =
  match assoc field json with
  | Some (`Bool value) -> Ok value
  | Some _ -> Error (field ^ "-must-be-boolean")
  | None -> Error (field ^ "-missing")

let optional_json_string_field field json =
  match assoc field json with
  | None | Some `Null -> Ok None
  | Some (`String value) -> Ok (Some value)
  | Some _ -> Error (field ^ "-must-be-string-or-null")

let optional_json_string_list_field field json =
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

let official_proof_runner_pin_of_json json =
  let ( let* ) = bind_result in
  match json with
  | `Assoc _ ->
      let* format = required_json_string_field "format" json in
      let* version = required_json_int_field "version" json in
      let* target = required_json_string_field "target" json in
      if not (String.equal format "cabol-official-proof-runner-pin") then
        Error "format-must-be-cabol-official-proof-runner-pin"
      else if version <> 1 then Error "version-must-be-1"
      else if not (String.equal target "MIDNIGHT-ZKIR-V1") then
        Error "target-must-be-MIDNIGHT-ZKIR-V1"
      else
        let* pin_kind = required_json_string_field "pinKind" json in
        let* contract_name = required_json_string_field "contractName" json in
        let* contract_version =
          required_json_string_field "contractVersion" json
        in
        let* authority = required_json_string_field "authority" json in
        let* source_uri = optional_json_string_field "sourceUri" json in
        let* content_digest =
          optional_json_string_field "contentDigest" json
        in
        let* source_repository_ref =
          optional_json_string_field "sourceRepositoryRef" json
        in
        let* binary_tool_name =
          optional_json_string_field "binaryToolName" json
        in
        let* version_probe_command =
          optional_json_string_field "versionProbeCommand" json
        in
        let* prove_and_verify_command =
          optional_json_string_field "proveAndVerifyCommand" json
        in
        let* supported_cli_subcommands =
          optional_json_string_list_field "supportedCliSubcommands" json
        in
        let* accepted_input_extensions =
          optional_json_string_list_field "acceptedInputExtensions" json
        in
        let* generated_output_extensions =
          optional_json_string_list_field "generatedOutputExtensions" json
        in
        let* verified_official =
          required_json_bool_field "verifiedOfficial" json
        in
        Ok
          (make_official_proof_runner_pin ?source_uri ?content_digest
             ?source_repository_ref ?binary_tool_name ?version_probe_command
             ?prove_and_verify_command ~supported_cli_subcommands
             ~accepted_input_extensions ~generated_output_extensions
             ~verified_official ~pin_kind ~contract_name ~contract_version
             ~authority ())
  | _ -> Error "proof-runner-pin-json-must-be-object"

let official_proof_runner_pin_of_string text =
  try Yojson.Safe.from_string text |> official_proof_runner_pin_of_json with
  | Yojson.Json_error msg -> Error ("json-parse-error: " ^ msg)

let official_proof_runner_pin_from_file path =
  try Yojson.Safe.from_file path |> official_proof_runner_pin_of_json with
  | Sys_error msg -> Error ("proof-runner-pin-file-error: " ^ msg)
  | Yojson.Json_error msg -> Error ("json-parse-error: " ^ msg)

let official_proof_runner_pin_path_from_sources ?cli_path ?env_path () =
  match cli_path with
  | Some path -> Some path
  | None -> (
      match env_path with
      | Some path when String.trim path <> "" -> Some path
      | _ -> None)

let official_proof_runner_pin_from_env () =
  match
    official_proof_runner_pin_path_from_sources
      ?env_path:(Sys.getenv_opt official_proof_runner_contract_pin_env_var)
      ()
  with
  | None -> (None, None, None)
  | Some path -> (
      match official_proof_runner_pin_from_file path with
      | Ok pin -> (Some pin, Some path, None)
      | Error msg -> (None, Some path, Some msg))

let make_official_proof_tool_pin ?source_uri ?content_digest
    ?source_repository_ref ?binary_tool_name ?version_probe_command
    ?compile_command ?(supported_cli_subcommands = [])
    ?(accepted_input_extensions = []) ?(generated_output_extensions = [])
    ?(verified_official = false) ~pin_kind ~contract_name
    ~contract_version ~authority () =
  {
    proof_tool_pin_kind = pin_kind;
    proof_tool_contract_name = contract_name;
    proof_tool_contract_version = contract_version;
    proof_tool_authority = authority;
    proof_tool_source_uri = source_uri;
    proof_tool_content_digest = content_digest;
    proof_tool_source_repository_ref = source_repository_ref;
    proof_tool_binary_tool_name = binary_tool_name;
    proof_tool_version_probe_command = version_probe_command;
    proof_tool_compile_command = compile_command;
    proof_tool_supported_cli_subcommands = supported_cli_subcommands;
    proof_tool_accepted_input_extensions = accepted_input_extensions;
    proof_tool_generated_output_extensions = generated_output_extensions;
    proof_tool_verified_official = verified_official;
  }

let official_proof_tool_pin_to_json pin =
  `Assoc
    [
      ("format", `String "cabol-official-proof-tool-pin");
      ("version", `Int 1);
      ("target", `String "MIDNIGHT-ZKIR-V1");
      ("pinKind", `String pin.proof_tool_pin_kind);
      ("contractName", `String pin.proof_tool_contract_name);
      ("contractVersion", `String pin.proof_tool_contract_version);
      ("authority", `String pin.proof_tool_authority);
      ("sourceUri", option_string_json pin.proof_tool_source_uri);
      ("contentDigest", option_string_json pin.proof_tool_content_digest);
      ( "sourceRepositoryRef",
        option_string_json pin.proof_tool_source_repository_ref );
      ("binaryToolName", option_string_json pin.proof_tool_binary_tool_name);
      ( "versionProbeCommand",
        option_string_json pin.proof_tool_version_probe_command );
      ("compileCommand", option_string_json pin.proof_tool_compile_command);
      ( "supportedCliSubcommands",
        string_list_json pin.proof_tool_supported_cli_subcommands );
      ( "acceptedInputExtensions",
        string_list_json pin.proof_tool_accepted_input_extensions );
      ( "generatedOutputExtensions",
        string_list_json pin.proof_tool_generated_output_extensions );
      ("verifiedOfficial", `Bool pin.proof_tool_verified_official);
    ]

let official_proof_tool_pin_of_json json =
  let ( let* ) = bind_result in
  match json with
  | `Assoc _ ->
      let* format = required_json_string_field "format" json in
      let* version = required_json_int_field "version" json in
      let* target = required_json_string_field "target" json in
      if not (String.equal format "cabol-official-proof-tool-pin") then
        Error "format-must-be-cabol-official-proof-tool-pin"
      else if version <> 1 then Error "version-must-be-1"
      else if not (String.equal target "MIDNIGHT-ZKIR-V1") then
        Error "target-must-be-MIDNIGHT-ZKIR-V1"
      else
        let* pin_kind = required_json_string_field "pinKind" json in
        let* contract_name = required_json_string_field "contractName" json in
        let* contract_version =
          required_json_string_field "contractVersion" json
        in
        let* authority = required_json_string_field "authority" json in
        let* source_uri = optional_json_string_field "sourceUri" json in
        let* content_digest =
          optional_json_string_field "contentDigest" json
        in
        let* source_repository_ref =
          optional_json_string_field "sourceRepositoryRef" json
        in
        let* binary_tool_name =
          optional_json_string_field "binaryToolName" json
        in
        let* version_probe_command =
          optional_json_string_field "versionProbeCommand" json
        in
        let* compile_command =
          optional_json_string_field "compileCommand" json
        in
        let* supported_cli_subcommands =
          optional_json_string_list_field "supportedCliSubcommands" json
        in
        let* accepted_input_extensions =
          optional_json_string_list_field "acceptedInputExtensions" json
        in
        let* generated_output_extensions =
          optional_json_string_list_field "generatedOutputExtensions" json
        in
        let* verified_official =
          required_json_bool_field "verifiedOfficial" json
        in
        Ok
          (make_official_proof_tool_pin ?source_uri ?content_digest
             ?source_repository_ref ?binary_tool_name ?version_probe_command
             ?compile_command ~supported_cli_subcommands
             ~accepted_input_extensions ~generated_output_extensions
             ~verified_official ~pin_kind ~contract_name ~contract_version
             ~authority ())
  | _ -> Error "proof-tool-pin-json-must-be-object"

let official_proof_tool_pin_of_string text =
  try Yojson.Safe.from_string text |> official_proof_tool_pin_of_json with
  | Yojson.Json_error msg -> Error ("json-parse-error: " ^ msg)

let official_proof_tool_pin_from_file path =
  try Yojson.Safe.from_file path |> official_proof_tool_pin_of_json with
  | Sys_error msg -> Error ("proof-tool-pin-file-error: " ^ msg)
  | Yojson.Json_error msg -> Error ("json-parse-error: " ^ msg)

let official_proof_tool_pin_path_from_sources ?cli_path ?env_path () =
  match cli_path with
  | Some path -> Some path
  | None -> (
      match env_path with
      | Some path when String.trim path <> "" -> Some path
      | _ -> None)

let official_proof_tool_pin_from_env () =
  match
    official_proof_tool_pin_path_from_sources
      ?env_path:(Sys.getenv_opt official_proof_tool_contract_pin_env_var)
      ()
  with
  | None -> (None, None, None)
  | Some path -> (
      match official_proof_tool_pin_from_file path with
      | Ok pin -> (Some pin, Some path, None)
      | Error msg -> (None, Some path, Some msg))

let make_official_proof_tool_config ?command ?version_arg ?fake_lifecycle
    ?contract_pin ?contract_pin_source ?contract_pin_error () =
  {
    command;
    version_arg;
    fake_lifecycle;
    tool_contract_pin = contract_pin;
    tool_contract_pin_source = contract_pin_source;
    tool_contract_pin_error = contract_pin_error;
  }

let make_official_proof_runner_config ?command ?version_arg ?replay_input_path
    ?(contract_verified = false) ?contract_name ?contract_version
    ?contract_authority ?contract_pin ?contract_pin_source
    ?contract_pin_error () =
  {
    runner_command = command;
    runner_version_arg = version_arg;
    runner_replay_input_path = replay_input_path;
    runner_contract_verified = contract_verified;
    runner_contract_name = contract_name;
    runner_contract_version = contract_version;
    runner_contract_authority = contract_authority;
    runner_contract_pin = contract_pin;
    runner_contract_pin_source = contract_pin_source;
    runner_contract_pin_error = contract_pin_error;
  }

let make_official_serializer_tool_config ?command ?version_arg ?fake_lifecycle
    () =
  {
    serializer_command = command;
    serializer_version_arg = version_arg;
    serializer_fake_lifecycle = fake_lifecycle;
  }

let official_proof_tool_config_from_env () =
  let tool_contract_pin, tool_contract_pin_source, tool_contract_pin_error =
    official_proof_tool_pin_from_env ()
  in
  {
    command = configured_command official_proof_tool_env_var;
    version_arg = configured_command official_proof_tool_version_arg_env_var;
    fake_lifecycle = None;
    tool_contract_pin;
    tool_contract_pin_source;
    tool_contract_pin_error;
  }

let official_proof_runner_config_from_env () =
  let runner_contract_pin, runner_contract_pin_source, runner_contract_pin_error =
    official_proof_runner_pin_from_env ()
  in
  {
    runner_command = configured_command official_proof_runner_env_var;
    runner_version_arg =
      configured_command official_proof_runner_version_arg_env_var;
    runner_replay_input_path =
      configured_command official_proof_runner_replay_input_env_var;
    runner_contract_verified =
      configured_bool official_proof_runner_contract_verified_env_var;
    runner_contract_name =
      configured_command official_proof_runner_contract_name_env_var;
    runner_contract_version =
      configured_command official_proof_runner_contract_version_env_var;
    runner_contract_authority =
      configured_command official_proof_runner_contract_authority_env_var;
    runner_contract_pin;
    runner_contract_pin_source;
    runner_contract_pin_error;
  }

let official_serializer_tool_config_from_env () =
  {
    serializer_command = configured_command official_serializer_tool_env_var;
    serializer_version_arg =
      configured_command official_serializer_tool_version_arg_env_var;
    serializer_fake_lifecycle = None;
  }

let string_list_field name json =
  assoc_list name json
  |> List.filter_map (function `String value -> Some value | _ -> None)

let string_has_prefix ~prefix value =
  let prefix_len = String.length prefix in
  String.length value >= prefix_len && String.sub value 0 prefix_len = prefix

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

let official_source_uri value =
  string_has_prefix ~prefix:"https://docs.midnight.network/" value
  || string_has_prefix ~prefix:"https://github.com/midnightntwrk/" value

let is_proof_tool_command_or_library_pin_kind = function
  | "official-proof-tool-command-contract"
  | "official-proof-tool-library-interface" ->
      true
  | _ -> false

let is_proof_runner_command_or_library_pin_kind = function
  | "official-proof-runner-command-contract"
  | "official-proof-runner-library-interface" ->
      true
  | _ -> false

let require_selected_optional failures ?missing ~mismatch ~expected = function
  | Some value when String.equal value expected -> ()
  | Some _ -> failures := mismatch :: !failures
  | None -> (
      match missing with
      | Some failure -> failures := failure :: !failures
      | None -> ())

let official_proof_tool_pin_failures pin =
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
  require_nonempty "pin-kind" pin.proof_tool_pin_kind;
  require_nonempty "contract-name" pin.proof_tool_contract_name;
  require_nonempty "contract-version" pin.proof_tool_contract_version;
  require_nonempty "authority" pin.proof_tool_authority;
  if
    string_is_nonempty pin.proof_tool_pin_kind
    && not (List.mem pin.proof_tool_pin_kind official_proof_tool_pin_kinds)
  then failures := "pin-kind-not-accepted" :: !failures;
  (match pin.proof_tool_pin_kind with
  | "official-proof-tool-command-contract"
  | "official-proof-tool-library-interface" ->
      if Option.is_none pin.proof_tool_binary_tool_name then
        failures := "binary-tool-name-required" :: !failures;
      (match pin.proof_tool_version_probe_command with
      | None -> failures := "version-probe-command-required" :: !failures
      | Some command ->
          require_command_binary command
            "version-probe-command-binary-mismatch"
            pin.proof_tool_binary_tool_name;
          require_command_token command
            "version-probe-command-missing-version-flag" "--version");
      (match pin.proof_tool_compile_command with
      | None -> failures := "compile-command-required" :: !failures
      | Some command ->
          require_command_binary command
            "compile-command-binary-mismatch"
            pin.proof_tool_binary_tool_name;
          require_command_token command
            "compile-command-must-name-subcommand" " compile ";
          (* Lane X item 2: the tool consumes exactly one IR input — the
             serializer-owned bzkir by default, or (legacy allowance) the
             promoted text, which the real CLI accepts and re-serializes
             to byte-identical bzkir beside it. *)
          let has_binary_input =
            string_contains ~needle:"<official-zkir-binary>" command
          in
          let has_text_input =
            string_contains ~needle:"<official-zkir-text>" command
          in
          (match (has_binary_input, has_text_input) with
          | false, false ->
              failures :=
                "compile-command-missing-ir-input-placeholder" :: !failures
          | true, true ->
              failures :=
                "compile-command-ambiguous-ir-input-placeholder" :: !failures
          | _ -> ());
          List.iter
            (fun retired_placeholder ->
              if string_contains ~needle:retired_placeholder command then
                failures :=
                  "compile-command-has-retired-placeholder" :: !failures)
            [
              "<official-zkir-source-map>";
              "<contract.midnight-abi.json>";
              "<binary-zkir-output>";
            ];
          require_command_token command
            "compile-command-missing-prover-key-output-placeholder"
            "<prover-key-output>";
          require_command_token command
            "compile-command-missing-verifier-key-output-placeholder"
            "<verifier-key-output>"
        (* The pinned upstream zkir 2.1.0 CLI takes exactly
           `compile <IR_FILE> <PROVER_KEY> <VERIFIER_KEY>`. CABOL feeds it
           the serializer-owned .bzkir, so the tool writes keys only; fed
           the .zkir text instead it rewrites byte-identical .bzkir beside
           the text (verified against the bundled binary). Source-map and
           ABI artifacts are CABOL-owned context, not CLI inputs. *));
      require_list_value "supported-cli-subcommands-missing-compile"
        "compile" pin.proof_tool_supported_cli_subcommands;
      require_list_value "accepted-input-extensions-missing-zkir" ".zkir"
        pin.proof_tool_accepted_input_extensions;
      require_list_value "accepted-input-extensions-missing-zkir-map-json"
        ".zkir.map.json" pin.proof_tool_accepted_input_extensions;
      require_list_value "accepted-input-extensions-missing-json" ".json"
        pin.proof_tool_accepted_input_extensions;
      (* Lane X item 2: the tool consumes the serializer-owned bzkir. *)
      require_list_value "accepted-input-extensions-missing-bzkir" ".bzkir"
        pin.proof_tool_accepted_input_extensions;
      (* Lane X item 2: bzkir is serializer-owned, not a tool output —
         the tool generates keys only. *)
      require_list_value "generated-output-extensions-missing-prover"
        ".prover" pin.proof_tool_generated_output_extensions;
      require_list_value "generated-output-extensions-missing-verifier"
        ".verifier" pin.proof_tool_generated_output_extensions
  | "official-proof-tool-validation-contract" ->
      if Option.is_none pin.proof_tool_compile_command then
        failures := "compile-command-required" :: !failures
  | _ -> ());
  if pin.proof_tool_verified_official then (
    if
      not
        (String.equal pin.proof_tool_contract_name
           Official_external_contract.selected_proof_tool_contract)
    then
      failures := "verified-pin-contract-name-not-selected-proof-tool-contract"
                  :: !failures;
    if
      not
        (String.equal pin.proof_tool_contract_version
           Official_external_contract.selected_proof_contract_version)
    then
      failures :=
        "verified-pin-contract-version-not-selected-proof-tool-contract"
        :: !failures;
    if not (String.equal pin.proof_tool_authority "midnight-official") then
      failures :=
        "verified-pin-authority-not-midnight-official" :: !failures;
    require_selected_optional failures
      ~mismatch:"verified-pin-source-uri-not-selected-external-contract"
      ~expected:Official_external_contract.selected_source_uri
      pin.proof_tool_source_uri;
    require_selected_optional failures
      ~mismatch:"verified-pin-content-digest-not-selected-external-contract"
      ~expected:Official_external_contract.selected_content_digest
      pin.proof_tool_content_digest;
    require_selected_optional failures
      ~missing:"verified-pin-source-repository-ref-required"
      ~mismatch:"verified-pin-source-repository-ref-not-selected-external-contract"
      ~expected:Official_external_contract.selected_source_repository_ref
      pin.proof_tool_source_repository_ref;
    if is_proof_tool_command_or_library_pin_kind pin.proof_tool_pin_kind then
      require_selected_optional failures
        ~missing:"verified-pin-binary-tool-name-required"
        ~mismatch:"verified-pin-binary-tool-not-selected-proof-tool"
        ~expected:Official_external_contract.selected_proof_tool_binary_tool_name
        pin.proof_tool_binary_tool_name;
    (match pin.proof_tool_content_digest with
    | Some digest when string_is_nonempty digest -> ()
    | _ -> failures := "verified-pin-content-digest-required" :: !failures);
    (match pin.proof_tool_source_uri with
    | Some uri when official_source_uri uri -> ()
    | Some _ -> failures := "verified-pin-source-not-official" :: !failures
    | None -> failures := "verified-pin-source-uri-required" :: !failures));
  List.rev !failures

let official_proof_tool_pin_validation_json ?load_error pin =
  match load_error, pin with
  | Some msg, _ ->
      let failures = [ "proof-tool-pin-load-error:" ^ msg ] in
      ( false,
        false,
        "invalid-pin",
        failures,
        `Assoc
          [
            ("format", `String "cabol-official-proof-tool-pin-validation");
            ("version", `Int 1);
            ("target", `String "MIDNIGHT-ZKIR-V1");
            ("pinProvided", `Bool true);
            ("status", `String "invalid-pin");
            ("validShape", `Bool false);
            ("verifiedOfficial", `Bool false);
            ("loadError", `String msg);
            ("failures", string_list_json failures);
            ("pin", `Null);
          ] )
  | None, None ->
      ( false,
        false,
        "no-pin-provided",
        [],
        `Assoc
          [
            ("format", `String "cabol-official-proof-tool-pin-validation");
            ("version", `Int 1);
            ("target", `String "MIDNIGHT-ZKIR-V1");
            ("pinProvided", `Bool false);
            ("status", `String "no-pin-provided");
            ("validShape", `Bool false);
            ("verifiedOfficial", `Bool false);
            ("loadError", `Null);
            ("failures", `List []);
            ("pin", `Null);
          ] )
  | None, Some pin ->
      let failures = official_proof_tool_pin_failures pin in
      let valid_shape = failures = [] in
      let verified_official = valid_shape && pin.proof_tool_verified_official in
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
            ("format", `String "cabol-official-proof-tool-pin-validation");
            ("version", `Int 1);
            ("target", `String "MIDNIGHT-ZKIR-V1");
            ("pinProvided", `Bool true);
            ("status", `String status);
            ("validShape", `Bool valid_shape);
            ("verifiedOfficial", `Bool verified_official);
            ("loadError", `Null);
            ("failures", string_list_json failures);
            ("pin", official_proof_tool_pin_to_json pin);
          ] )

let official_proof_runner_pin_failures pin =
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
  require_nonempty "pin-kind" pin.proof_runner_pin_kind;
  require_nonempty "contract-name" pin.proof_runner_contract_name;
  require_nonempty "contract-version" pin.proof_runner_contract_version;
  require_nonempty "authority" pin.proof_runner_authority;
  if
    string_is_nonempty pin.proof_runner_pin_kind
    && not
         (List.mem pin.proof_runner_pin_kind official_proof_runner_pin_kinds)
  then failures := "pin-kind-not-accepted" :: !failures;
  (match pin.proof_runner_pin_kind with
  | "official-proof-runner-command-contract"
  | "official-proof-runner-library-interface" ->
      if Option.is_none pin.proof_runner_binary_tool_name then
        failures := "binary-tool-name-required" :: !failures;
      (match pin.proof_runner_version_probe_command with
      | None -> failures := "version-probe-command-required" :: !failures
      | Some command ->
          require_command_binary command
            "version-probe-command-binary-mismatch"
            pin.proof_runner_binary_tool_name;
          require_command_token command
            "version-probe-command-missing-version-flag" "--version");
      (match pin.proof_runner_prove_and_verify_command with
      | None -> failures := "prove-and-verify-command-required" :: !failures
      | Some command ->
          require_command_binary command
            "prove-and-verify-command-binary-mismatch"
            pin.proof_runner_binary_tool_name;
          require_command_token command
            "prove-and-verify-command-must-name-subcommand"
            " prove-and-verify ";
          require_command_token command
            "prove-and-verify-command-missing-midnight-abi-placeholder"
            "<contract.midnight-abi.json>";
          require_command_token command
            "prove-and-verify-command-missing-proof-artifact-index-placeholder"
            "<contract.proof-artifacts.json>";
          require_command_token command
            "prove-and-verify-command-missing-replay-input-placeholder"
            "<replay-input.json>";
          require_command_token command
            "prove-and-verify-command-missing-proof-output-placeholder"
            "<proof-output.json>";
          require_command_token command
            "prove-and-verify-command-missing-verification-output-placeholder"
            "<verification-output.json>");
      require_list_value "supported-cli-subcommands-missing-prove-and-verify"
        "prove-and-verify" pin.proof_runner_supported_cli_subcommands;
      require_list_value "accepted-input-extensions-missing-json" ".json"
        pin.proof_runner_accepted_input_extensions;
      require_list_value "accepted-input-extensions-missing-bzkir" ".bzkir"
        pin.proof_runner_accepted_input_extensions;
      require_list_value "accepted-input-extensions-missing-prover" ".prover"
        pin.proof_runner_accepted_input_extensions;
      require_list_value "accepted-input-extensions-missing-verifier" ".verifier"
        pin.proof_runner_accepted_input_extensions;
      require_list_value "generated-output-extensions-missing-proof-json"
        ".proof.json"
        pin.proof_runner_generated_output_extensions;
      require_list_value "generated-output-extensions-missing-verification-json"
        ".verification.json" pin.proof_runner_generated_output_extensions
  | "official-proof-runner-validation-contract" ->
      if Option.is_none pin.proof_runner_prove_and_verify_command then
        failures := "prove-and-verify-command-required" :: !failures
  | _ -> ());
  if pin.proof_runner_verified_official then (
    if
      not
        (String.equal pin.proof_runner_contract_name
           Official_external_contract.selected_proof_runner_contract)
    then
      failures :=
        "verified-pin-contract-name-not-selected-proof-runner-contract"
        :: !failures;
    if
      not
        (String.equal pin.proof_runner_contract_version
           Official_external_contract.selected_proof_contract_version)
    then
      failures :=
        "verified-pin-contract-version-not-selected-proof-runner-contract"
        :: !failures;
    if not (String.equal pin.proof_runner_authority "midnight-official") then
      failures :=
        "verified-pin-authority-not-midnight-official" :: !failures;
    require_selected_optional failures
      ~mismatch:"verified-pin-source-uri-not-selected-external-contract"
      ~expected:Official_external_contract.selected_source_uri
      pin.proof_runner_source_uri;
    require_selected_optional failures
      ~mismatch:"verified-pin-content-digest-not-selected-external-contract"
      ~expected:Official_external_contract.selected_content_digest
      pin.proof_runner_content_digest;
    require_selected_optional failures
      ~missing:"verified-pin-source-repository-ref-required"
      ~mismatch:"verified-pin-source-repository-ref-not-selected-external-contract"
      ~expected:Official_external_contract.selected_source_repository_ref
      pin.proof_runner_source_repository_ref;
    if
      is_proof_runner_command_or_library_pin_kind
        pin.proof_runner_pin_kind
    then
      require_selected_optional failures
        ~missing:"verified-pin-binary-tool-name-required"
        ~mismatch:"verified-pin-binary-tool-not-selected-proof-runner"
        ~expected:
          Official_external_contract.selected_proof_runner_binary_tool_name
        pin.proof_runner_binary_tool_name;
    (match pin.proof_runner_content_digest with
    | Some digest when string_is_nonempty digest -> ()
    | _ -> failures := "verified-pin-content-digest-required" :: !failures);
    (match pin.proof_runner_source_uri with
    | Some uri when official_source_uri uri -> ()
    | Some _ -> failures := "verified-pin-source-not-official" :: !failures
    | None -> failures := "verified-pin-source-uri-required" :: !failures));
  List.rev !failures

let official_proof_runner_pin_validation_json ?load_error pin =
  match load_error, pin with
  | Some msg, _ ->
      let failures = [ "proof-runner-pin-load-error:" ^ msg ] in
      ( false,
        false,
        "invalid-pin",
        failures,
        `Assoc
          [
            ("format", `String "cabol-official-proof-runner-pin-validation");
            ("version", `Int 1);
            ("target", `String "MIDNIGHT-ZKIR-V1");
            ("pinProvided", `Bool true);
            ("status", `String "invalid-pin");
            ("validShape", `Bool false);
            ("verifiedOfficial", `Bool false);
            ("loadError", `String msg);
            ("failures", string_list_json failures);
            ("pin", `Null);
          ] )
  | None, None ->
      ( false,
        false,
        "no-pin-provided",
        [],
        `Assoc
          [
            ("format", `String "cabol-official-proof-runner-pin-validation");
            ("version", `Int 1);
            ("target", `String "MIDNIGHT-ZKIR-V1");
            ("pinProvided", `Bool false);
            ("status", `String "no-pin-provided");
            ("validShape", `Bool false);
            ("verifiedOfficial", `Bool false);
            ("loadError", `Null);
            ("failures", `List []);
            ("pin", `Null);
          ] )
  | None, Some pin ->
      let failures = official_proof_runner_pin_failures pin in
      let valid_shape = failures = [] in
      let verified_official =
        valid_shape && pin.proof_runner_verified_official
      in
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
            ("format", `String "cabol-official-proof-runner-pin-validation");
            ("version", `Int 1);
            ("target", `String "MIDNIGHT-ZKIR-V1");
            ("pinProvided", `Bool true);
            ("status", `String status);
            ("validShape", `Bool valid_shape);
            ("verifiedOfficial", `Bool verified_official);
            ("loadError", `Null);
            ("failures", string_list_json failures);
            ("pin", official_proof_runner_pin_to_json pin);
          ] )

type official_proof_tool_contract = {
  tool_configured : bool;
  tool_available : bool option;
  tool_command : string option;
  version_arg : string;
  status : string;
  discovery_status : string;
  version_probe_status : string;
  invocation_status : string;
  blockers : string list;
  json : Yojson.Safe.t;
}

type official_proof_tool_lifecycle_result = {
  proof_lifecycle_status : string;
  proof_lifecycle_contract_status : string;
  proof_lifecycle_generation_strategy : string;
  proof_lifecycle_version_probe_status : string;
  proof_lifecycle_invocation_status : string;
  proof_lifecycle_artifact_validation_status : string;
  proof_lifecycle_tool_version : string option;
  proof_lifecycle_invoked : bool;
  proof_lifecycle_succeeded : bool;
  proof_lifecycle_generated_paths : string list;
  proof_lifecycle_trusted_paths : string list;
  proof_lifecycle_failures : string list;
  proof_lifecycle_json : Yojson.Safe.t;
}

type captured_command_result = {
  captured_command : string;
  captured_exit_code : int;
  captured_stdout : string;
  captured_stderr : string;
}

type official_proof_runner_contract_result = {
  proof_runner_status : string;
  proof_runner_version_probe_status : string;
  proof_runner_version_probe_result : captured_command_result option;
  proof_runner_tool_version : string option;
  proof_runner_ready_for_replay : bool;
  proof_runner_invoked : bool;
  proof_runner_succeeded : bool;
  proof_runner_failures : string list;
  proof_runner_json : Yojson.Safe.t;
}

let official_serializer_artifact_specs circuit =
  [
    ("official-text-zkir", official_direct_artifact_path circuit "zkir");
    ( "official-zkir-source-map",
      official_direct_artifact_path circuit "zkir.map.json" );
  ]

let official_text_candidate_path circuit =
  Printf.sprintf "direct-zkir/official-text/%s.zkir.candidate" circuit

let official_text_candidate_map_path circuit =
  official_text_candidate_path circuit ^ ".map.json"

let official_ir_source_candidate_path ?ir_major circuit =
  Direct_zkir_emit.official_ir_source_candidate_path ?ir_major circuit

let official_ir_source_candidate_map_path ?ir_major circuit =
  official_ir_source_candidate_path ?ir_major circuit ^ ".map.json"

let fake_serializer_artifact_status_json ~path ~artifact_kind state =
  let content =
    match state with
    | FakeMissing -> None
    | FakeEmpty -> Some ""
    | FakePresent content | FakeStale content -> Some content
  in
  let byte_length = Option.map String.length content in
  let content_digest =
    Option.map (fun content -> Digest.string content |> Digest.to_hex) content
  in
  let check_status =
    match state with
    | FakeMissing -> "missing-output"
    | FakeEmpty -> "empty-output"
    | FakePresent _ -> "present-nonempty-output"
    | FakeStale _ -> "stale-output"
  in
  let failure =
    match state with
    | FakeMissing -> Some ("fake-official-serializer-missing-output:" ^ path)
    | FakeEmpty -> Some ("fake-official-serializer-empty-output:" ^ path)
    | FakeStale _ -> Some ("fake-official-serializer-stale-output:" ^ path)
    | FakePresent _ -> None
  in
  ( failure,
    `Assoc
      [
        ("path", `String path);
        ("artifactKind", `String artifact_kind);
        ("requiredFromSerializer", `Bool true);
        ("fakeOutputState", `String (fake_output_state_name state));
        ("checkStatus", `String check_status);
        ("present", `Bool (Option.is_some byte_length));
        ( "byteLength",
          match byte_length with Some size -> `Int size | None -> `Null );
        ( "nonEmpty",
          `Bool
            (match byte_length with Some size -> size > 0 | None -> false) );
        ( "contentDigest",
          match content_digest with
          | Some digest -> `String digest
          | None -> `Null );
        ( "digestAlgorithm",
          match content_digest with Some _ -> `String "md5" | None -> `Null
        );
        ("trustedForCurrentCompile", `Bool false);
        ( "stale",
          `Bool (match state with FakeStale _ -> true | _ -> false) );
        ("failurePhase", `String "official-serializer-artifact-lifecycle");
      ] )

type official_serializer_candidate_input_report = {
  candidate_inputs_ready : bool;
  candidate_input_status : string;
  candidate_input_failures : string list;
  candidate_input_json : Yojson.Safe.t;
}

let json_string_opt name json =
  match field_or_null name json with `String value -> Some value | _ -> None

let json_int_opt name json =
  match field_or_null name json with `Int value -> Some value | _ -> None

let json_bool_opt name json =
  match field_or_null name json with `Bool value -> Some value | _ -> None

let json_string_equals name expected json =
  match json_string_opt name json with
  | Some value -> String.equal value expected
  | None -> false

let json_bool_equals name expected json =
  match json_bool_opt name json with
  | Some value -> Bool.equal value expected
  | None -> false

let json_is_present name json =
  match field_or_null name json with `Null -> false | _ -> true

let json_list_present name json =
  match field_or_null name json with `List _ -> true | _ -> false

let json_empty_list name json =
  match field_or_null name json with `List [] -> true | _ -> false

let failure_list_from_checks checks =
  checks
  |> List.fold_left
       (fun failures (condition, failure) ->
         if condition then failures else failure :: failures)
       []
  |> List.rev

let candidate_text_line_count text =
  if text = "" then 0
  else
    let count = ref 0 in
    String.iter (fun ch -> if Char.equal ch '\n' then incr count) text;
    if Char.equal text.[String.length text - 1] '\n' then !count
    else !count + 1

let official_candidate_text_digest text =
  Digest.string (Yojson.Safe.to_string (`String text)) |> Digest.to_hex

let consecutive_line_numbers expected_count numbers =
  List.length numbers = expected_count
  && (List.mapi (fun index value -> value = index + 1) numbers
     |> List.for_all Fun.id)

let official_serializer_candidate_input_report_json ~requested_official
    ~backend_mode ~expected_contract ~serializer_pin_verified
    ~serializer_contract_pinned ~planned_circuits ~midnight_abi
    official_text =
  let expected_candidate_files =
    List.map official_text_candidate_path planned_circuits
  in
  let expected_candidate_map_files =
    List.map official_text_candidate_map_path planned_circuits
  in
  let expected_ir_source_candidate_files =
    List.map official_ir_source_candidate_path planned_circuits
  in
  let expected_ir_source_candidate_map_files =
    List.map official_ir_source_candidate_map_path planned_circuits
  in
  let actual_target = json_string_opt "target" official_text in
  let actual_format = json_string_opt "format" official_text in
  let actual_contract = json_string_opt "contract" official_text in
  let source_encoder_input =
    json_string_opt "sourceEncoderInput" official_text
  in
  let source_official_emitter =
    json_string_opt "sourceOfficialEmitter" official_text
  in
  let source_official_emitter_map =
    json_string_opt "sourceOfficialEmitterMap" official_text
  in
  let ast_circuits = string_list_field "officialTextAstCircuits" official_text in
  let candidate_circuits =
    string_list_field "officialTextCandidateCircuits" official_text
  in
  let candidate_files =
    string_list_field "officialTextCandidateFiles" official_text
  in
  let candidate_map_files =
    string_list_field "officialTextCandidateMapFiles" official_text
  in
  let ir_source_candidate_circuits =
    string_list_field "officialIrSourceJsonCandidateCircuits" official_text
  in
  let ir_source_candidate_files =
    string_list_field "officialIrSourceJsonCandidateFiles" official_text
  in
  let ir_source_candidate_map_files =
    string_list_field "officialIrSourceJsonCandidateMapFiles" official_text
  in
  let circuit_rows = assoc_list "circuits" official_text in
  let abi_contract_interface =
    field_or_null "contractInterface" midnight_abi
  in
  let abi_input_adapter_contract =
    field_or_null "inputAdapterContract" midnight_abi
  in
  let abi_declaration =
    field_or_null "declarationAbi" midnight_abi
  in
  let abi_proof_plan = field_or_null "proofPlan" midnight_abi in
  let abi_contract_interface_circuits =
    assoc_list "circuits" abi_contract_interface
    |> List.filter_map (fun row -> json_string_opt "compactName" row)
  in
  let abi_input_adapter_circuits =
    assoc_list "circuits" abi_input_adapter_contract
    |> List.filter_map (fun row -> json_string_opt "compactName" row)
  in
  let abi_declaration_entries =
    assoc_list "entries" abi_declaration
    |> List.filter_map (fun row -> json_string_opt "compactName" row)
  in
  let abi_proof_plan_circuits =
    assoc_list "circuits" abi_proof_plan
    |> List.filter_map (fun row -> json_string_opt "compactName" row)
  in
  let row_for circuit =
    List.find_opt
      (fun row ->
        match json_string_opt "compactName" row with
        | Some value -> String.equal value circuit
        | None -> false)
      circuit_rows
  in
  let circuit_failures, circuit_reports =
    planned_circuits
    |> List.map (fun circuit ->
           let expected_candidate_path = official_text_candidate_path circuit in
           let expected_map_path = official_text_candidate_map_path circuit in
           match row_for circuit with
           | None ->
               ( [ "candidate-input-circuit-row-missing:" ^ circuit ],
                 `Assoc
                   [
                     ("circuit", `String circuit);
                     ("status", `String "missing-circuit-row");
                     ("ready", `Bool false);
                     ( "expectedCandidatePath",
                       `String expected_candidate_path );
                     ("expectedCandidateMapPath", `String expected_map_path);
                     ("failures",
                      string_list_json
                        [ "candidate-input-circuit-row-missing:" ^ circuit ]);
                   ] )
           | Some row ->
               let validation =
                 field_or_null "officialTextCandidateValidation" row
               in
               let ast = field_or_null "officialTextAst" row in
               let candidate_map =
                 field_or_null "officialTextCandidateMap" row
               in
               let ir_source_validation =
                 field_or_null "officialIrSourceJsonCandidateValidation" row
               in
               let ir_source_candidate =
                 field_or_null "officialIrSourceJsonCandidate" row
               in
               let ir_source_candidate_map =
                 field_or_null "officialIrSourceJsonCandidateMap" row
               in
               let ast_digest = field_or_null "officialTextAstDigest" row in
               let candidate_digest =
                 field_or_null "officialTextCandidateDigest" row
               in
               let candidate_text =
                 json_string_opt "officialTextCandidateText" row
               in
               let candidate_byte_length =
                 json_int_opt "officialTextCandidateByteLength" row
               in
               let candidate_line_count =
                 json_int_opt "officialTextCandidateLineCount" row
               in
               let candidate_digest_value =
                 json_string_opt "officialTextCandidateDigest" row
               in
               let candidate_digest_algorithm =
                 json_string_opt "digestAlgorithm" row
               in
               let ir_source_candidate_text =
                 json_string_opt "officialIrSourceJsonCandidateText" row
               in
               let ir_source_candidate_digest =
                 field_or_null "officialIrSourceJsonCandidateDigest" row
               in
               let ir_source_candidate_digest_value =
                 json_string_opt "officialIrSourceJsonCandidateDigest" row
               in
               let ir_source_candidate_digest_algorithm =
                 json_string_opt "officialIrSourceJsonCandidateDigestAlgorithm"
                   row
               in
               let computed_candidate_byte_length =
                 Option.map String.length candidate_text
               in
               let computed_candidate_line_count =
                 Option.map candidate_text_line_count candidate_text
               in
               let computed_candidate_digest =
                 Option.map official_candidate_text_digest candidate_text
               in
               let computed_ir_source_candidate_byte_length =
                 Option.map String.length ir_source_candidate_text
               in
               let computed_ir_source_candidate_digest =
                 Option.map official_candidate_text_digest
                   ir_source_candidate_text
               in
               let candidate_byte_length_matches_text =
                 match candidate_byte_length, computed_candidate_byte_length with
                 | Some actual, Some expected -> actual = expected
                 | _ -> false
               in
               let candidate_line_count_matches_text =
                 match candidate_line_count, computed_candidate_line_count with
                 | Some actual, Some expected -> actual = expected
                 | _ -> false
               in
               let candidate_digest_matches_text =
                 match candidate_digest_value, computed_candidate_digest with
                 | Some actual, Some expected -> String.equal actual expected
                 | _ -> false
               in
               let ir_source_candidate_digest_matches_text =
                 match
                   ( ir_source_candidate_digest_value,
                     computed_ir_source_candidate_digest )
                 with
                 | Some actual, Some expected -> String.equal actual expected
                 | _ -> false
               in
               let ir_source_version =
                 field_or_null "version" ir_source_candidate
               in
               let ast_instructions = assoc_list "instructions" ast in
               let ir_source_instructions =
                 assoc_list "instructions" ir_source_candidate
               in
               let ir_source_map_memory_layout =
                 assoc_list "memoryLayout" ir_source_candidate_map
               in
               let ir_source_map_instruction_mappings =
                 assoc_list "instructionMappings" ir_source_candidate_map
               in
               let ir_source_map_digest =
                 field_or_null "irSourceCandidateDigest"
                   ir_source_candidate_map
               in
               let map_ast_digest =
                 field_or_null "officialTextAstDigest" candidate_map
               in
               let source_reference_mappings =
                 assoc_list "lineMappings" candidate_map
               in
               let source_reference_map_line_count =
                 List.length source_reference_mappings
               in
               let source_reference_map_expected_line_count =
                 json_int_opt "lineCount" candidate_map
               in
               let source_reference_map_line_numbers =
                 source_reference_mappings
                 |> List.filter_map (json_int_opt "line")
               in
               let source_map_line_count_matches_candidate =
                 match
                   ( source_reference_map_expected_line_count,
                     candidate_line_count )
                 with
                 | Some map_count, Some text_count -> map_count = text_count
                 | _ -> false
               in
               let source_map_line_mappings_match_count =
                 match source_reference_map_expected_line_count with
                 | Some map_count ->
                     source_reference_map_line_count = map_count
                 | None -> false
               in
               let source_reference_map_line_numbers_consecutive =
                 match source_reference_map_expected_line_count with
                 | Some map_count ->
                     consecutive_line_numbers map_count
                       source_reference_map_line_numbers
                 | None -> false
               in
               let ast_is_unit_return =
                 json_string_equals "returnType" "[]" ast
                 && json_int_opt "instructionCount" ast = Some 1
                 &&
                 match ast_instructions with
                 | [ instruction ] ->
                     json_string_equals "wireOpcode" "wire.return-unit"
                       instruction
                     && json_empty_list "inputWireIds" instruction
                     && json_empty_list "outputWireIds" instruction
                 | _ -> false
               in
               let ir_source_json_shape_valid =
                 (* Lane K (G0): IR 2.0 shares the 2.x schema (upstream
                    IrSource::load accepts minor 0..=1); accept both so
                    flag-on (minor:0) candidates validate. *)
                 (match
                    ( field_or_null "major" ir_source_version,
                      field_or_null "minor" ir_source_version )
                  with
                 | `Int 2, (`Int 0 | `Int 1) -> true
                 | _ -> false)
                 && json_int_opt "num_inputs" ir_source_candidate <> None
                 && json_bool_equals "do_communications_commitment" true
                      ir_source_candidate
                 &&
                 (ir_source_instructions <> []
                 || (ast_is_unit_return
                    && json_int_opt "num_inputs" ir_source_candidate = Some 0))
               in
               let ir_source_map_shape_valid =
                 json_string_equals "format"
                   "cabol-official-irsource-json-v2-candidate-map"
                   ir_source_candidate_map
                 && json_string_equals "target" "MIDNIGHT-ZKIR-V1"
                      ir_source_candidate_map
                 && json_string_equals "circuit" circuit
                      ir_source_candidate_map
                 && json_string_equals "sourceOfficialTextAstFormat"
                      "cabol-official-direct-zkir-text-ast"
                      ir_source_candidate_map
                 && json_string_equals "irSourceCandidatePath"
                      (official_ir_source_candidate_path circuit)
                      ir_source_candidate_map
                 && json_string_equals "irSourceCandidateMapPath"
                      (official_ir_source_candidate_map_path circuit)
                      ir_source_candidate_map
                 && ir_source_map_digest = ir_source_candidate_digest
                 &&
                 ((ir_source_map_memory_layout <> []
                  && ir_source_map_instruction_mappings <> [])
                 || (ast_is_unit_return
                    && json_list_present "memoryLayout"
                         ir_source_candidate_map
                    && json_list_present "instructionMappings"
                         ir_source_candidate_map
                    && ir_source_map_memory_layout = []
                    && ir_source_map_instruction_mappings = []))
               in
               let failures =
                 failure_list_from_checks
                   [
                     ( json_bool_equals "officialTextCandidateReady" true row,
                       "candidate-input-circuit-not-ready:" ^ circuit );
                     ( json_bool_equals "officialTextAstBuilt" true row,
                       "candidate-input-ast-not-built:" ^ circuit );
                     ( json_string_equals "officialTextCandidatePath"
                         expected_candidate_path row,
                       "candidate-input-candidate-path-mismatch:" ^ circuit );
                     ( json_string_equals "officialTextCandidateMapPath"
                         expected_map_path row,
                       "candidate-input-map-path-mismatch:" ^ circuit );
                     ( (match json_int_opt "officialTextCandidateByteLength" row with
                       | Some value -> value > 0
                       | None -> false),
                       "candidate-input-candidate-text-empty:" ^ circuit );
                     ( candidate_byte_length_matches_text,
                       "candidate-input-candidate-byte-length-mismatch:"
                       ^ circuit );
                     ( candidate_line_count_matches_text,
                       "candidate-input-candidate-line-count-mismatch:"
                       ^ circuit );
                     ( json_is_present "officialTextCandidateText" row,
                       "candidate-input-candidate-text-missing:" ^ circuit );
                     ( json_is_present "officialTextCandidateDigest" row,
                       "candidate-input-candidate-digest-missing:" ^ circuit );
                     ( candidate_digest_algorithm = Some "md5",
                       "candidate-input-candidate-digest-algorithm-mismatch:"
                       ^ circuit );
                     ( candidate_digest_matches_text,
                       "candidate-input-candidate-digest-mismatch:" ^ circuit );
                     ( json_is_present "officialTextAstDigest" row,
                       "candidate-input-ast-digest-missing:" ^ circuit );
                     ( json_string_equals "format"
                         "cabol-official-direct-zkir-text-ast" ast
                       && json_string_equals "target" "MIDNIGHT-ZKIR-V1" ast
                       && json_string_equals "circuit" circuit ast,
                       "candidate-input-ast-shape-invalid:" ^ circuit );
                     ( json_bool_equals "readyForOfficialTextCandidate" true
                         validation
                       && json_bool_equals "typedModelValid" true validation
                       && json_bool_equals "officialScopeReady" true validation
                       && json_bool_equals "typedPayloadsReady" true validation
                       && json_bool_equals "officialTextAstBuilt" true validation
                       && json_bool_equals "supportedOfficialTextOpcodes" true
                            validation
                       && json_bool_equals "officialTextCandidateNonEmpty" true
                            validation,
                       "candidate-input-validation-not-ready:" ^ circuit );
                     ( json_string_equals "format"
                         "cabol-official-direct-zkir-text-candidate-map"
                         candidate_map
                       && json_string_equals "target" "MIDNIGHT-ZKIR-V1"
                            candidate_map
                       && json_string_equals "circuit" circuit candidate_map
                       && json_string_equals "officialTextCandidatePath"
                            expected_candidate_path candidate_map
                       && json_string_equals "officialTextCandidateMapPath"
                            expected_map_path candidate_map
                       && json_string_equals "sourceOfficialEmitter"
                            "contract.direct-zkir-official-emitter.json"
                            candidate_map
                       && field_or_null "lineMappings" candidate_map <> `Null
                       && source_reference_mappings <> []
                       && ast_digest = map_ast_digest,
                       "candidate-input-source-map-invalid:" ^ circuit );
                     ( source_map_line_count_matches_candidate,
                       "candidate-input-source-map-line-count-mismatch:"
                       ^ circuit );
                     ( source_map_line_mappings_match_count,
                       "candidate-input-source-map-line-mapping-count-mismatch:"
                       ^ circuit );
                     ( source_reference_map_line_numbers_consecutive,
                       "candidate-input-source-map-line-sequence-mismatch:"
                       ^ circuit );
                     ( json_is_present "officialTextCandidateDigest" row,
                       "candidate-input-source-digest-missing:" ^ circuit );
                     ( json_bool_equals "officialIrSourceJsonCandidateReady"
                         true row,
                       "candidate-input-irsource-not-ready:" ^ circuit );
                     ( json_string_equals "officialIrSourceJsonVersion" "2.1"
                         row,
                       "candidate-input-irsource-version-mismatch:" ^ circuit
                     );
                     ( json_string_equals "officialIrSourceJsonFormat"
                         "midnight-zkir-ir-source-json-v2" row,
                       "candidate-input-irsource-format-mismatch:" ^ circuit
                     );
                     ( json_string_equals "officialIrSourceJsonCandidatePath"
                         (official_ir_source_candidate_path circuit) row,
                       "candidate-input-irsource-path-mismatch:" ^ circuit );
                     ( json_string_equals "officialIrSourceJsonCandidateMapPath"
                         (official_ir_source_candidate_map_path circuit) row,
                       "candidate-input-irsource-map-path-mismatch:" ^ circuit
                     );
                     ( json_is_present "officialIrSourceJsonCandidateText" row,
                       "candidate-input-irsource-text-missing:" ^ circuit );
                     ( (match computed_ir_source_candidate_byte_length with
                       | Some value -> value > 0
                       | None -> false),
                       "candidate-input-irsource-text-empty:" ^ circuit );
                     ( json_is_present "officialIrSourceJsonCandidateDigest"
                         row,
                       "candidate-input-irsource-digest-missing:" ^ circuit );
                     ( ir_source_candidate_digest_algorithm = Some "md5",
                       "candidate-input-irsource-digest-algorithm-mismatch:"
                       ^ circuit );
                     ( ir_source_candidate_digest_matches_text,
                       "candidate-input-irsource-digest-mismatch:" ^ circuit
                     );
                     ( json_string_equals "format"
                         "cabol-official-irsource-json-v2-candidate-validation"
                         ir_source_validation
                       && json_bool_equals "internalShapeReady" true
                            ir_source_validation
                       && json_bool_equals "readyForExternalValidation" true
                            ir_source_validation
                       && json_bool_equals "externalValidationImplemented"
                            false ir_source_validation
                       && json_bool_equals "readyForOfficialZkir" false
                            ir_source_validation,
                       "candidate-input-irsource-validation-not-ready:"
                       ^ circuit );
                     ( ir_source_json_shape_valid,
                       "candidate-input-irsource-json-shape-invalid:"
                       ^ circuit );
                     ( ir_source_map_shape_valid,
                       "candidate-input-irsource-map-invalid:" ^ circuit );
                   ]
               in
               ( failures,
                 `Assoc
                   [
                     ("circuit", `String circuit);
                     ( "status",
                       `String
                         (if failures = [] then "ready"
                          else "candidate-input-invalid") );
                     ("ready", `Bool (failures = []));
                     ("expectedCandidatePath", `String expected_candidate_path);
                     ("actualCandidatePath",
                      field_or_null "officialTextCandidatePath" row);
                     ("expectedCandidateMapPath", `String expected_map_path);
                     ("actualCandidateMapPath",
                      field_or_null "officialTextCandidateMapPath" row);
                     ("candidateByteLength",
                      field_or_null "officialTextCandidateByteLength" row);
                     ("candidateLineCount",
                      field_or_null "officialTextCandidateLineCount" row);
                     ( "computedCandidateByteLength",
                       option_int_json computed_candidate_byte_length );
                     ( "computedCandidateLineCount",
                       option_int_json computed_candidate_line_count );
                     ("candidateDigest", candidate_digest);
                     ( "candidateDigestAlgorithm",
                       option_string_json candidate_digest_algorithm );
                     ( "computedCandidateDigest",
                       option_string_json computed_candidate_digest );
                     ( "candidateByteLengthMatchesText",
                       `Bool candidate_byte_length_matches_text );
                     ( "candidateLineCountMatchesText",
                       `Bool candidate_line_count_matches_text );
                     ( "candidateDigestMatchesText",
                       `Bool candidate_digest_matches_text );
                     ("astDigest", ast_digest);
                     ("sourceMapAstDigest", map_ast_digest);
                     ("irSourceCandidatePath",
                      field_or_null "officialIrSourceJsonCandidatePath" row);
                     ("irSourceCandidateMapPath",
                      field_or_null "officialIrSourceJsonCandidateMapPath" row);
                     ( "irSourceCandidateByteLength",
                       option_int_json
                         computed_ir_source_candidate_byte_length );
                     ( "irSourceCandidateDigest",
                       ir_source_candidate_digest );
                     ( "irSourceCandidateDigestAlgorithm",
                       option_string_json
                         ir_source_candidate_digest_algorithm );
                     ( "computedIrSourceCandidateDigest",
                       option_string_json computed_ir_source_candidate_digest );
                     ( "irSourceCandidateDigestMatchesText",
                       `Bool ir_source_candidate_digest_matches_text );
                     ( "irSourceCandidateInstructionCount",
                       field_or_null
                         "officialIrSourceJsonCandidateInstructionCount" row );
                     ( "irSourceCandidateNumInputs",
                       field_or_null
                         "officialIrSourceJsonCandidateNumInputs" row );
                     ( "irSourceMapMemoryLayoutCount",
                       `Int (List.length ir_source_map_memory_layout) );
                     ( "irSourceMapInstructionMappingCount",
                       `Int (List.length ir_source_map_instruction_mappings) );
                     ("irSourceCandidateValidation", ir_source_validation);
                     ( "sourceReferenceMapLineCount",
                       `Int source_reference_map_line_count );
                     ( "sourceReferenceMapExpectedLineCount",
                       option_int_json
                         source_reference_map_expected_line_count );
                     ( "sourceReferenceMapLineNumbersConsecutive",
                       `Bool source_reference_map_line_numbers_consecutive
                     );
                     ("candidateValidation", validation);
                     ("failures", string_list_json failures);
                   ] ))
    |> List.split
  in
  let circuit_failures = List.concat circuit_failures in
  let base_failures =
    if not requested_official then []
    else
      failure_list_from_checks
        [
          (serializer_pin_verified, "candidate-input-serializer-pin-not-verified");
          (serializer_contract_pinned, "candidate-input-serializer-contract-not-pinned");
          ( json_string_equals "format" "cabol-midnight-abi" midnight_abi,
            "candidate-input-abi-format-mismatch" );
          ( json_string_equals "target" "MIDNIGHT-ZKIR-V1" midnight_abi,
            "candidate-input-abi-target-mismatch" );
          ( json_string_equals "contract" expected_contract midnight_abi,
            "candidate-input-abi-contract-mismatch" );
          ( json_string_equals "abiVersion" midnight_abi_version midnight_abi,
            "candidate-input-abi-version-mismatch" );
          ( (match json_int_opt "abiSchemaVersion" midnight_abi with
            | Some version -> version = midnight_abi_schema_version
            | None -> false),
            "candidate-input-abi-schema-version-mismatch" );
          ( json_string_equals "backendMode" (backend_mode_name backend_mode)
              midnight_abi,
            "candidate-input-abi-backend-mode-mismatch" );
          ( json_bool_equals "officialZkir" false midnight_abi,
            "candidate-input-abi-official-zkir-claim" );
          ( json_bool_equals "rawZkirEmitted" false midnight_abi,
            "candidate-input-abi-raw-zkir-claim" );
          ( json_string_equals "format" "cabol-midnight-contract-interface"
              abi_contract_interface,
            "candidate-input-abi-contract-interface-missing" );
          ( json_string_equals "format"
              "cabol-midnight-input-adapter-contract"
              abi_input_adapter_contract,
            "candidate-input-abi-input-adapter-missing" );
          ( (match json_int_opt "version" abi_declaration with
            | Some version -> version = midnight_abi_schema_version
            | None -> false),
            "candidate-input-abi-declaration-missing" );
          ( abi_contract_interface_circuits = planned_circuits,
            "candidate-input-abi-contract-interface-circuit-mismatch" );
          ( abi_input_adapter_circuits = planned_circuits,
            "candidate-input-abi-input-adapter-circuit-mismatch" );
          ( abi_declaration_entries = planned_circuits,
            "candidate-input-abi-declaration-entry-mismatch" );
          ( abi_proof_plan_circuits = planned_circuits,
            "candidate-input-abi-proof-plan-circuit-mismatch" );
          (planned_circuits <> [], "candidate-input-no-planned-circuits");
          ( actual_target = Some "MIDNIGHT-ZKIR-V1",
            "candidate-input-target-mismatch" );
          ( actual_format
            = Some "cabol-official-direct-zkir-text-candidate",
            "candidate-input-format-mismatch" );
          ( actual_contract = Some expected_contract,
            "candidate-input-contract-mismatch" );
          ( json_bool_equals "officialZkir" false official_text,
            "candidate-input-official-zkir-claim" );
          ( json_bool_equals "rawZkirEmitted" false official_text,
            "candidate-input-raw-zkir-claim" );
          ( bool_field_or_default "officialTextCandidateEmitted" ~default:false
              official_text,
            "candidate-input-files-not-emitted" );
          ( ast_circuits = planned_circuits,
            "candidate-input-ast-circuit-list-mismatch" );
          ( candidate_circuits = planned_circuits,
            "candidate-input-circuit-list-mismatch" );
          ( candidate_files = expected_candidate_files,
            "candidate-input-candidate-file-list-mismatch" );
          ( candidate_map_files = expected_candidate_map_files,
            "candidate-input-candidate-map-file-list-mismatch" );
          ( bool_field_or_default "officialIrSourceJsonCandidateEmitted"
              ~default:false official_text,
            "candidate-input-irsource-files-not-emitted" );
          ( ir_source_candidate_circuits = planned_circuits,
            "candidate-input-irsource-circuit-list-mismatch" );
          ( ir_source_candidate_files = expected_ir_source_candidate_files,
            "candidate-input-irsource-file-list-mismatch" );
          ( ir_source_candidate_map_files
            = expected_ir_source_candidate_map_files,
            "candidate-input-irsource-map-file-list-mismatch" );
          ( List.length circuit_rows = List.length planned_circuits,
            "candidate-input-circuit-row-count-mismatch" );
          ( source_encoder_input = Some "contract.direct-zkir-encoder-input.json",
            "candidate-input-source-encoder-mismatch" );
          ( source_official_emitter
            = Some "contract.direct-zkir-official-emitter.json",
            "candidate-input-source-emitter-mismatch" );
          ( source_official_emitter_map
            = Some "contract.direct-zkir-official-emitter.map.json",
            "candidate-input-source-emitter-map-mismatch" );
        ]
  in
  let failures =
    if requested_official then List.rev base_failures @ circuit_failures else []
  in
  let ready = requested_official && failures = [] in
  let status =
    if not requested_official then "not-run-not-requested"
    else if ready then "candidate-inputs-ready"
    else "candidate-inputs-invalid"
  in
  {
    candidate_inputs_ready = ready;
    candidate_input_status = status;
    candidate_input_failures = failures;
    candidate_input_json =
      `Assoc
        [
          ("format", `String "cabol-official-serializer-candidate-input-readiness");
          ("version", `Int 1);
          ("target", `String "MIDNIGHT-ZKIR-V1");
          ("requestedOfficial", `Bool requested_official);
          ("backendMode", `String (backend_mode_name backend_mode));
          ("status", `String status);
          ("ready", `Bool ready);
          ("officialZkir", `Bool false);
          ("rawZkirEmitted", `Bool false);
          ("expectedContract", `String expected_contract);
          ("actualContract", option_string_json actual_contract);
          ("serializerPinVerifiedOfficial", `Bool serializer_pin_verified);
          ("serializerContractPinned", `Bool serializer_contract_pinned);
          ("midnightAbiSidecarArtifact", `String midnight_abi_artifact_name);
          ("midnightAbiSidecarExpected", `Bool true);
          ( "midnightAbiSidecar",
            `Assoc
              [
                ("format", field_or_null "format" midnight_abi);
                ("version", field_or_null "version" midnight_abi);
                ("target", field_or_null "target" midnight_abi);
                ("contract", field_or_null "contract" midnight_abi);
                ("abiVersion", field_or_null "abiVersion" midnight_abi);
                ( "abiSchemaVersion",
                  field_or_null "abiSchemaVersion" midnight_abi );
                ("backendMode", field_or_null "backendMode" midnight_abi);
                ("officialZkir", field_or_null "officialZkir" midnight_abi);
                ( "rawZkirEmitted",
                  field_or_null "rawZkirEmitted" midnight_abi );
                ( "contractInterfaceCircuits",
                  string_list_json abi_contract_interface_circuits );
                ( "inputAdapterCircuits",
                  string_list_json abi_input_adapter_circuits );
                ( "declarationEntries",
                  string_list_json abi_declaration_entries );
                ( "proofPlanCircuits",
                  string_list_json abi_proof_plan_circuits );
              ] );
          ("sourceEncoderInput", option_string_json source_encoder_input);
          ("sourceOfficialEmitter", option_string_json source_official_emitter);
          ( "sourceOfficialEmitterMap",
            option_string_json source_official_emitter_map );
          ("plannedCircuitCount", `Int (List.length planned_circuits));
          ("plannedCircuits", string_list_json planned_circuits);
          ("officialTextAstCircuits", string_list_json ast_circuits);
          ("officialTextCandidateCircuits", string_list_json candidate_circuits);
          ("expectedCandidateFiles", string_list_json expected_candidate_files);
          ("actualCandidateFiles", string_list_json candidate_files);
          ( "expectedCandidateMapFiles",
            string_list_json expected_candidate_map_files );
          ("actualCandidateMapFiles", string_list_json candidate_map_files);
          ( "expectedIrSourceCandidateFiles",
            string_list_json expected_ir_source_candidate_files );
          ( "actualIrSourceCandidateFiles",
            string_list_json ir_source_candidate_files );
          ( "expectedIrSourceCandidateMapFiles",
            string_list_json expected_ir_source_candidate_map_files );
          ( "actualIrSourceCandidateMapFiles",
            string_list_json ir_source_candidate_map_files );
          ( "officialIrSourceJsonCandidateCircuits",
            string_list_json ir_source_candidate_circuits );
          ("circuitInputChecks", `List circuit_reports);
          ("failures", string_list_json failures);
        ];
  }

type official_fake_serializer_lifecycle_result = {
  fake_serializer_status : string;
  fake_serializer_version_probe_status : string;
  fake_serializer_candidate_input_status : string;
  fake_serializer_invocation_status : string;
  fake_serializer_artifact_validation_status : string;
  fake_serializer_validation_command_status : string;
  fake_serializer_version : string option;
  fake_serializer_failures : string list;
  fake_serializer_json : Yojson.Safe.t;
}

let official_fake_serializer_lifecycle_json ~requested_official
    ~candidate_input_report ~circuits fake_lifecycle =
  let version_stdout =
    String.trim fake_lifecycle.serializer_version_stdout
  in
  let version_probe_status =
    if not requested_official then "not-run-not-requested"
    else if fake_lifecycle.serializer_version_exit_code <> 0 then
      "fake-version-probe-failed-nonzero-exit"
    else if version_stdout = "" then "fake-version-probe-failed-empty-output"
    else
      match fake_lifecycle.serializer_compatible_version_prefix with
      | Some prefix when not (string_has_prefix ~prefix version_stdout) ->
          "fake-version-probe-incompatible-version"
      | _ -> "fake-version-probe-succeeded"
  in
  let version_failures =
    match version_probe_status with
    | "fake-version-probe-succeeded" | "not-run-not-requested" -> []
    | "fake-version-probe-failed-nonzero-exit" ->
        [ "fake-official-serializer-version-probe-nonzero-exit" ]
    | "fake-version-probe-failed-empty-output" ->
        [ "fake-official-serializer-version-probe-empty-output" ]
    | "fake-version-probe-incompatible-version" ->
        [ "fake-official-serializer-version-incompatible" ]
    | _ -> [ "fake-official-serializer-version-probe-failed" ]
  in
  let version_ok = version_failures = [] && requested_official in
  let candidate_input_status =
    if not requested_official then "not-run-not-requested"
    else if not version_ok then "not-run-version-probe-failed"
    else if candidate_input_report.candidate_inputs_ready then
      "fake-candidate-input-validation-succeeded"
    else "fake-candidate-input-validation-failed"
  in
  let candidate_failures =
    match candidate_input_status with
    | "fake-candidate-input-validation-succeeded" | "not-run-not-requested"
    | "not-run-version-probe-failed" ->
        []
    | "fake-candidate-input-validation-failed" ->
        "fake-official-serializer-candidate-inputs-invalid"
        :: candidate_input_report.candidate_input_failures
    | _ -> [ "fake-official-serializer-candidate-input-validation-failed" ]
  in
  let candidate_ok =
    version_ok && String.equal candidate_input_status
      "fake-candidate-input-validation-succeeded"
  in
  let invocation_status =
    if not requested_official then "not-invoked-not-requested"
    else if not version_ok then "not-invoked-version-probe-failed"
    else if not candidate_ok then
      "not-invoked-candidate-input-validation-failed"
    else if fake_lifecycle.serializer_invocation_exit_code <> 0 then
      "fake-invocation-failed-nonzero-exit"
    else "fake-invocation-succeeded"
  in
  let invocation_failures =
    match invocation_status with
    | "fake-invocation-succeeded" | "not-invoked-not-requested"
    | "not-invoked-version-probe-failed"
    | "not-invoked-candidate-input-validation-failed" ->
        []
    | "fake-invocation-failed-nonzero-exit" ->
        [ "fake-official-serializer-invocation-nonzero-exit" ]
    | _ -> [ "fake-official-serializer-invocation-failed" ]
  in
  let artifact_failures, artifact_rows =
    if String.equal invocation_status "fake-invocation-succeeded" then
      circuits
      |> List.concat_map (fun circuit ->
             official_serializer_artifact_specs circuit
             |> List.map (fun (artifact_kind, path) ->
                    fake_serializer_artifact_status_json ~path ~artifact_kind
                      (official_fake_output_state_for_path
                         fake_lifecycle.serializer_outputs path)))
      |> List.split
    else ([], [])
  in
  let artifact_failures = List.filter_map Fun.id artifact_failures in
  let artifact_validation_status =
    if not (String.equal invocation_status "fake-invocation-succeeded") then
      "not-run-invocation-not-successful"
    else if artifact_failures = [] then
      "fake-artifacts-present-nonempty-current"
    else "fake-artifact-validation-failed"
  in
  let validation_command_status =
    if not (String.equal invocation_status "fake-invocation-succeeded") then
      "not-run-invocation-not-successful"
    else if artifact_failures <> [] then "not-run-artifact-validation-failed"
    else if fake_lifecycle.serializer_validation_exit_code <> 0 then
      "fake-validation-command-failed-nonzero-exit"
    else "fake-validation-command-succeeded"
  in
  let validation_failures =
    match validation_command_status with
    | "fake-validation-command-succeeded" | "not-run-invocation-not-successful"
    | "not-run-artifact-validation-failed" ->
        []
    | "fake-validation-command-failed-nonzero-exit" ->
        [ "fake-official-serializer-validation-command-nonzero-exit" ]
    | _ -> [ "fake-official-serializer-validation-command-failed" ]
  in
  let failures =
    version_failures @ candidate_failures @ invocation_failures
    @ artifact_failures @ validation_failures
  in
  let fake_status =
    if not requested_official then "not-requested"
    else if failures = [] then "fake-serializer-lifecycle-complete-untrusted"
    else "fake-serializer-lifecycle-failed"
  in
  let fake_serializer_version =
    match version_probe_status with
    | "fake-version-probe-succeeded" -> Some version_stdout
    | _ -> None
  in
  let json =
    `Assoc
      [
        ("format", `String "cabol-official-serializer-fake-lifecycle");
        ("version", `Int 1);
        ("target", `String "MIDNIGHT-ZKIR-V1");
        ("enabled", `Bool true);
        ("requestedOfficial", `Bool requested_official);
        ("status", `String fake_status);
        ("officialZkir", `Bool false);
        ("rawZkirEmitted", `Bool false);
        ( "candidateInputsReady",
          `Bool candidate_input_report.candidate_inputs_ready );
        ( "candidateInputValidationStatus",
          `String candidate_input_status );
        ( "candidateInputReadiness",
          candidate_input_report.candidate_input_json );
        ("versionProbeStatus", `String version_probe_status);
        ("versionProbeExitCode", `Int fake_lifecycle.serializer_version_exit_code);
        ("versionProbeOutput", `String version_stdout);
        ( "compatibleVersionPrefix",
          option_string_json
            fake_lifecycle.serializer_compatible_version_prefix );
        ( "versionCompatible",
          match fake_serializer_version with
          | Some _ -> `Bool true
          | None ->
              if requested_official
                 && fake_lifecycle.serializer_version_exit_code = 0
                 && version_stdout <> ""
              then `Bool false
              else `Null );
        ("serializerVersion", option_string_json fake_serializer_version);
        ("invocationStatus", `String invocation_status);
        ("invocationExitCode", `Int fake_lifecycle.serializer_invocation_exit_code);
        ( "artifactValidationStatus",
          `String artifact_validation_status );
        ( "validationCommandStatus",
          `String validation_command_status );
        ( "validationCommandExitCode",
          `Int fake_lifecycle.serializer_validation_exit_code );
        ("requiredSerializerArtifactCount", `Int (List.length artifact_rows));
        ("artifactChecks", `List artifact_rows);
        ("failures", string_list_json failures);
        ( "message",
          `String
            (if not requested_official then
               "Fake official serializer lifecycle was configured but official-direct-zkir was not requested."
             else if failures = [] then
               "Fake official serializer lifecycle produced complete text outputs, but CABOL keeps them untrusted and does not enable official ZKIR success."
             else
               "Fake official serializer lifecycle failed closed before any official text artifact could be trusted.") );
      ]
  in
  {
    fake_serializer_status = fake_status;
    fake_serializer_version_probe_status = version_probe_status;
    fake_serializer_candidate_input_status = candidate_input_status;
    fake_serializer_invocation_status = invocation_status;
    fake_serializer_artifact_validation_status = artifact_validation_status;
    fake_serializer_validation_command_status = validation_command_status;
    fake_serializer_version;
    fake_serializer_failures = failures;
    fake_serializer_json = json;
  }

let official_fake_serializer_lifecycle_disabled_json =
  `Assoc
    [
      ("format", `String "cabol-official-serializer-fake-lifecycle");
      ("version", `Int 1);
      ("target", `String "MIDNIGHT-ZKIR-V1");
      ("enabled", `Bool false);
      ("status", `String "not-configured");
      ("officialZkir", `Bool false);
      ("rawZkirEmitted", `Bool false);
      ("failures", `List []);
    ]

let read_file_if_exists path =
  if Sys.file_exists path then
    let ic = open_in_bin path in
    Fun.protect
      ~finally:(fun () -> close_in_noerr ic)
      (fun () -> really_input_string ic (in_channel_length ic))
  else ""

let remove_file_if_exists path =
  if Sys.file_exists path then try Sys.remove path with Sys_error _ -> ()

(* M49: user-configured official-tool invocations used to run without any
   wall-clock bound — a hung tool wedged the compile forever. The bounded
   runner polls with a deadline (default 900s, overridable via
   CABOL_MIDNIGHT_TOOL_TIMEOUT_SECONDS), SIGKILLs on expiry and reports
   exit code 124 (the conventional timeout status). Shell redirections
   capture stdout/stderr, so no descriptor juggling is needed. *)
let tool_timeout_seconds () =
  match Sys.getenv_opt "CABOL_MIDNIGHT_TOOL_TIMEOUT_SECONDS" with
  | Some v -> (try max 1 (int_of_string (String.trim v)) with _ -> 900)
  | None -> 900

let run_shell_command_bounded ?(timeout_seconds = tool_timeout_seconds ())
    ?stdout_path ?stderr_path command =
  let default_log tag = Filename.temp_file ("cabol-midnight-tool-" ^ tag ^ "-") ".log" in
  let stdout_path = match stdout_path with Some p -> p | None -> default_log "out" in
  let stderr_path = match stderr_path with Some p -> p | None -> default_log "err" in
  let redirected =
    Printf.sprintf "%s > %s 2> %s" command (Filename.quote stdout_path)
      (Filename.quote stderr_path)
  in
  let argv = [ "/bin/sh"; "-c"; redirected ] in
  let pid =
    Unix.create_process "/bin/sh" (Array.of_list argv) Unix.stdin Unix.stdout Unix.stderr
  in
  (* DEF-E-18: SIGKILL of the shell alone leaves the real tool running when
     the configured command is compound (`tool & wait`, `a && b`): the child
     survives, reparented, still holding the output directory. On the timeout
     path, capture the shell's live descendants first (after the shell dies
     they are reparented and unfindable) and kill the tree bottom-up.
     Best-effort and documented: a tool that spawns a new child inside the
     capture window, or a tree deeper than the bounded walk, can still
     escape; pgrep unavailability degrades to the plain shell kill. *)
  let pgrep_children who =
    let command = Printf.sprintf "pgrep -P %d" who in
    match (try Some (Unix.open_process_in command) with _ -> None) with
    | None -> []
    | Some ic ->
        let buffer = Buffer.create 64 in
        let chunk = Bytes.create 256 in
        let rec drain () =
          match input ic chunk 0 (Bytes.length chunk) with
          | 0 -> ()
          | n ->
              Buffer.add_subbytes buffer chunk 0 n;
              drain ()
        in
        (try drain () with _ -> ());
        ignore (Unix.close_process_in ic);
        Buffer.contents buffer
        |> String.split_on_char '\n'
        |> List.filter_map (fun line ->
               match String.trim line with
               | "" -> None
               | text -> int_of_string_opt text)
  in
  let kill_descendants who =
    let rec kill_tree who depth =
      if depth <= 0 then []
      else begin
        let children = pgrep_children who in
        List.iter (fun child -> ignore (kill_tree child (depth - 1))) children;
        (try Unix.kill who Sys.sigkill with _ -> ());
        who :: children
      end
    in
    ignore (kill_tree who 4)
  in
  let deadline = Unix.gettimeofday () +. float_of_int timeout_seconds in
  let rec poll () =
    let waited, status = Unix.waitpid [ Unix.WNOHANG ] pid in
    if waited = pid then
      match status with
      | Unix.WEXITED code -> code
      | Unix.WSIGNALED signal -> 128 + signal
      | Unix.WSTOPPED signal -> 128 + signal
    else if Unix.gettimeofday () > deadline then begin
      (* kill the shell's whole captured tree, shell included *)
      (try
         let shell_children = pgrep_children pid in
         List.iter kill_descendants shell_children;
         Unix.kill pid Sys.sigkill
       with _ -> (try Unix.kill pid Sys.sigkill with _ -> ()));
      (match Unix.waitpid [] pid with
       | _, Unix.WEXITED _ | _, Unix.WSIGNALED _ | _, Unix.WSTOPPED _ -> 124
       | exception _ -> 124)
    end
    else begin
      Unix.sleep 1;
      poll ()
    end
  in
  let exit_code = poll () in
  (exit_code, stdout_path, stderr_path)

let run_captured_shell_command command =
  let stdout_path = Filename.temp_file "cabol-zkir-validator-stdout" ".log" in
  let stderr_path = Filename.temp_file "cabol-zkir-validator-stderr" ".log" in
  let exit_code, out_path, _err_path =
    run_shell_command_bounded
      ~stdout_path ~stderr_path command
  in
  ignore out_path;
  let stdout = read_file_if_exists stdout_path in
  let stderr = read_file_if_exists stderr_path in
  remove_file_if_exists stdout_path;
  remove_file_if_exists stderr_path;
  {
    captured_command = command;
    captured_exit_code = exit_code;
    captured_stdout = stdout;
    captured_stderr = stderr;
  }

let captured_command_status result =
  if result.captured_exit_code = 0 then "succeeded" else "failed"

let captured_command_json result =
  `Assoc
    [
      ("command", `String result.captured_command);
      ("status", `String (captured_command_status result));
      ("exitCode", `Int result.captured_exit_code);
      ("stdout", `String (String.trim result.captured_stdout));
      ("stderr", `String (String.trim result.captured_stderr));
    ]

let redacted_command_output_json stream value =
  let trimmed = String.trim value in
  `Assoc
    [
      ("stream", `String stream);
      ("redacted", `Bool true);
      ("byteLength", `Int (String.length trimmed));
      ("digest", `String (Digest.string trimmed |> Digest.to_hex));
      ("digestAlgorithm", `String "md5");
      ( "redactionStatus",
        `String "stdout-stderr-length-and-digest-only-v1" );
    ]

let rec redact_command_output_fields_json = function
  | `Assoc fields ->
      `Assoc
        (fields
        |> List.map (fun (name, value) ->
               match name, value with
               | ("stdout" | "stderr"), `String text ->
                   (name, redacted_command_output_json name text)
               | _ -> (name, redact_command_output_fields_json value)))
  | `List values -> `List (List.map redact_command_output_fields_json values)
  | value -> value

let official_serializer_validation_command ~tool_command ~candidate_path =
  Printf.sprintf "%s mock-compile %s" (Filename.quote tool_command)
    (Filename.quote candidate_path)

let write_file_atomically path content =
  ensure_dir (Filename.dirname path);
  let tmp_path =
    Printf.sprintf "%s.tmp.%d.%d" path (Unix.getpid ()) (Random.bits ())
  in
  try
    write_file tmp_path content;
    Sys.rename tmp_path path
  with exn ->
    remove_file_if_exists tmp_path;
    raise exn

let copy_file_atomically ~source ~destination =
  if not (Sys.file_exists source) then
    invalid_arg ("missing source file for atomic copy: " ^ source);
  let content = read_file_if_exists source in
  write_file_atomically destination content;
  content

let official_serializer_external_validation_json ~requested_official
    ~output_dir ~official_serializer_tool_config ~candidate_input_report
    official_text =
  let serializer_contract =
    field_or_null "officialSerializerContract" official_text
  in
  let validation_command_template =
    match
      field_or_null "serializerPinValidation" serializer_contract
      |> field_or_null "pin" |> field_or_null "validationCommand"
    with
    | `String value -> Some value
    | _ -> None
  in
  let tool_command = official_serializer_tool_config.serializer_command in
  let version_arg =
    official_serializer_tool_config.serializer_version_arg
    |> Option.value ~default:official_serializer_tool_default_version_arg
  in
  let tool_available =
    Option.map (fun command -> command_exists command) tool_command
  in
  let fake_lifecycle_configured =
    Option.is_some official_serializer_tool_config.serializer_fake_lifecycle
  in
  let planned_circuits =
    string_list_field "officialIrSourceJsonCandidateCircuits" official_text
  in
  let candidate_files =
    string_list_field "officialIrSourceJsonCandidateFiles" official_text
  in
  let stale_artifacts =
    official_direct_existing_artifacts ~output_dir
    |> List.filter (fun path ->
           let suffix_len suffix =
             let suffix_len = String.length suffix in
             String.length path >= suffix_len
             && String.sub path (String.length path - suffix_len) suffix_len
                = suffix
           in
           suffix_len ".zkir" || suffix_len ".zkir.map.json")
  in
  let not_run status failures message =
    `Assoc
      [
        ("format", `String "cabol-official-irsource-external-validation");
        ("version", `Int 1);
        ("target", `String "MIDNIGHT-ZKIR-V1");
        ("implemented", `Bool true);
        ("requestedOfficial", `Bool requested_official);
        ("status", `String status);
        ("invoked", `Bool false);
        ("officialZkir", `Bool false);
        ("rawZkirEmitted", `Bool false);
        ("toolCommand", option_string_json tool_command);
        ("toolAvailable", option_bool_json tool_available);
        ("versionProbeArgument", `String version_arg);
        ("versionProbeStatus", `String ("not-run-" ^ status));
        ("versionProbe", `Null);
        ( "validationCommandTemplate",
          option_string_json validation_command_template );
        ("validationCommandStatus", `String ("not-run-" ^ status));
        ("candidateInputValidationStatus",
         `String candidate_input_report.candidate_input_status);
        ("candidateInputsReady",
         `Bool candidate_input_report.candidate_inputs_ready);
        ("plannedCircuits", string_list_json planned_circuits);
        ("candidateFiles", string_list_json candidate_files);
        ("validationRuns", `List []);
        ("validatedCircuitCount", `Int 0);
        ("externalValidationSucceeded", `Bool false);
        ("readyForPromotion", `Bool false);
        ("promoted", `Bool false);
        ("failures", string_list_json failures);
        ("message", `String message);
      ]
  in
  if not requested_official then
    not_run "not-requested" []
      "External IrSource validation was not requested for this backend mode."
  else if fake_lifecycle_configured then
    not_run "fake-lifecycle-configured"
      [ "official-irsource-validation-skipped-fake-lifecycle-configured" ]
      "Fake serializer lifecycle is configured; CABOL does not also run the real external validator."
  else if stale_artifacts <> [] then
    not_run "stale-official-artifacts-present"
      ("stale-official-serializer-artifacts-present" :: stale_artifacts)
      "Stale official serializer artifacts are present; external validation is skipped until they are removed."
  else
    match tool_command, tool_available with
    | None, _ ->
        not_run "tool-not-configured"
          [ "official-irsource-validator-tool-not-configured" ]
          "No official serializer validator command is configured."
    | Some _, Some false ->
        not_run "tool-missing" [ "official-irsource-validator-tool-missing" ]
          "The configured official serializer validator command is missing."
    | Some command, _ ->
        if not candidate_input_report.candidate_inputs_ready then
          not_run "candidate-inputs-invalid"
            ("official-irsource-validator-candidate-inputs-invalid"
            :: candidate_input_report.candidate_input_failures)
            "External IrSource validation was skipped because local candidate preflight failed."
        else if Option.is_none validation_command_template then
          not_run "validation-command-missing"
            [ "official-irsource-validation-command-missing" ]
            "External IrSource validation was skipped because the pinned contract has no validation command."
        else if candidate_files = [] then
          not_run "candidate-files-missing"
            [ "official-irsource-validation-candidate-files-missing" ]
            "External IrSource validation was skipped because no candidate files were emitted."
        else
          let version_command =
            Printf.sprintf "%s %s" (Filename.quote command)
              (Filename.quote version_arg)
          in
          let version_probe = run_captured_shell_command version_command in
          let version_ok =
            version_probe.captured_exit_code = 0
            && String.trim version_probe.captured_stdout <> ""
          in
          if not version_ok then
            `Assoc
              [
                ( "format",
                  `String "cabol-official-irsource-external-validation" );
                ("version", `Int 1);
                ("target", `String "MIDNIGHT-ZKIR-V1");
                ("implemented", `Bool true);
                ("requestedOfficial", `Bool true);
                ("status", `String "version-probe-failed");
                ("invoked", `Bool false);
                ("officialZkir", `Bool false);
                ("rawZkirEmitted", `Bool false);
                ("toolCommand", option_string_json tool_command);
                ("toolAvailable", option_bool_json tool_available);
                ("versionProbeArgument", `String version_arg);
                ("versionProbeStatus", `String "version-probe-failed");
                ("versionProbe", captured_command_json version_probe);
                ( "validationCommandTemplate",
                  option_string_json validation_command_template );
                ( "validationCommandStatus",
                  `String "not-run-version-probe-failed" );
                ("candidateInputValidationStatus",
                 `String candidate_input_report.candidate_input_status);
                ("candidateInputsReady",
                 `Bool candidate_input_report.candidate_inputs_ready);
                ("plannedCircuits", string_list_json planned_circuits);
                ("candidateFiles", string_list_json candidate_files);
                ("validationRuns", `List []);
                ("validatedCircuitCount", `Int 0);
                ("externalValidationSucceeded", `Bool false);
                ("readyForPromotion", `Bool false);
                ("promoted", `Bool false);
                ( "failures",
                  string_list_json
                    [ "official-irsource-validator-version-probe-failed" ] );
                ( "message",
                  `String
                    "The configured official serializer validator failed its version probe." );
              ]
          else
            let runs =
              planned_circuits
              |> List.map (fun circuit ->
                     let rel_path = official_ir_source_candidate_path circuit in
                     let full_path = Filename.concat output_dir rel_path in
                     let command =
                       official_serializer_validation_command ~tool_command:command
                         ~candidate_path:full_path
                     in
                     let result = run_captured_shell_command command in
                     let ok = result.captured_exit_code = 0 in
                     ( ok,
                       `Assoc
                         [
                           ("circuit", `String circuit);
                           ("candidatePath", `String rel_path);
                           ("candidateFullPath", `String full_path);
                           ( "candidateMapPath",
                             `String (official_ir_source_candidate_map_path circuit)
                           );
                           ("command", `String command);
                           ("status", `String (if ok then "succeeded" else "failed"));
                           ("exitCode", `Int result.captured_exit_code);
                           ("stdout", `String (String.trim result.captured_stdout));
                           ("stderr", `String (String.trim result.captured_stderr));
                         ] ))
            in
            let successes, run_jsons = List.split runs in
            let all_ok = List.for_all Fun.id successes in
            let failure_codes =
              if all_ok then []
              else [ "official-irsource-validator-command-failed" ]
            in
            `Assoc
              [
                ( "format",
                  `String "cabol-official-irsource-external-validation" );
                ("version", `Int 1);
                ("target", `String "MIDNIGHT-ZKIR-V1");
                ("implemented", `Bool true);
                ("requestedOfficial", `Bool true);
                ( "status",
                  `String
                    (if all_ok then "external-validation-succeeded"
                     else "external-validation-failed") );
                ("invoked", `Bool true);
                ("officialZkir", `Bool false);
                ("rawZkirEmitted", `Bool false);
                ("toolCommand", option_string_json tool_command);
                ("toolAvailable", option_bool_json tool_available);
                ("versionProbeArgument", `String version_arg);
                ("versionProbeStatus", `String "version-probe-succeeded");
                ("versionProbe", captured_command_json version_probe);
                ( "validationCommandTemplate",
                  option_string_json validation_command_template );
                ( "validationCommandStatus",
                  `String
                    (if all_ok then "validation-command-succeeded"
                     else "validation-command-failed") );
                ("candidateInputValidationStatus",
                 `String candidate_input_report.candidate_input_status);
                ("candidateInputsReady",
                 `Bool candidate_input_report.candidate_inputs_ready);
                ("plannedCircuits", string_list_json planned_circuits);
                ("candidateFiles", string_list_json candidate_files);
                ("validationRuns", `List run_jsons);
                ( "validatedCircuitCount",
                  `Int (List.length (List.filter Fun.id successes)) );
                ("externalValidationSucceeded", `Bool all_ok);
                ("readyForPromotion", `Bool all_ok);
                ("promoted", `Bool false);
                ("failures", string_list_json failure_codes);
                ( "message",
                  `String
                    (if all_ok then
                       "Generated IrSource candidates passed the configured external validator, but CABOL has not promoted them to official artifacts yet."
                     else
                       "At least one generated IrSource candidate failed the configured external validator.") );
              ]

type official_serializer_promotion_result = {
  promotion_status : string;
  promotion_invoked : bool;
  promotion_succeeded : bool;
  promotion_promoted_paths : string list;
  promotion_failures : string list;
  promotion_json : Yojson.Safe.t;
}

let official_serializer_no_promotion status failures message
    ~requested_official ~external_validation official_text =
  let planned_circuits =
    string_list_field "officialIrSourceJsonCandidateCircuits" official_text
  in
  let external_validation_status =
    match json_string_opt "status" external_validation with
    | Some value -> value
    | None -> "unknown"
  in
  let json =
    `Assoc
      [
        ("format", `String "cabol-official-irsource-promotion");
        ("version", `Int 1);
        ("target", `String "MIDNIGHT-ZKIR-V1");
        ("requestedOfficial", `Bool requested_official);
        ("status", `String status);
        ("invoked", `Bool false);
        ("promoted", `Bool false);
        ("officialZkir", `Bool false);
        ("rawZkirEmitted", `Bool false);
        ("externalValidationStatus", `String external_validation_status);
        ( "externalValidationSucceeded",
          field_or_null "externalValidationSucceeded" external_validation );
        ("plannedCircuits", string_list_json planned_circuits);
        ("promotedCircuitCount", `Int 0);
        ("promotedOfficialArtifacts", `List []);
        ("promotedTextZkirFiles", `List []);
        ("promotedSourceMapFiles", `List []);
        ("promotionRows", `List []);
        ("readyForBinaryKeyLifecycle", `Bool false);
        ("failures", string_list_json failures);
        ("message", `String message);
      ]
  in
  {
    promotion_status = status;
    promotion_invoked = false;
    promotion_succeeded = false;
    promotion_promoted_paths = [];
    promotion_failures = failures;
    promotion_json = json;
  }

let official_serializer_promote_validated_ir_source ~requested_official
    ~output_dir ~external_validation official_text =
  let external_validation_succeeded =
    match json_bool_opt "externalValidationSucceeded" external_validation with
    | Some value -> value
    | None -> false
  in
  let external_validation_failures =
    string_list_field "failures" external_validation
  in
  let no_promotion status failures message =
    official_serializer_no_promotion status failures message
      ~requested_official ~external_validation official_text
  in
  if not requested_official then
    no_promotion "not-requested" []
      "Official IrSource promotion was not requested for this backend mode."
  else if not external_validation_succeeded then
    no_promotion "external-validation-not-succeeded"
      ("official-irsource-promotion-external-validation-not-succeeded"
      :: external_validation_failures)
      "CABOL did not promote official artifacts because external IrSource validation did not succeed."
  else
    let planned_circuits =
      string_list_field "officialIrSourceJsonCandidateCircuits" official_text
    in
    (* Lane X item 1: the OCaml JSON→bzkir serializer runs behind the
       serializer tool (CABOL_MIDNIGHT_OFFICIAL_SERIALIZER_TOOL, proven
       available by the successful external validation above) plus a
       verified serializer-contract pin. *)
    let serializer_gate_open =
      let tool_commanded =
        match field_or_null "toolCommand" external_validation with
        | `String command when String.trim command <> "" -> true
        | _ -> false
      in
      let tool_available =
        match field_or_null "toolAvailable" external_validation with
        | `Bool false -> false
        | _ -> true
      in
      let serializer_contract_pinned =
        bool_field_or_default "officialSerializerToolContractPinned"
          ~default:false
          (field_or_null "officialSerializerContract" official_text)
      in
      tool_commanded && tool_available && serializer_contract_pinned
    in
    let promotion_plan =
      planned_circuits
      |> List.map (fun circuit ->
             let source_candidate = official_ir_source_candidate_path circuit in
             let source_map = official_ir_source_candidate_map_path circuit in
             let text_zkir = official_direct_artifact_path circuit "zkir" in
             let source_map_output =
               official_direct_artifact_path circuit "zkir.map.json"
             in
             let binary_zkir =
               official_direct_artifact_path circuit "bzkir"
             in
             let full_source = Filename.concat output_dir source_candidate in
             let full_source_map = Filename.concat output_dir source_map in
             let full_text_zkir = Filename.concat output_dir text_zkir in
             let full_source_map_output =
               Filename.concat output_dir source_map_output
             in
             let full_binary_zkir =
               Filename.concat output_dir binary_zkir
             in
             ( circuit,
               source_candidate,
               source_map,
               text_zkir,
               source_map_output,
               binary_zkir,
               full_source,
               full_source_map,
               full_text_zkir,
               full_source_map_output,
               full_binary_zkir ))
    in
    let preflight_failures =
      promotion_plan
      |> List.concat_map
           (fun
             ( circuit,
               _source_candidate,
               _source_map,
               _text_zkir,
               _source_map_output,
               _binary_zkir,
               full_source,
               full_source_map,
               full_text_zkir,
               full_source_map_output,
               full_binary_zkir )
           ->
             (if Sys.file_exists full_source then []
              else
                [
                  "official-irsource-promotion-missing-candidate:" ^ circuit;
                ])
             @
             (if Sys.file_exists full_source_map then []
              else
                [
                  "official-irsource-promotion-missing-candidate-map:"
                  ^ circuit;
                ])
             @
             (if Sys.file_exists full_text_zkir then
                [
                  "official-irsource-promotion-destination-exists:"
                  ^ circuit ^ ":zkir";
                ]
              else [])
             @
             (if Sys.file_exists full_source_map_output then
                [
                  "official-irsource-promotion-destination-exists:"
                  ^ circuit ^ ":source-map";
                ]
              else [])
             @
             (if serializer_gate_open && Sys.file_exists full_binary_zkir then
                [
                  "official-irsource-promotion-destination-exists:"
                  ^ circuit ^ ":bzkir";
                ]
              else []))
    in
    (* Lane X item 1: serialize every candidate before writing anything,
       so a serializer failure fails closed with no partial promotion. *)
    let serializer_failures, serializer_bytes =
      if not serializer_gate_open then ([], [])
      else
        promotion_plan
        |> List.map (fun (circuit, _, _, _, _, _, full_source, _, _, _, _) ->
               if not (Sys.file_exists full_source) then
                 ( Some
                     ("official-irsource-promotion-missing-candidate:"
                     ^ circuit),
                   None )
               else
                 match
                   Zkir_binary_emit.serialize_json_text
                     (read_file_if_exists full_source)
                 with
                 | Ok bytes -> (None, Some (circuit, bytes))
                 | Error err ->
                     ( Some
                         ("official-irsource-serializer-failed:" ^ circuit
                        ^ ":" ^ err.Zkir_binary_emit.code),
                       None ))
        |> List.split
        |> fun (failures, byte_options) ->
        ( List.filter_map Fun.id failures,
          List.filter_map Fun.id byte_options )
    in
    if planned_circuits = [] then
      no_promotion "promotion-failed"
        [ "official-irsource-promotion-no-candidate-circuits" ]
        "CABOL could not promote official IrSource artifacts because no candidate circuits were planned."
    else if preflight_failures <> [] then
      no_promotion "promotion-failed" preflight_failures
        "CABOL could not promote official IrSource artifacts because promotion preflight failed."
    else if serializer_failures <> [] then
      no_promotion "promotion-failed" serializer_failures
        "CABOL could not promote official IrSource artifacts because the official serializer rejected a candidate."
    else
      (* DEF-E-15: track every official artifact this promotion writes. The
         per-circuit rollback in promote_one covers only the failing circuit;
         without the full list, circuits promoted before the failure stay on
         disk and wedge the next compile's preflight with
         official-irsource-promotion-destination-exists. *)
      let promoted_paths_ref = ref [] in
      let promote_one
          ( circuit,
            source_candidate,
            source_map,
            text_zkir,
            source_map_output,
            binary_zkir,
            full_source,
            full_source_map,
            full_text_zkir,
            full_source_map_output,
            full_binary_zkir ) =
        let text_content =
          copy_file_atomically ~source:full_source ~destination:full_text_zkir
        in
        let map_content =
          try
            copy_file_atomically ~source:full_source_map
              ~destination:full_source_map_output
          with exn ->
            remove_file_if_exists full_text_zkir;
            raise exn
        in
        (* Lane X item 1: serializer-owned bzkir beside the promoted
           text (bytes were produced in preflight, so this cannot fail
           closed on content — only on IO, which rolls back below). *)
        let binary_fields =
          match List.assoc_opt circuit serializer_bytes with
          | None -> []
          | Some binary_content -> (
              try
                write_file_atomically full_binary_zkir binary_content;
                promoted_paths_ref := full_binary_zkir :: !promoted_paths_ref;
                [
                  ("binaryZkir", `String binary_zkir);
                  ( "binaryZkirByteLength",
                    `Int (String.length binary_content) );
                  ("binaryZkirDigest", `String (sha256_hex binary_content));
                  ("binaryZkirDigestAlgorithm", `String "sha256");
                  ( "binaryZkirProducer",
                    `String "cabol-ocaml-zkir-binary-emit" );
                ]
              with exn ->
                remove_file_if_exists full_text_zkir;
                remove_file_if_exists full_source_map_output;
                remove_file_if_exists full_binary_zkir;
                raise exn)
        in
        promoted_paths_ref :=
          full_text_zkir :: full_source_map_output :: !promoted_paths_ref;
        let text_digest = Digest.string text_content |> Digest.to_hex in
        let map_digest = Digest.string map_content |> Digest.to_hex in
        `Assoc
          ([
             ("circuit", `String circuit);
             ("status", `String "promoted");
             ("sourceCandidate", `String source_candidate);
             ("sourceCandidateMap", `String source_map);
             ("textZkir", `String text_zkir);
             ("sourceMap", `String source_map_output);
             ("textZkirByteLength", `Int (String.length text_content));
             ("sourceMapByteLength", `Int (String.length map_content));
             ("textZkirDigest", `String text_digest);
             ("sourceMapDigest", `String map_digest);
             ("digestAlgorithm", `String "md5");
             ("trustedForCurrentCompile", `Bool true);
           ]
          @ binary_fields)
      in
      try
        let promotion_rows = List.map promote_one promotion_plan in
        let promoted_text_files =
          List.map
            (fun (_, _, _, text_zkir, _, _, _, _, _, _, _) -> text_zkir)
            promotion_plan
        in
        let promoted_map_files =
          List.map
            (fun (_, _, _, _, source_map_output, _, _, _, _, _, _) ->
              source_map_output)
            promotion_plan
        in
        let promoted_binary_files =
          if not serializer_gate_open then []
          else
            List.map
              (fun (_, _, _, _, _, binary_zkir, _, _, _, _, _) -> binary_zkir)
              promotion_plan
        in
        let promoted_paths =
          promoted_text_files @ promoted_map_files @ promoted_binary_files
        in
        let json =
          `Assoc
            [
              ("format", `String "cabol-official-irsource-promotion");
              ("version", `Int 1);
              ("target", `String "MIDNIGHT-ZKIR-V1");
              ("requestedOfficial", `Bool true);
              ("status", `String "promotion-succeeded");
              ("invoked", `Bool true);
              ("promoted", `Bool true);
              ("officialZkir", `Bool false);
              ("rawZkirEmitted", `Bool false);
              ( "externalValidationStatus",
                field_or_null "status" external_validation );
              ( "externalValidationSucceeded",
                field_or_null "externalValidationSucceeded"
                  external_validation );
              ("plannedCircuits", string_list_json planned_circuits);
              ("promotedCircuitCount", `Int (List.length planned_circuits));
              ("promotedOfficialArtifacts", string_list_json promoted_paths);
              ("promotedTextZkirFiles", string_list_json promoted_text_files);
              ("promotedSourceMapFiles", string_list_json promoted_map_files);
              ( "promotedBinaryZkirFiles",
                string_list_json promoted_binary_files );
              ("promotionRows", `List promotion_rows);
              ("readyForBinaryKeyLifecycle", `Bool true);
              ("failures", `List []);
              ( "message",
                `String
                  (if serializer_gate_open then
                     "Externally validated IrSource candidates were promoted to official text/source-map artifact paths for this compile, and the CABOL serializer emitted binary ZKIR beside them; key generation is still delegated to the proof tool."
                   else
                     "Externally validated IrSource candidates were promoted to official text/source-map artifact paths for this compile, but binary ZKIR and key generation are still blocked.")
              );
            ]
        in
        {
          promotion_status = "promotion-succeeded";
          promotion_invoked = true;
          promotion_succeeded = true;
          promotion_promoted_paths = promoted_paths;
          promotion_failures = [];
          promotion_json = json;
        }
      with exn ->
        (* DEF-E-15: roll back every circuit promoted before the failure so a
           retried compile is not blocked by its own preflight. *)
        List.iter remove_file_if_exists !promoted_paths_ref;
        no_promotion "promotion-failed"
          [ "official-irsource-promotion-write-failed:" ^ Printexc.to_string exn ]
          "CABOL could not promote official IrSource artifacts because writing an official artifact failed."

let official_serializer_tool_contract_json ?official_proof_tool_lifecycle
    ~requested_official ~backend_mode ~expected_contract ~output_dir
    ~official_serializer_tool_config ~midnight_abi ~external_validation
    ~promotion official_text =
  let serializer_contract =
    field_or_null "officialSerializerContract" official_text
  in
  let pin_status =
    match field_or_null "officialSerializerPinStatus" official_text with
    | `String value -> value
    | _ -> "unknown"
  in
  let pin_decision_status =
    match field_or_null "officialSerializerPinDecisionStatus" official_text with
    | `String value -> value
    | _ -> "unknown"
  in
  let serializer_pin_verified =
    bool_field_or_default "serializerPinVerifiedOfficial" ~default:false
      official_text
  in
  let serializer_tool_contract_pinned =
    bool_field_or_default "officialSerializerToolContractPinned" ~default:false
      serializer_contract
  in
  let grammar_pinned =
    bool_field_or_default "officialGrammarPinned" ~default:false
      official_text
  in
  let serializer_implemented =
    bool_field_or_default "officialSerializerImplemented" ~default:false
      official_text
  in
  let format_finalized =
    bool_field_or_default "officialFormatFinalized" ~default:false
      official_text
  in
  let validation_command =
    match
      field_or_null "serializerPinValidation" serializer_contract
      |> field_or_null "pin" |> field_or_null "validationCommand"
    with
    | `String value -> Some value
    | _ -> None
  in
  let pinned_contract =
    match field_or_null "pinnedOfficialSerializerContract" official_text with
    | `String value -> Some value
    | _ -> None
  in
  let pinned_contract_version =
    match
      field_or_null "pinnedOfficialSerializerContractVersion" official_text
    with
    | `String value -> Some value
    | _ -> None
  in
  let pinned_source_uri = field_or_null "pinnedOfficialSourceUri" official_text in
  let pinned_content_digest =
    field_or_null "pinnedOfficialContentDigest" official_text
  in
  let pinned_source_repository_ref =
    field_or_null "pinnedOfficialSourceRepositoryRef" official_text
  in
  let pinned_crate_name =
    field_or_null "pinnedOfficialCrateName" official_text
  in
  let pinned_crate_version =
    field_or_null "pinnedOfficialCrateVersion" official_text
  in
  let pinned_ir_format =
    field_or_null "pinnedOfficialIrFormat" official_text
  in
  let pinned_instruction_set_version =
    field_or_null "officialZkirInstructionSetVersion" official_text
  in
  let pinned_binary_tool_name =
    field_or_null "pinnedOfficialBinaryToolName" official_text
  in
  let pinned_cli_subcommands =
    field_or_null "pinnedOfficialSupportedCliSubcommands" official_text
  in
  let pinned_input_extensions =
    field_or_null "pinnedOfficialAcceptedInputExtensions" official_text
  in
  let pinned_output_extensions =
    field_or_null "pinnedOfficialGeneratedOutputExtensions" official_text
  in
  let planned_circuits =
    string_list_field "officialTextCandidateCircuits" official_text
  in
  let planned_outputs =
    planned_circuits
    |> List.map (fun circuit ->
           `Assoc
             [
               ("circuit", `String circuit);
               ( "candidateText",
                 `String
                   (Printf.sprintf
                      "direct-zkir/official-text/%s.zkir.candidate" circuit)
               );
               ( "candidateMap",
                 `String
                   (Printf.sprintf
                      "direct-zkir/official-text/%s.zkir.candidate.map.json"
                      circuit) );
               ( "candidateIrSourceJson",
                 `String (official_ir_source_candidate_path circuit) );
               ( "candidateIrSourceMap",
                 `String (official_ir_source_candidate_map_path circuit) );
               ( "officialTextZkir",
                 `String (official_direct_artifact_path circuit "zkir") );
               ( "officialSourceMap",
                 `String
                   (official_direct_artifact_path circuit "zkir.map.json") );
             ])
  in
  let has_suffix suffix value =
    let suffix_len = String.length suffix in
    let value_len = String.length value in
    value_len >= suffix_len
    && String.sub value (value_len - suffix_len) suffix_len = suffix
  in
  let promoted_paths = promotion.promotion_promoted_paths in
  let path_is_promoted path =
    List.exists (fun promoted -> String.equal promoted path) promoted_paths
  in
  let stale_artifacts =
    official_direct_existing_artifacts ~output_dir
    |> List.filter (fun path ->
           (has_suffix ".zkir" path || has_suffix ".zkir.map.json" path)
           && not (path_is_promoted path))
  in
  let stale_present = stale_artifacts <> [] in
  let serializer_contract_pinned =
    grammar_pinned || serializer_tool_contract_pinned
  in
  let candidate_input_report =
    official_serializer_candidate_input_report_json ~requested_official
      ~backend_mode ~expected_contract ~serializer_pin_verified
      ~serializer_contract_pinned ~planned_circuits ~midnight_abi
      official_text
  in
  let tool_command = official_serializer_tool_config.serializer_command in
  let version_arg =
    official_serializer_tool_config.serializer_version_arg
    |> Option.value ~default:official_serializer_tool_default_version_arg
  in
  let tool_configured = Option.is_some tool_command in
  let tool_available =
    Option.map (fun command -> command_exists command) tool_command
  in
  let tool_discovery_status =
    match tool_command, tool_available with
    | None, _ -> "not-configured"
    | Some _, Some true -> "configured-tool-available"
    | Some _, Some false -> "configured-tool-missing"
    | Some _, None -> "configured-tool-unknown"
  in
  let fake_lifecycle_result =
    Option.map
      (official_fake_serializer_lifecycle_json ~requested_official
         ~candidate_input_report ~circuits:planned_circuits)
      official_serializer_tool_config.serializer_fake_lifecycle
  in
  let external_validation_status =
    match json_string_opt "status" external_validation with
    | Some value -> value
    | None -> "unknown"
  in
  let external_validation_invoked =
    match json_bool_opt "invoked" external_validation with
    | Some value -> value
    | None -> false
  in
  let external_validation_succeeded =
    match json_bool_opt "externalValidationSucceeded" external_validation with
    | Some value -> value
    | None -> false
  in
  let external_validation_failures =
    string_list_field "failures" external_validation
  in
  let external_version_probe_status =
    match json_string_opt "versionProbeStatus" external_validation with
    | Some value -> value
    | None -> "unknown"
  in
  let external_validation_command_status =
    match json_string_opt "validationCommandStatus" external_validation with
    | Some value -> value
    | None -> "unknown"
  in
  let promotion_status = promotion.promotion_status in
  let promotion_invoked = promotion.promotion_invoked in
  let promotion_succeeded = promotion.promotion_succeeded in
  let promotion_failures = promotion.promotion_failures in
  let binary_key_lifecycle_succeeded =
    match official_proof_tool_lifecycle with
    | Some result -> result.proof_lifecycle_succeeded
    | None -> false
  in
  let binary_key_lifecycle_status =
    match official_proof_tool_lifecycle with
    | Some result -> result.proof_lifecycle_status
    | None ->
        if promotion_succeeded then
          "not-generated-binary-key-lifecycle"
        else "not-run-text-promotion-not-succeeded"
  in
  let status =
    if not requested_official then "not-requested"
    else if stale_present then "stale-official-serializer-artifacts-present"
    else
      match fake_lifecycle_result with
      | Some result -> result.fake_serializer_status
      | None -> (
          match tool_command, tool_available with
          | None, _ -> "configured-tool-not-configured"
          | Some _, Some false -> "configured-tool-missing"
          | _ ->
              if not serializer_pin_verified then
                "blocked-serializer-pin-not-verified"
              else if not serializer_contract_pinned then
                "blocked-official-serializer-contract-unpinned"
              else if promotion_succeeded && binary_key_lifecycle_succeeded
              then "official-text-promoted-binary-key-lifecycle-generated"
              else if promotion_succeeded then
                "official-text-promoted-binary-key-lifecycle-blocked"
              else if promotion_invoked then "official-text-promotion-failed"
              else if external_validation_succeeded then
                "candidate-validated-not-promoted"
              else if external_validation_invoked
                      || String.equal external_validation_status
                           "version-probe-failed"
              then "external-validation-failed"
              else if not serializer_implemented then
                "configured-not-invoked-serializer-unimplemented"
              else "configured-not-invoked-artifact-generation-disabled")
  in
  let invocation_status =
    if not requested_official then "not-invoked-not-requested"
    else if stale_present then "not-invoked-stale-artifacts-present"
    else if Option.is_some fake_lifecycle_result then
      "not-invoked-fake-serializer-lifecycle-test"
    else
      match tool_command, tool_available with
      | None, _ -> "not-invoked-tool-not-configured"
      | Some _, Some false -> "not-invoked-tool-missing"
      | _ ->
          if not serializer_pin_verified then "not-invoked-pin-not-verified"
          else if not serializer_contract_pinned then
            "not-invoked-serializer-contract-unpinned"
          else if promotion_succeeded && binary_key_lifecycle_succeeded then
            "official-text-promoted-binary-key-lifecycle-generated"
          else if promotion_succeeded then
            "official-text-promoted-binary-key-lifecycle-blocked"
          else if promotion_invoked then "official-text-promotion-failed"
          else if external_validation_invoked then
            "not-invoked-candidate-validated-no-promotion"
          else if String.equal external_validation_status "version-probe-failed"
          then "not-invoked-validator-version-probe-failed"
          else if not serializer_implemented then
            "not-invoked-serializer-unimplemented"
          else "not-invoked-artifact-generation-disabled"
  in
  let tool_version_probe_status =
    match fake_lifecycle_result with
    | Some result -> result.fake_serializer_version_probe_status
    | None ->
        external_version_probe_status
  in
  let tool_invocation_status =
    match fake_lifecycle_result with
    | Some result -> result.fake_serializer_invocation_status
    | None ->
        if promotion_succeeded then
          "validator-invoked-artifact-promotion-succeeded"
        else if promotion_invoked then
          "validator-invoked-artifact-promotion-failed"
        else if external_validation_invoked then
          "validator-invoked-artifact-generation-disabled"
        else invocation_status
  in
  let serializer_version =
    match fake_lifecycle_result with
    | Some result -> result.fake_serializer_version
    | None -> None
  in
  let fake_lifecycle_failures =
    match fake_lifecycle_result with
    | Some result -> result.fake_serializer_failures
    | None -> []
  in
  let fake_lifecycle_json =
    match fake_lifecycle_result with
    | Some result -> result.fake_serializer_json
    | None -> official_fake_serializer_lifecycle_disabled_json
  in
  let fake_artifact_validation_status =
    match fake_lifecycle_result with
    | Some result -> result.fake_serializer_artifact_validation_status
    | None -> "not-run-fake-lifecycle-not-configured"
  in
  let fake_validation_command_status =
    match fake_lifecycle_result with
    | Some result -> result.fake_serializer_validation_command_status
    | None -> "not-run-fake-lifecycle-not-configured"
  in
  let blockers =
    if not requested_official then []
    else
      (if stale_present then [ "stale-official-serializer-artifacts-present" ]
       else [])
      @
      (match tool_command, tool_available with
      | Some _, Some false -> [ "official-serializer-tool-unavailable" ]
      | _ -> [])
      @
      (if serializer_pin_verified then []
       else [ "official-serializer-pin-not-verified" ])
      @
      (if serializer_contract_pinned then []
       else [ "official-zkir-serializer-contract-unpinned" ])
      @
      (if serializer_implemented || promotion_succeeded then []
       else [ "official-zkir-serializer-unimplemented" ])
      @
      (if promotion_succeeded && not binary_key_lifecycle_succeeded then
         [ "binary-zkir-key-lifecycle-unimplemented" ]
       else [])
      @ fake_lifecycle_failures @ external_validation_failures
      @ promotion_failures
  in
  `Assoc
    [
      ("format", `String "cabol-official-direct-serializer-tool-contract");
      ("version", `Int 1);
      ("target", `String "MIDNIGHT-ZKIR-V1");
      ("requestedOfficial", `Bool requested_official);
      ("status", `String status);
      ("officialZkir", `Bool false);
      ("rawZkirEmitted", `Bool false);
      ("invoked", `Bool false);
      ("artifactGenerationInvoked", `Bool promotion_invoked);
      ("artifactPromotionInvoked", `Bool promotion_invoked);
      ("validatorInvoked", `Bool external_validation_invoked);
      ("invocationStatus", `String invocation_status);
      ( "failurePhase",
        if requested_official then
          `String "official-serializer-artifact-lifecycle"
        else `Null );
      ("artifactRoot", `String "direct-zkir/official/");
      ("candidateRoot", `String "direct-zkir/official-text/");
      ( "officialDirectGenerationDecision",
        official_direct_generation_decision_json );
      ("toolKind", `String "external-command-or-library-binding");
      ("toolDelegationConfigured", `Bool tool_configured);
      ("toolEnvVar", `String official_serializer_tool_env_var);
      ( "toolVersionArgEnvVar",
        `String official_serializer_tool_version_arg_env_var );
      ("toolCommand", option_string_json tool_command);
      ("toolName", option_string_json tool_command);
      ("toolAvailable", option_bool_json tool_available);
      ("toolDiscoveryStatus", `String tool_discovery_status);
      ("toolVersionProbeArgument", `String version_arg);
      ( "versionProbeCommand",
        match tool_command with
        | None -> `Null
        | Some command -> string_list_json [ command; version_arg ] );
      ( "versionProbePolicy",
        `String "probe-before-irsource-validation-when-configured" );
      ("toolVersionProbeStatus", `String tool_version_probe_status);
      ("toolInvocationStatus", `String tool_invocation_status);
      ("serializerVersion", option_string_json serializer_version);
      ("pinStatus", `String pin_status);
      ("pinDecisionStatus", `String pin_decision_status);
      ("serializerPinVerifiedOfficial", `Bool serializer_pin_verified);
      ( "officialSerializerToolContractPinned",
        `Bool serializer_tool_contract_pinned );
      ("officialGrammarPinned", `Bool grammar_pinned);
      ("officialFormatFinalized", `Bool format_finalized);
      ("officialSerializerImplemented", `Bool serializer_implemented);
      ("pinnedOfficialSerializerContract", option_string_json pinned_contract);
      ( "pinnedOfficialSerializerContractVersion",
        option_string_json pinned_contract_version );
      ("pinnedOfficialSourceUri", pinned_source_uri);
      ("pinnedOfficialContentDigest", pinned_content_digest);
      ("pinnedOfficialSourceRepositoryRef", pinned_source_repository_ref);
      ("pinnedOfficialCrateName", pinned_crate_name);
      ("pinnedOfficialCrateVersion", pinned_crate_version);
      ("pinnedOfficialIrFormat", pinned_ir_format);
      ("officialZkirInstructionSetVersion", pinned_instruction_set_version);
      ("pinnedOfficialBinaryToolName", pinned_binary_tool_name);
      ("pinnedOfficialSupportedCliSubcommands", pinned_cli_subcommands);
      ("pinnedOfficialAcceptedInputExtensions", pinned_input_extensions);
      ("pinnedOfficialGeneratedOutputExtensions", pinned_output_extensions);
      ("validationCommand", option_string_json validation_command);
      ( "validationCommandConfigured",
        `Bool (Option.is_some validation_command) );
      ( "requiredInputs",
        string_list_json
          [
            "official-text-candidate-ast";
            "official-text-candidate-map";
            "official-ir-source-json-candidate";
            "official-ir-source-json-candidate-map";
            "midnight-abi";
            "source-reference-map";
          ] );
      ( "requiredOutputs",
        string_list_json [ "official-text-zkir"; "official-zkir-source-map" ]
      );
      ( "artifactSuffixes",
        `Assoc
          [
            ("officialTextZkir", `String ".zkir");
            ("officialSourceMap", `String ".zkir.map.json");
            ("candidateText", `String ".zkir.candidate");
            ("candidateMap", `String ".zkir.candidate.map.json");
            ("candidateIrSourceJson", `String ".ir-source-v2.zkir");
            ( "candidateIrSourceMap",
              `String ".ir-source-v2.zkir.map.json" );
          ] );
      ("plannedCircuitCount", `Int (List.length planned_circuits));
      ("plannedCircuits", string_list_json planned_circuits);
      ("plannedOutputs", `List planned_outputs);
      ( "candidateInputsReady",
        `Bool candidate_input_report.candidate_inputs_ready );
      ( "candidateInputValidationStatus",
        `String candidate_input_report.candidate_input_status );
      ( "candidateInputValidationFailures",
        string_list_json candidate_input_report.candidate_input_failures );
      ( "candidateInputReadiness",
        candidate_input_report.candidate_input_json );
      ( "fakeSerializerLifecycleConfigured",
        `Bool (Option.is_some fake_lifecycle_result) );
      ( "fakeSerializerOutputValidationStatus",
        `String fake_artifact_validation_status );
      ( "fakeSerializerValidationCommandStatus",
        `String fake_validation_command_status );
      ("fakeSerializerLifecycle", fake_lifecycle_json);
      ("externalIrSourceValidationImplemented", `Bool true);
      ( "externalIrSourceValidationStatus",
        `String external_validation_status );
      ( "externalIrSourceValidatorInvoked",
        `Bool external_validation_invoked );
      ( "externalIrSourceValidationSucceeded",
        `Bool external_validation_succeeded );
      ( "externalIrSourceValidationCommandStatus",
        `String external_validation_command_status );
      ("externalIrSourceValidation", external_validation);
      ("officialTextPromotionImplemented", `Bool true);
      ("officialTextPromotionStatus", `String promotion_status);
      ("officialTextPromotionInvoked", `Bool promotion_invoked);
      ("officialTextPromotionSucceeded", `Bool promotion_succeeded);
      ( "officialTextPromotedArtifacts",
        string_list_json promotion.promotion_promoted_paths );
      ("readyForBinaryKeyLifecycle", `Bool promotion_succeeded);
      ( "binaryKeyLifecycleStatus",
        `String binary_key_lifecycle_status );
      ( "binaryKeyLifecycleSucceeded",
        `Bool binary_key_lifecycle_succeeded );
      ( "readyForProofRunner",
        `Bool (promotion_succeeded && binary_key_lifecycle_succeeded) );
      ("officialTextPromotion", promotion.promotion_json);
      ("staleArtifactsPresent", `Bool stale_present);
      ("staleArtifacts", string_list_json stale_artifacts);
      ("blockers", string_list_json blockers);
      ( "message",
        `String
          (if not requested_official then
             "Official serializer tool contract was not requested for this backend mode."
           else if stale_present then
             "Official serializer outputs already exist under direct-zkir/official/, but CABOL did not generate trusted official artifacts for this compile."
           else if Option.is_some fake_lifecycle_result then
             "Fake official serializer lifecycle evidence was recorded, but CABOL keeps official-direct-zkir fail-closed and does not trust fake text outputs."
           else if not serializer_contract_pinned then
             "Official serializer pin evidence is not sufficient to invoke or trust an official .zkir serializer."
           else if tool_available = Some false then
             "The configured official serializer command was not found or is not executable. CABOL has not invoked it."
           else if promotion_succeeded && binary_key_lifecycle_succeeded then
             "Generated IrSource candidates passed external validation, official text/source-map artifacts were promoted, and the delegated binary ZKIR/key lifecycle generated current proof artifacts. CABOL still keeps official-direct-zkir fail-closed until verified proof-runner replay passes."
           else if promotion_succeeded then
             "Generated IrSource candidates passed external validation and were promoted to official text/source-map artifact paths, but binary ZKIR and key generation are still blocked."
           else if promotion_invoked then
             "Generated IrSource candidates passed external validation, but CABOL failed while promoting official text/source-map artifacts."
           else if external_validation_succeeded then
             "Generated IrSource candidates passed external validation, but CABOL has not promoted official .zkir artifacts yet."
           else if external_validation_invoked
                   || String.equal external_validation_status
                        "version-probe-failed"
           then
             "The configured official serializer validator failed before CABOL could promote official .zkir artifacts."
           else if not serializer_implemented then
             "Official serializer contract is pinned, but CABOL has not implemented or invoked the official .zkir serializer."
           else
             "Official serializer contract is pinned, but official serializer artifact generation is still disabled.") );
    ]

let official_direct_proof_tool_contract_json ?official_proof_tool_lifecycle
    ~requested_official ~official_serializer_ready ~official_proof_tool_config
    official_text =
  let tool_command = official_proof_tool_config.command in
  let version_arg =
    official_proof_tool_config.version_arg
    |> Option.value ~default:official_proof_tool_default_version_arg
  in
  let tool_configured = Option.is_some tool_command in
  let tool_available =
    Option.map (fun command -> command_exists command) tool_command
  in
  let ( tool_pin_valid_shape,
        tool_pin_verified_official,
        tool_pin_validation_status,
        tool_pin_failures,
        tool_pin_validation ) =
    official_proof_tool_pin_validation_json
      ?load_error:official_proof_tool_config.tool_contract_pin_error
      official_proof_tool_config.tool_contract_pin
  in
  let tool_contract_verification_source =
    if tool_pin_verified_official then "official-proof-tool-pin"
    else if tool_pin_validation_status = "invalid-pin" then
      "invalid-proof-tool-pin"
    else if tool_pin_validation_status = "valid-pin-shape-unverified" then
      "unverified-proof-tool-pin"
    else "none"
  in
  let tool_pin_contract_name =
    Option.map
      (fun pin -> pin.proof_tool_contract_name)
      official_proof_tool_config.tool_contract_pin
  in
  let tool_pin_contract_version =
    Option.map
      (fun pin -> pin.proof_tool_contract_version)
      official_proof_tool_config.tool_contract_pin
  in
  let tool_pin_authority =
    Option.map
      (fun pin -> pin.proof_tool_authority)
      official_proof_tool_config.tool_contract_pin
  in
  let serializer_blockers =
    string_list_field "officialSerializerBlockers" official_text
  in
  let discovery_status =
    match tool_command, tool_available with
    | None, _ -> "not-configured"
    | Some _, Some true -> "configured-tool-available"
    | Some _, Some false -> "configured-tool-missing"
    | Some _, None -> "configured-tool-unknown"
  in
  let base_status =
    if not requested_official then "not-requested"
    else
      match tool_command, tool_available with
      | None, _ -> "not-configured"
      | Some _, Some false -> "configured-tool-missing"
      | Some _, _ when not official_serializer_ready ->
          "configured-not-invoked-serializer-blocked"
      | Some _, _ -> "configured-not-invoked-artifact-generation-blocked"
  in
  let base_version_probe_status =
    if not requested_official then "not-run-not-requested"
    else
      match tool_command, tool_available with
      | None, _ -> "not-run-tool-not-configured"
      | Some _, Some false -> "not-run-tool-missing"
      | Some _, _ when not official_serializer_ready ->
          "not-run-serializer-blocked"
      | Some _, _ -> "not-run-proof-artifact-generation-unimplemented"
  in
  let base_invocation_status =
    if not requested_official then "not-invoked-not-requested"
    else
      match tool_command, tool_available with
      | None, _ -> "not-invoked-tool-not-configured"
      | Some _, Some false -> "not-invoked-tool-missing"
      | Some _, _ when not official_serializer_ready ->
          "not-invoked-serializer-blocked"
      | Some _, _ -> "not-invoked-proof-artifact-generation-unimplemented"
  in
  let status =
    match official_proof_tool_lifecycle with
    | Some result -> result.proof_lifecycle_contract_status
    | None -> base_status
  in
  let version_probe_status =
    match official_proof_tool_lifecycle with
    | Some result -> result.proof_lifecycle_version_probe_status
    | None -> base_version_probe_status
  in
  let invocation_status =
    match official_proof_tool_lifecycle with
    | Some result -> result.proof_lifecycle_invocation_status
    | None -> base_invocation_status
  in
  let invoked =
    match official_proof_tool_lifecycle with
    | Some result -> result.proof_lifecycle_invoked
    | None -> false
  in
  let tool_version =
    match official_proof_tool_lifecycle with
    | Some result -> result.proof_lifecycle_tool_version
    | None -> None
  in
  let tool_blockers =
    if not requested_official then []
    else
      match tool_command, tool_available with
      | None, _ -> [ "official-proof-tool-not-configured" ]
      | Some _, Some false -> [ "official-proof-tool-unavailable" ]
      | Some _, _ -> []
  in
  let blockers =
    tool_blockers
    @
    (if String.equal tool_pin_validation_status "invalid-pin" then
       "official-proof-tool-contract-pin-invalid" :: tool_pin_failures
     else [])
    @ (if official_serializer_ready then [] else serializer_blockers)
    @
    (match official_proof_tool_lifecycle with
     | Some result -> result.proof_lifecycle_failures
     | None -> [])
  in
  let version_probe_command =
    match tool_command with
    | None -> `Null
    | Some command -> string_list_json [ command; version_arg ]
  in
  let json =
    `Assoc
      [
        ("format", `String "cabol-official-direct-proof-tool-contract");
        ("version", `Int 1);
        ("target", `String "MIDNIGHT-ZKIR-V1");
        ("requestedOfficial", `Bool requested_official);
        ("status", `String status);
        ( "officialDirectGenerationDecision",
          official_direct_generation_decision_json );
        ( "externalContractDecision",
          official_external_contract_decision_json );
        ("toolKind", `String "external-command");
        ("toolDelegationConfigured", `Bool tool_configured);
        ("toolDiscoveryStatus", `String discovery_status);
        ("toolEnvVar", `String official_proof_tool_env_var);
        ( "toolVersionArgEnvVar",
          `String official_proof_tool_version_arg_env_var );
        ( "toolContractPinEnvVar",
          `String official_proof_tool_contract_pin_env_var );
        ( "toolContractVerificationSource",
          `String tool_contract_verification_source );
        ("toolContractPinValidation", tool_pin_validation);
        ( "toolContractPinSource",
          option_string_json official_proof_tool_config.tool_contract_pin_source
        );
        ( "toolContractPinProvided",
          `Bool
            (Option.is_some official_proof_tool_config.tool_contract_pin
           || Option.is_some official_proof_tool_config.tool_contract_pin_error)
        );
        ( "toolContractPinValidationStatus",
          `String tool_pin_validation_status );
        ("toolContractPinValidShape", `Bool tool_pin_valid_shape);
        ("toolContractPinVerifiedOfficial", `Bool tool_pin_verified_official);
        ( "toolContractPinValidationFailures",
          string_list_json tool_pin_failures );
        ( "providedProofToolPinContract",
          option_string_json tool_pin_contract_name );
        ( "providedProofToolPinContractVersion",
          option_string_json tool_pin_contract_version );
        ( "providedProofToolPinAuthority",
          option_string_json tool_pin_authority );
        ( "pinnedOfficialProofToolContract",
          if tool_pin_verified_official then
            option_string_json tool_pin_contract_name
          else `Null );
        ( "pinnedOfficialProofToolContractVersion",
          if tool_pin_verified_official then
            option_string_json tool_pin_contract_version
          else `Null );
        ( "pinnedOfficialProofToolAuthority",
          if tool_pin_verified_official then option_string_json tool_pin_authority
          else `Null );
        ("toolCommand", option_string_json tool_command);
        ("toolName", option_string_json tool_command);
        ("toolAvailable", option_bool_json tool_available);
        ("versionProbeArgument", `String version_arg);
        ("versionProbeCommand", version_probe_command);
        ( "versionProbePolicy",
          `String "probe-before-proof-artifact-generation-after-official-text-promotion" );
        ("versionProbeStatus", `String version_probe_status);
        ("toolVersion", option_string_json tool_version);
        ("invoked", `Bool invoked);
        ("toolInvocationStatus", `String invocation_status);
        ( "requiredInputs",
          string_list_json
            [
              "official-zkir-text";
              "official-zkir-source-map";
              "midnight-abi";
              "proof-plan";
            ] );
        (* Lane X item 2: the tool owns keys only; bzkir is a
           serializer-owned input to the tool invocation. *)
        ( "requiredOutputs",
          string_list_json [ "prover-key"; "verifier-key" ] );
        ( "serializerOwnedOutputs",
          string_list_json [ "binary-zkir" ] );
        ( "artifactSuffixes",
          `Assoc
            [
              ("textZkir", `String ".zkir");
              ("binaryZkir", `String ".bzkir");
              ("proverKey", `String ".prover");
              ("verifierKey", `String ".verifier");
              ("sourceMap", `String ".zkir.map.json");
            ] );
        ("serializerReady", `Bool official_serializer_ready);
        ( "officialSerializerContractStatus",
          field_or_null "officialSerializerContractStatus" official_text );
        ( "officialSerializerBlockers",
          field_or_null "officialSerializerBlockers" official_text );
        ("blockers", string_list_json blockers);
        ( "message",
          `String
            (if not requested_official then
               "Official proof tool delegation was not requested for this backend mode."
             else if not tool_configured then
               "Official proof tool delegation is not configured. Set CABOL_MIDNIGHT_OFFICIAL_PROOF_TOOL once the official Midnight proof tool contract is pinned."
             else if tool_available = Some false then
               "The configured official proof tool command was not found or is not executable. CABOL has not invoked it."
             else if not official_serializer_ready then
               "The configured official proof tool was discovered but not invoked because official .zkir serialization is still blocked."
             else if invoked && blockers = [] then
               "The configured official proof tool passed its version probe and generated current prover/verifier key artifacts over the serializer-owned binary ZKIR."
             else if invoked then
               "The configured official proof tool was invoked, but proof artifact generation or validation failed."
             else
               "The configured official proof tool was discovered but not invoked because official proof artifact generation is still disabled.") );
      ]
  in
  {
    tool_configured;
    tool_available;
    tool_command;
    version_arg;
    status;
    discovery_status;
    version_probe_status;
    invocation_status;
    blockers;
    json;
  }

let official_direct_artifact_status_json ~output_dir ~artifact_kind
    ~failure_phase ~generation_status ~trusted_for_current_compile path =
  match artifact_status_json ~output_dir path with
  | `Assoc fields ->
      let present =
        match List.assoc_opt "present" fields with
        | Some (`Bool value) -> value
        | _ -> false
      in
      `Assoc
        ([
           ("artifactKind", `String artifact_kind);
           ("generationStatus", `String generation_status);
           ("trustedForCurrentCompile", `Bool trusted_for_current_compile);
           ( "stale",
             `Bool (present && not trusted_for_current_compile) );
           ( "failurePhase",
             match failure_phase with
             | Some phase -> `String phase
             | None -> `Null );
         ]
        @ fields)
  | status -> status

let official_direct_circuit_proof_artifacts_json ~output_dir ~failure_phase
    ~generation_status ~promoted_paths ~generated_paths ~trusted_paths
    ~promotion_succeeded circuit =
  let status artifact_kind suffix =
    let path = official_direct_artifact_path circuit suffix in
    let trusted_for_current_compile =
      List.exists (fun trusted -> String.equal trusted path) trusted_paths
    in
    let generated_for_current_compile =
      List.exists
        (fun generated -> String.equal generated path)
        generated_paths
    in
    let generation_status =
      if generated_for_current_compile && trusted_for_current_compile then
        "generated-current"
      else if generated_for_current_compile then "generated-current-untrusted"
      else if
        List.exists (fun promoted -> String.equal promoted path) promoted_paths
      then "promoted-current"
      else if promotion_succeeded then "not-generated-binary-key-lifecycle"
      else generation_status
    in
    let failure_phase =
      if trusted_for_current_compile then None else failure_phase
    in
    official_direct_artifact_status_json ~output_dir ~artifact_kind
      ~failure_phase ~generation_status ~trusted_for_current_compile
      path
  in
  `Assoc
    [
      ("circuit", `String circuit);
      ("textZkir", status "official-text-zkir" "zkir");
      ("binaryZkir", status "official-binary-zkir" "bzkir");
      ("proverKey", status "official-prover-key" "prover");
      ("verifierKey", status "official-verifier-key" "verifier");
      ("sourceMap", status "official-zkir-source-map" "zkir.map.json");
    ]

let official_delegated_artifact_specs circuit =
  [
    ( "official-binary-zkir",
      official_direct_artifact_path circuit "bzkir" );
    ("official-prover-key", official_direct_artifact_path circuit "prover");
    ("official-verifier-key", official_direct_artifact_path circuit "verifier");
  ]

(* Lane X item 2: the proof tool owns keys only; the bzkir is
   serializer-owned (promotion emits it before the tool runs) and is
   validated as a lifecycle input, not a tool output. *)
let official_tool_owned_artifact_specs circuit =
  [
    ("official-prover-key", official_direct_artifact_path circuit "prover");
    ("official-verifier-key", official_direct_artifact_path circuit "verifier");
  ]

let fake_artifact_status_json ~path ~artifact_kind state =
  let content =
    match state with
    | FakeMissing -> None
    | FakeEmpty -> Some ""
    | FakePresent content | FakeStale content -> Some content
  in
  let byte_length = Option.map String.length content in
  let content_digest =
    Option.map (fun content -> Digest.string content |> Digest.to_hex) content
  in
  let check_status =
    match state with
    | FakeMissing -> "missing-output"
    | FakeEmpty -> "empty-output"
    | FakePresent _ -> "present-nonempty-output"
    | FakeStale _ -> "stale-output"
  in
  let failure =
    match state with
    | FakeMissing -> Some ("fake-official-proof-tool-missing-output:" ^ path)
    | FakeEmpty -> Some ("fake-official-proof-tool-empty-output:" ^ path)
    | FakeStale _ -> Some ("fake-official-proof-tool-stale-output:" ^ path)
    | FakePresent _ -> None
  in
  ( failure,
    `Assoc
      [
        ("path", `String path);
        ("artifactKind", `String artifact_kind);
        ("requiredFromDelegatedTool", `Bool true);
        ("fakeOutputState", `String (fake_output_state_name state));
        ("checkStatus", `String check_status);
        ("present", `Bool (Option.is_some byte_length));
        ( "byteLength",
          match byte_length with Some size -> `Int size | None -> `Null );
        ( "nonEmpty",
          `Bool
            (match byte_length with Some size -> size > 0 | None -> false) );
        ( "contentDigest",
          match content_digest with
          | Some digest -> `String digest
          | None -> `Null );
        ( "digestAlgorithm",
          match content_digest with Some _ -> `String "md5" | None -> `Null
        );
        ("trustedForCurrentCompile", `Bool false);
        ( "stale",
          `Bool (match state with FakeStale _ -> true | _ -> false) );
        ("failurePhase", `String "official-proof-artifact-lifecycle");
      ] )

type official_fake_tool_lifecycle_result = {
  fake_status : string;
  fake_version_probe_status : string;
  fake_invocation_status : string;
  fake_artifact_validation_status : string;
  fake_tool_version : string option;
  fake_failures : string list;
  fake_json : Yojson.Safe.t;
}

let official_fake_tool_lifecycle_json ~requested_official
    ~official_serializer_ready ~circuits fake_lifecycle =
  let version_stdout = String.trim fake_lifecycle.version_stdout in
  let version_probe_status =
    if not requested_official then "not-run-not-requested"
    else if fake_lifecycle.version_exit_code <> 0 then
      "fake-version-probe-failed-nonzero-exit"
    else if version_stdout = "" then "fake-version-probe-failed-empty-output"
    else
      match fake_lifecycle.compatible_version_prefix with
      | Some prefix when not (string_has_prefix ~prefix version_stdout) ->
          "fake-version-probe-incompatible-version"
      | _ -> "fake-version-probe-succeeded"
  in
  let version_failures =
    match version_probe_status with
    | "fake-version-probe-succeeded" -> []
    | "not-run-not-requested" -> []
    | "fake-version-probe-failed-nonzero-exit" ->
        [ "fake-official-proof-tool-version-probe-nonzero-exit" ]
    | "fake-version-probe-failed-empty-output" ->
        [ "fake-official-proof-tool-version-probe-empty-output" ]
    | "fake-version-probe-incompatible-version" ->
        [ "fake-official-proof-tool-version-incompatible" ]
    | _ -> [ "fake-official-proof-tool-version-probe-failed" ]
  in
  let version_ok = version_failures = [] && requested_official in
  let invocation_status =
    if not requested_official then "not-invoked-not-requested"
    else if not version_ok then "not-invoked-version-probe-failed"
    else if fake_lifecycle.invocation_exit_code <> 0 then
      "fake-invocation-failed-nonzero-exit"
    else "fake-invocation-succeeded"
  in
  let invocation_failures =
    match invocation_status with
    | "fake-invocation-succeeded" | "not-invoked-not-requested" -> []
    | "not-invoked-version-probe-failed" -> []
    | "fake-invocation-failed-nonzero-exit" ->
        [ "fake-official-proof-tool-invocation-nonzero-exit" ]
    | _ -> [ "fake-official-proof-tool-invocation-failed" ]
  in
  let artifact_failures, artifact_rows =
    if String.equal invocation_status "fake-invocation-succeeded" then
      circuits
      |> List.concat_map (fun circuit ->
             official_delegated_artifact_specs circuit
             |> List.map (fun (artifact_kind, path) ->
                    fake_artifact_status_json ~path ~artifact_kind
                      (official_fake_output_state_for_path
                         fake_lifecycle.outputs path)))
      |> List.split
    else ([], [])
  in
  let artifact_failures = List.filter_map Fun.id artifact_failures in
  let artifact_validation_status =
    if not (String.equal invocation_status "fake-invocation-succeeded") then
      "not-run-invocation-not-successful"
    else if artifact_failures = [] then
      "fake-artifacts-present-nonempty-current"
    else "fake-artifact-validation-failed"
  in
  let failures = version_failures @ invocation_failures @ artifact_failures in
  let fake_status =
    if not requested_official then "not-requested"
    else if failures = [] then "fake-tool-lifecycle-complete-untrusted"
    else "fake-tool-lifecycle-failed"
  in
  let fake_tool_version =
    match version_probe_status with
    | "fake-version-probe-succeeded" -> Some version_stdout
    | _ -> None
  in
  let json =
    `Assoc
      [
        ("format", `String "cabol-official-proof-tool-fake-lifecycle");
        ("version", `Int 1);
        ("target", `String "MIDNIGHT-ZKIR-V1");
        ("enabled", `Bool true);
        ("requestedOfficial", `Bool requested_official);
        ("status", `String fake_status);
        ("officialZkir", `Bool false);
        ("rawZkirEmitted", `Bool false);
        ("serializerReady", `Bool official_serializer_ready);
        ( "serializerBypassedForFakeLifecycleTest",
          `Bool (not official_serializer_ready) );
        ("versionProbeStatus", `String version_probe_status);
        ("versionProbeExitCode", `Int fake_lifecycle.version_exit_code);
        ("versionProbeOutput", `String version_stdout);
        ( "compatibleVersionPrefix",
          option_string_json fake_lifecycle.compatible_version_prefix );
        ( "versionCompatible",
          match fake_tool_version with
          | Some _ -> `Bool true
          | None ->
              if requested_official && fake_lifecycle.version_exit_code = 0
                 && version_stdout <> ""
              then `Bool false
              else `Null );
        ("toolVersion", option_string_json fake_tool_version);
        ("invocationStatus", `String invocation_status);
        ("invocationExitCode", `Int fake_lifecycle.invocation_exit_code);
        ( "artifactValidationStatus",
          `String artifact_validation_status );
        ("requiredDelegatedArtifactCount", `Int (List.length artifact_rows));
        ("artifactChecks", `List artifact_rows);
        ("failures", string_list_json failures);
        ( "message",
          `String
            (if not requested_official then
               "Fake official proof-tool lifecycle was configured but official-direct-zkir was not requested."
             else if failures = [] then
               "Fake official proof-tool lifecycle produced complete delegated outputs, but CABOL still treats them as untrusted test evidence and does not enable official ZKIR success."
             else
               "Fake official proof-tool lifecycle failed closed before any official success manifest could be written.") );
      ]
  in
  {
    fake_status;
    fake_version_probe_status = version_probe_status;
    fake_invocation_status = invocation_status;
    fake_artifact_validation_status = artifact_validation_status;
    fake_tool_version;
    fake_failures = failures;
    fake_json = json;
  }

let official_fake_tool_lifecycle_disabled_json =
  `Assoc
    [
      ("format", `String "cabol-official-proof-tool-fake-lifecycle");
      ("version", `Int 1);
      ("target", `String "MIDNIGHT-ZKIR-V1");
      ("enabled", `Bool false);
      ("status", `String "not-configured");
      ("officialZkir", `Bool false);
      ("rawZkirEmitted", `Bool false);
      ("failures", `List []);
    ]

(* Lane X item 2: the default tool input is the serializer-owned bzkir;
   the tool writes keys only. *)
let official_proof_tool_default_compile_command =
  "zkir compile <official-zkir-binary> <prover-key-output> <verifier-key-output>"

(* DEF-E-13: template validation is substring-based (it accepts templates
   like `--text=<official-zkir-text>`), so substitution must also replace
   the placeholders everywhere in the template body — whole-token-only
   substitution let glued placeholders survive verbatim into the shell
   command where `<` and `>` are redirection metacharacters. *)
let replace_global ~needle ~replacement text =
  let needle_len = String.length needle in
  let text_len = String.length text in
  if needle_len = 0 then text
  else
    let buf = Buffer.create text_len in
    let rec loop i =
      if i >= text_len then ()
      else if
        i + needle_len <= text_len && String.sub text i needle_len = needle
      then (
        Buffer.add_string buf replacement;
        loop (i + needle_len))
      else (
        Buffer.add_char buf text.[i];
        loop (i + 1))
    in
    loop 0;
    Buffer.contents buf

(* Substitute the verified pin template (or the canonical default) with the
   per-circuit paths. The first token of the template names the tool binary;
   execution always uses the configured command path. *)
let official_proof_tool_compile_command ~template ~tool_command
    ~text_zkir ~binary_zkir ~prover_key ~verifier_key =
  let template =
    if String.trim template <> "" then template
    else official_proof_tool_default_compile_command
  in
  match String.split_on_char ' ' template |> List.filter (fun t -> t <> "") with
  | [] ->
      Printf.sprintf "%s compile %s %s %s" (Filename.quote tool_command)
        (Filename.quote binary_zkir) (Filename.quote prover_key)
        (Filename.quote verifier_key)
  | _first :: rest ->
      let body = String.concat " " rest in
      let body =
        replace_global ~needle:"<official-zkir-binary>"
          ~replacement:(Filename.quote binary_zkir) body
      in
      let body =
        replace_global ~needle:"<official-zkir-text>"
          ~replacement:(Filename.quote text_zkir) body
      in
      let body =
        replace_global ~needle:"<prover-key-output>"
          ~replacement:(Filename.quote prover_key) body
      in
      let body =
        replace_global ~needle:"<verifier-key-output>"
          ~replacement:(Filename.quote verifier_key) body
      in
      Printf.sprintf "%s %s" (Filename.quote tool_command) body

let json_append fields = function
  | `Assoc base -> `Assoc (base @ fields)
  | json -> json

let official_external_artifact_check_json ~output_dir ~artifact_kind
    ~generation_status ~trusted_for_current_compile ~failure_phase path =
  let status =
    official_direct_artifact_status_json ~output_dir ~artifact_kind
      ~failure_phase ~generation_status ~trusted_for_current_compile path
  in
  let present, non_empty =
    match status with
    | `Assoc fields ->
        ( (match List.assoc_opt "present" fields with
          | Some (`Bool value) -> value
          | _ -> false),
          (match List.assoc_opt "nonEmpty" fields with
          | Some (`Bool value) -> value
          | _ -> false) )
    | _ -> (false, false)
  in
  let check_status =
    if not present then "missing-output"
    else if not non_empty then "empty-output"
    else if trusted_for_current_compile then "present-nonempty-current"
    else "present-nonempty-untrusted"
  in
  json_append
    [
      ("requiredFromDelegatedTool", `Bool true);
      ("checkStatus", `String check_status);
    ]
    status

let official_external_proof_tool_lifecycle ?compatible_version_prefix
    ~requested_official ~output_dir ~official_proof_tool_config
    ~official_serializer_promotion ~proof_circuits official_text =
  let promotion_succeeded =
    official_serializer_promotion.promotion_succeeded
  in
  let promoted_paths =
    official_serializer_promotion.promotion_promoted_paths
  in
  let official_serializer_ready =
    promotion_succeeded
    || bool_field_or_default "readyForOfficialZkir" ~default:false
         (field_or_null "officialSerializerContract" official_text)
  in
  let tool_command = official_proof_tool_config.command in
  let version_arg =
    official_proof_tool_config.version_arg
    |> Option.value ~default:official_proof_tool_default_version_arg
  in
  let tool_available =
    Option.map (fun command -> command_exists command) tool_command
  in
  let tool_discovery_status =
    match tool_command, tool_available with
    | None, _ -> "not-configured"
    | Some _, Some true -> "configured-tool-available"
    | Some _, Some false -> "configured-tool-missing"
    | Some _, None -> "configured-tool-unknown"
  in
  let ( tool_pin_valid_shape,
        tool_pin_verified_official,
        tool_pin_validation_status,
        tool_pin_failures,
        tool_pin_validation ) =
    official_proof_tool_pin_validation_json
      ?load_error:official_proof_tool_config.tool_contract_pin_error
      official_proof_tool_config.tool_contract_pin
  in
  let tool_contract_verification_source =
    if tool_pin_verified_official then "official-proof-tool-pin"
    else if tool_pin_validation_status = "invalid-pin" then
      "invalid-proof-tool-pin"
    else if tool_pin_validation_status = "valid-pin-shape-unverified" then
      "unverified-proof-tool-pin"
    else "none"
  in
  let tool_pin_contract_name =
    Option.map
      (fun pin -> pin.proof_tool_contract_name)
      official_proof_tool_config.tool_contract_pin
  in
  let tool_pin_contract_version =
    Option.map
      (fun pin -> pin.proof_tool_contract_version)
      official_proof_tool_config.tool_contract_pin
  in
  let tool_pin_authority =
    Option.map
      (fun pin -> pin.proof_tool_authority)
      official_proof_tool_config.tool_contract_pin
  in
  let circuits =
    official_direct_artifact_circuits ~proof_circuits official_text
  in
  let existing_artifacts = official_direct_existing_artifacts ~output_dir in
  let stale_artifacts =
    existing_artifacts
    |> List.filter (fun path ->
           not
             (List.exists
                (fun promoted -> String.equal promoted path)
                promoted_paths))
  in
  let command_json =
    match tool_command with
    | None -> `Null
    | Some command -> string_list_json [ command; version_arg ]
  in
  let base_json ~status ~contract_status ~generation_strategy
      ~version_probe_status ~version_probe ~tool_version ~invoked
      ~invocation_status ~invocation_runs ~artifact_validation_status
      ~artifact_checks ~generated_paths ~trusted_paths ~succeeded ~failures
      ~message =
    `Assoc
      [
        ("format", `String "cabol-official-proof-tool-external-lifecycle");
        ("version", `Int 1);
        ("target", `String "MIDNIGHT-ZKIR-V1");
        ( "externalContractDecision",
          official_external_contract_decision_json );
        ("implemented", `Bool true);
        ("requestedOfficial", `Bool requested_official);
        ("status", `String status);
        ("contractStatus", `String contract_status);
        ("generationStrategy", `String generation_strategy);
        ("officialZkir", `Bool false);
        ("rawZkirEmitted", `Bool false);
        ("artifactRoot", `String "direct-zkir/official/");
        ("toolKind", `String "external-command");
        ("toolCommand", option_string_json tool_command);
        ("toolAvailable", option_bool_json tool_available);
        ("toolDiscoveryStatus", `String tool_discovery_status);
        ( "toolContractVerificationSource",
          `String tool_contract_verification_source );
        ( "toolContractPinValidation",
          tool_pin_validation );
        ( "toolContractPinSource",
          option_string_json official_proof_tool_config.tool_contract_pin_source
        );
        ( "toolContractPinProvided",
          `Bool
            (Option.is_some official_proof_tool_config.tool_contract_pin
           || Option.is_some official_proof_tool_config.tool_contract_pin_error)
        );
        ( "toolContractPinValidationStatus",
          `String tool_pin_validation_status );
        ("toolContractPinValidShape", `Bool tool_pin_valid_shape);
        ("toolContractPinVerifiedOfficial", `Bool tool_pin_verified_official);
        ( "toolContractPinValidationFailures",
          string_list_json tool_pin_failures );
        ( "providedProofToolPinContract",
          option_string_json tool_pin_contract_name );
        ( "providedProofToolPinContractVersion",
          option_string_json tool_pin_contract_version );
        ( "providedProofToolPinAuthority",
          option_string_json tool_pin_authority );
        ( "pinnedOfficialProofToolContract",
          if tool_pin_verified_official then
            option_string_json tool_pin_contract_name
          else `Null );
        ( "pinnedOfficialProofToolContractVersion",
          if tool_pin_verified_official then
            option_string_json tool_pin_contract_version
          else `Null );
        ( "pinnedOfficialProofToolAuthority",
          if tool_pin_verified_official then option_string_json tool_pin_authority
          else `Null );
        ("versionProbeArgument", `String version_arg);
        ("versionProbeCommand", command_json);
        ( "versionProbePolicy",
          `String
            "probe-before-proof-artifact-generation-after-official-text-promotion"
        );
        ("versionProbeStatus", `String version_probe_status);
        ("versionProbe", version_probe);
        ("toolVersion", option_string_json tool_version);
        ("invoked", `Bool invoked);
        ("toolInvocationStatus", `String invocation_status);
        ("invocationRuns", `List invocation_runs);
        ( "artifactValidationStatus",
          `String artifact_validation_status );
        ("externalProofToolSucceeded", `Bool succeeded);
        ("officialTextPromotionSucceeded", `Bool promotion_succeeded);
        ( "officialTextPromotionStatus",
          `String official_serializer_promotion.promotion_status );
        ("serializerReady", `Bool official_serializer_ready);
        ( "requiredInputs",
          string_list_json [ "official-zkir-text"; "binary-zkir" ] );
        ( "commandContract",
          `Assoc
            [
              ("subcommand", `String "compile");
              ( "argv",
                string_list_json
                  [
                    "<tool>";
                    "compile";
                    "<official-zkir-binary>";
                    "<prover-key-output>";
                    "<verifier-key-output>";
                  ] );
              ( "binaryZkirOutputPolicy",
                `String
                  "serializer-writes-<circuit>.bzkir-before-tool-invocation;tool-reads-bzkir-writes-keys-only" );
            ] );
        ( "requiredOutputs",
          string_list_json [ "prover-key"; "verifier-key" ] );
        ( "serializerOwnedOutputs",
          string_list_json [ "binary-zkir" ] );
        ("plannedCircuitCount", `Int (List.length circuits));
        ("plannedCircuits", string_list_json circuits);
        ("preExistingStaleArtifacts", string_list_json stale_artifacts);
        ("generatedOfficialProofArtifacts", string_list_json generated_paths);
        ("trustedOfficialProofArtifacts", string_list_json trusted_paths);
        ("artifactChecks", `List artifact_checks);
        ("failures", string_list_json failures);
        ("message", `String message);
      ]
  in
  let make_result ~generated_paths ~status ~contract_status
      ~generation_strategy
      ~version_probe_status ~version_probe ~tool_version ~invoked
      ~invocation_status ~invocation_runs ~artifact_validation_status
      ~artifact_checks ~trusted_paths ~succeeded ~failures ~message =
    {
      proof_lifecycle_status = status;
      proof_lifecycle_contract_status = contract_status;
      proof_lifecycle_generation_strategy = generation_strategy;
      proof_lifecycle_version_probe_status = version_probe_status;
      proof_lifecycle_invocation_status = invocation_status;
      proof_lifecycle_artifact_validation_status = artifact_validation_status;
      proof_lifecycle_tool_version = tool_version;
      proof_lifecycle_invoked = invoked;
      proof_lifecycle_succeeded = succeeded;
      proof_lifecycle_generated_paths = generated_paths;
      proof_lifecycle_trusted_paths = trusted_paths;
      proof_lifecycle_failures = failures;
      proof_lifecycle_json =
        base_json ~status ~contract_status ~generation_strategy
          ~version_probe_status ~version_probe ~tool_version ~invoked
          ~invocation_status ~invocation_runs ~artifact_validation_status
          ~artifact_checks ~generated_paths ~trusted_paths ~succeeded
          ~failures ~message;
    }
  in
  let not_run ~status ~contract_status ~generation_strategy
      ~version_probe_status ~invocation_status ~artifact_validation_status
      ~failures ~message =
      make_result ~status ~contract_status ~generation_strategy
        ~version_probe_status ~version_probe:`Null ~tool_version:None
        ~invoked:false ~invocation_status ~invocation_runs:[]
        ~artifact_validation_status ~artifact_checks:[] ~generated_paths:[]
        ~trusted_paths:[] ~succeeded:false ~failures ~message
  in
  if not requested_official then
    not_run ~status:"not-requested" ~contract_status:"not-requested"
      ~generation_strategy:"not-requested"
      ~version_probe_status:"not-run-not-requested"
      ~invocation_status:"not-invoked-not-requested"
      ~artifact_validation_status:"not-run-not-requested" ~failures:[]
      ~message:
        "External official proof artifact generation was not requested for this backend mode."
  else if not promotion_succeeded then
    not_run ~status:"not-run-official-text-not-promoted"
      ~contract_status:"configured-not-invoked-serializer-blocked"
      ~generation_strategy:"delegated-official-proof-tool-pending-serializer"
      ~version_probe_status:"not-run-serializer-blocked"
      ~invocation_status:"not-invoked-serializer-blocked"
      ~artifact_validation_status:"not-run-serializer-blocked"
      ~failures:
        ("official-proof-tool-official-text-not-promoted"
        :: official_serializer_promotion.promotion_failures)
      ~message:
        "External official proof artifact generation was skipped because official text/source-map promotion did not succeed."
  else if stale_artifacts <> [] then
    not_run ~status:"stale-official-artifacts-present"
      ~contract_status:"configured-not-invoked-stale-artifacts-present"
      ~generation_strategy:"stale-official-artifacts-present"
      ~version_probe_status:"not-run-stale-artifacts-present"
      ~invocation_status:"not-invoked-stale-artifacts-present"
      ~artifact_validation_status:"not-run-stale-artifacts-present"
      ~failures:("stale-official-artifacts-present" :: stale_artifacts)
      ~message:
        "Existing untrusted official proof artifacts are present; CABOL will not overwrite them during the current compile."
  else if String.equal tool_pin_validation_status "invalid-pin" then
    not_run ~status:"proof-tool-contract-pin-invalid"
      ~contract_status:"invalid-official-proof-tool-contract-pin"
      ~generation_strategy:"delegated-official-proof-tool-invalid-contract-pin"
      ~version_probe_status:"not-run-invalid-proof-tool-pin"
      ~invocation_status:"not-invoked-invalid-proof-tool-pin"
      ~artifact_validation_status:"not-run-invalid-proof-tool-pin"
      ~failures:
        (unique_strings
           ("official-proof-tool-contract-pin-invalid" :: tool_pin_failures))
      ~message:
        "Official text/source-map artifacts were promoted, but the configured proof-tool contract pin is invalid; CABOL did not probe or invoke the proof artifact tool."
  else
    match tool_command, tool_available with
    | None, _ ->
        not_run ~status:"tool-not-configured"
          ~contract_status:"not-configured"
          ~generation_strategy:
            "pending-official-proof-tool-contract-after-text-promotion"
          ~version_probe_status:"not-run-tool-not-configured"
          ~invocation_status:"not-invoked-tool-not-configured"
          ~artifact_validation_status:"not-run-tool-not-configured"
          ~failures:[ "official-proof-tool-not-configured" ]
          ~message:
            "Official text/source-map artifacts were promoted, but no official proof tool command is configured."
    | Some _, Some false ->
        not_run ~status:"tool-missing"
          ~contract_status:"configured-tool-missing"
          ~generation_strategy:
            "delegated-official-proof-tool-unavailable-after-text-promotion"
          ~version_probe_status:"not-run-tool-missing"
          ~invocation_status:"not-invoked-tool-missing"
          ~artifact_validation_status:"not-run-tool-missing"
          ~failures:[ "official-proof-tool-unavailable" ]
          ~message:
            "Official text/source-map artifacts were promoted, but the configured official proof tool command is missing."
    | Some command, _ ->
        (* Lane X item 2: the tool consumes the promoted text (provenance)
           and the serializer-owned bzkir (compile input); both must be
           present and non-empty before invocation. *)
        let circuit_input_failures =
          circuits
          |> List.concat_map (fun circuit ->
                 let text_zkir = official_direct_artifact_path circuit "zkir" in
                 let binary_zkir =
                   official_direct_artifact_path circuit "bzkir"
                 in
                 let full_text_zkir = Filename.concat output_dir text_zkir in
                 let full_binary_zkir =
                   Filename.concat output_dir binary_zkir
                 in
                 (if Sys.file_exists full_text_zkir then []
                  else [ "official-proof-tool-missing-input:" ^ text_zkir ])
                 @
                 (if artifact_is_nonempty ~output_dir text_zkir then []
                  else [ "official-proof-tool-empty-input:" ^ text_zkir ])
                 @
                 (if Sys.file_exists full_binary_zkir then []
                  else
                    [ "official-proof-tool-missing-input:" ^ binary_zkir ])
                 @
                 (if artifact_is_nonempty ~output_dir binary_zkir then []
                  else [ "official-proof-tool-empty-input:" ^ binary_zkir ]))
        in
        let input_failures = circuit_input_failures in
        if input_failures <> [] then
          not_run ~status:"input-preflight-failed"
            ~contract_status:"configured-not-invoked-input-preflight-failed"
            ~generation_strategy:
              "delegated-official-proof-tool-input-preflight-failed"
            ~version_probe_status:"not-run-input-preflight-failed"
            ~invocation_status:"not-invoked-input-preflight-failed"
            ~artifact_validation_status:"not-run-input-preflight-failed"
            ~failures:input_failures
            ~message:
              "External official proof artifact generation was skipped because promoted text, serializer-owned binary ZKIR, or ABI inputs were not present and non-empty."
        else
          let version_command =
            Printf.sprintf "%s %s" (Filename.quote command)
              (Filename.quote version_arg)
          in
          let version_probe = run_captured_shell_command version_command in
          let version_stdout = String.trim version_probe.captured_stdout in
          let version_ok =
            version_probe.captured_exit_code = 0 && version_stdout <> ""
            &&
            (match compatible_version_prefix with
            | Some prefix -> string_has_prefix ~prefix version_stdout
            | None -> true)
          in
          if not version_ok then
            let failure =
              if version_probe.captured_exit_code <> 0 then
                "official-proof-tool-version-probe-failed"
              else if version_stdout = "" then
                "official-proof-tool-version-probe-empty-output"
              else "official-proof-tool-version-incompatible"
            in
              make_result ~status:"external-proof-tool-lifecycle-failed"
                ~contract_status:"configured-proof-artifact-lifecycle-failed"
              ~generation_strategy:
                "delegated-official-proof-tool-version-probe-failed"
              ~version_probe_status:"version-probe-failed"
              ~version_probe:(captured_command_json version_probe)
              ~tool_version:None ~invoked:false
              ~invocation_status:"not-invoked-version-probe-failed"
              ~invocation_runs:[]
                ~artifact_validation_status:"not-run-version-probe-failed"
                ~artifact_checks:[] ~generated_paths:[] ~trusted_paths:[]
                ~succeeded:false
              ~failures:[ failure ]
              ~message:
                "The configured official proof tool failed its version probe; CABOL did not invoke proof artifact generation."
          else
            let runs =
              circuits
              |> List.map (fun circuit ->
                     let rel_text =
                       official_direct_artifact_path circuit "zkir"
                     in
                     let rel_map =
                       official_direct_artifact_path circuit "zkir.map.json"
                     in
                     let rel_bzkir =
                       official_direct_artifact_path circuit "bzkir"
                     in
                     let rel_prover =
                       official_direct_artifact_path circuit "prover"
                     in
                     let rel_verifier =
                       official_direct_artifact_path circuit "verifier"
                     in
                     let text_zkir = Filename.concat output_dir rel_text in
                     let binary_zkir = Filename.concat output_dir rel_bzkir in
                     let prover_key = Filename.concat output_dir rel_prover in
                     let verifier_key =
                       Filename.concat output_dir rel_verifier
                     in
                      let pin_template =
                        match
                          Option.bind
                            official_proof_tool_config.tool_contract_pin
                            (fun pin -> pin.proof_tool_compile_command)
                        with
                        | Some template -> template
                        | None -> ""
                      in
                     let command_text =
                       official_proof_tool_compile_command
                         ~template:pin_template ~tool_command:command
                         ~text_zkir ~binary_zkir ~prover_key ~verifier_key
                     in
                     let result = run_captured_shell_command command_text in
                     let ok = result.captured_exit_code = 0 in
                     ( ok,
                       `Assoc
                         [
                           ("circuit", `String circuit);
                           ("textZkir", `String rel_text);
                           ("sourceMap", `String rel_map);
                           ("midnightAbi", `String midnight_abi_artifact_name);
                           ("binaryZkir", `String rel_bzkir);
                           ("proverKey", `String rel_prover);
                           ("verifierKey", `String rel_verifier);
                           ("command", `String command_text);
                           ( "status",
                             `String (if ok then "succeeded" else "failed") );
                           ("exitCode", `Int result.captured_exit_code);
                           ("stdout", `String (String.trim result.captured_stdout));
                           ("stderr", `String (String.trim result.captured_stderr));
                         ] ))
            in
            let invocation_successes, invocation_rows = List.split runs in
            let invocation_ok = List.for_all Fun.id invocation_successes in
            if not invocation_ok then
                make_result ~status:"external-proof-tool-lifecycle-failed"
                ~contract_status:"configured-proof-artifact-lifecycle-failed"
                ~generation_strategy:
                  "delegated-official-proof-tool-invocation-failed"
                ~version_probe_status:"version-probe-succeeded"
                ~version_probe:(captured_command_json version_probe)
                ~tool_version:(Some version_stdout) ~invoked:true
                ~invocation_status:"proof-artifact-generation-failed"
                ~invocation_runs:invocation_rows
                  ~artifact_validation_status:
                    "not-run-invocation-not-successful"
                  ~artifact_checks:[] ~generated_paths:[] ~trusted_paths:[]
                  ~succeeded:false
                ~failures:[ "official-proof-tool-invocation-failed" ]
                ~message:
                  "The configured official proof tool was invoked, but at least one circuit generation command failed."
            else
              (* Lane X item 2: post-invocation validation covers the
                 tool-owned keys only; the serializer-owned bzkir was
                 validated in preflight. *)
              let tool_output_specs =
                circuits
                |> List.concat_map (fun circuit ->
                       official_tool_owned_artifact_specs circuit)
              in
              let output_failures =
                tool_output_specs
                |> List.concat_map (fun (_artifact_kind, path) ->
                       if not (Sys.file_exists (Filename.concat output_dir path))
                       then
                         [ "official-proof-tool-missing-output:" ^ path ]
                       else if not (artifact_is_nonempty ~output_dir path)
                       then [ "official-proof-tool-empty-output:" ^ path ]
                       else [])
              in
              let validation_ok = output_failures = [] in
              let lifecycle_artifact_specs =
                circuits
                |> List.concat_map (fun circuit ->
                       official_delegated_artifact_specs circuit)
              in
              let generated_output_paths =
                if validation_ok then List.map snd lifecycle_artifact_specs
                else []
              in
              let trusted_outputs =
                validation_ok && tool_pin_verified_official
              in
              let trusted_paths =
                if trusted_outputs then generated_output_paths else []
              in
              let artifact_checks =
                lifecycle_artifact_specs
                |> List.map (fun (artifact_kind, path) ->
                       let trusted =
                         List.exists
                           (fun trusted_path ->
                             String.equal trusted_path path)
                           trusted_paths
                       in
                       official_external_artifact_check_json ~output_dir
                         ~artifact_kind
                         ~generation_status:
                           (if trusted then "generated-current"
                            else if validation_ok then
                              "generated-current-untrusted"
                            else "proof-tool-validation-failed")
                         ~trusted_for_current_compile:trusted
                         ~failure_phase:
                           (if trusted then None
                            else Some "official-proof-artifact-lifecycle")
                         path)
              in
              if trusted_outputs then
                make_result
                  ~status:"external-proof-artifacts-generated"
                  ~contract_status:
                    "configured-proof-artifact-lifecycle-succeeded"
                  ~generation_strategy:
                    "delegated-official-proof-tool-generated-keys-over-serializer-bzkir"
                  ~version_probe_status:"version-probe-succeeded"
                  ~version_probe:(captured_command_json version_probe)
                  ~tool_version:(Some version_stdout) ~invoked:true
                  ~invocation_status:"proof-artifact-generation-succeeded"
                  ~invocation_runs:invocation_rows
                  ~artifact_validation_status:
                    "external-artifacts-present-nonempty-current"
                  ~artifact_checks ~generated_paths:generated_output_paths
                  ~trusted_paths ~succeeded:true
                  ~failures:[]
                  ~message:
                    "The configured official proof tool generated current prover-key and verifier-key artifacts for every promoted circuit over the serializer-owned binary ZKIR."
              else if validation_ok then
                let trust_failures =
                  unique_strings
                    ([
                       "official-proof-tool-contract-pin-not-verified";
                     ]
                    @
                    match tool_pin_validation_status with
                    | "no-pin-provided" ->
                        [ "official-proof-tool-contract-pin-not-provided" ]
                    | "valid-pin-shape-unverified" ->
                        [ "official-proof-tool-contract-pin-unverified" ]
                    | _ -> [])
                in
                make_result
                  ~status:"external-proof-artifacts-generated-untrusted"
                  ~contract_status:
                    "configured-proof-artifact-lifecycle-succeeded-untrusted"
                  ~generation_strategy:
                    "delegated-official-proof-tool-generated-untrusted-keys-over-serializer-bzkir"
                  ~version_probe_status:"version-probe-succeeded"
                  ~version_probe:(captured_command_json version_probe)
                  ~tool_version:(Some version_stdout) ~invoked:true
                  ~invocation_status:"proof-artifact-generation-succeeded"
                  ~invocation_runs:invocation_rows
                  ~artifact_validation_status:
                    "external-artifacts-present-nonempty-untrusted"
                  ~artifact_checks ~generated_paths:generated_output_paths
                  ~trusted_paths:[] ~succeeded:false
                  ~failures:trust_failures
                  ~message:
                    "The configured proof tool generated non-empty prover-key and verifier-key artifacts over the serializer-owned binary ZKIR, but CABOL did not trust them because the proof-tool contract pin is not verified official."
              else
                  make_result ~status:"external-proof-tool-lifecycle-failed"
                  ~contract_status:
                    "configured-proof-artifact-lifecycle-failed"
                  ~generation_strategy:
                    "delegated-official-proof-tool-output-validation-failed"
                  ~version_probe_status:"version-probe-succeeded"
                  ~version_probe:(captured_command_json version_probe)
                  ~tool_version:(Some version_stdout) ~invoked:true
                  ~invocation_status:"proof-artifact-generation-succeeded"
                  ~invocation_runs:invocation_rows
                  ~artifact_validation_status:
                    "external-artifact-validation-failed"
                    ~artifact_checks ~generated_paths:[] ~trusted_paths:[]
                    ~succeeded:false
                  ~failures:output_failures
                  ~message:
                    "The configured official proof tool exited successfully, but one or more tool-owned key artifacts were missing or empty."

let official_external_proof_tool_lifecycle_disabled_json =
  `Assoc
    [
      ("format", `String "cabol-official-proof-tool-external-lifecycle");
      ("version", `Int 1);
      ("target", `String "MIDNIGHT-ZKIR-V1");
      ("implemented", `Bool true);
      ("requestedOfficial", `Bool false);
      ("status", `String "not-run");
      ("officialZkir", `Bool false);
      ("rawZkirEmitted", `Bool false);
      ("invoked", `Bool false);
      ("externalProofToolSucceeded", `Bool false);
      ("trustedOfficialProofArtifacts", `List []);
      ("failures", `List []);
    ]

let official_direct_proof_artifacts_json ?official_proof_tool_lifecycle
    ?official_proof_runner_status
    ?(official_proof_runner_ready_for_replay = false)
    ?(official_proof_runner_failures = []) ~output_dir ~backend_mode
    ?(official_direct_success = false) ~official_proof_tool_config
    ~official_serializer_promotion ~proof_circuits official_text =
  let requested_official =
    match backend_mode with Official_direct_zkir -> true | _ -> false
  in
  let promotion_succeeded =
    official_serializer_promotion.promotion_succeeded
  in
  let promoted_paths =
    official_serializer_promotion.promotion_promoted_paths
  in
  let official_serializer_ready =
    promotion_succeeded
    || bool_field_or_default "readyForOfficialZkir" ~default:false
         (field_or_null "officialSerializerContract" official_text)
  in
  let tool_contract =
    official_direct_proof_tool_contract_json ?official_proof_tool_lifecycle
      ~requested_official
      ~official_serializer_ready ~official_proof_tool_config official_text
  in
  let circuits =
    official_direct_artifact_circuits ~proof_circuits official_text
  in
  let fake_lifecycle_result =
    Option.map
      (official_fake_tool_lifecycle_json ~requested_official
         ~official_serializer_ready ~circuits)
      official_proof_tool_config.fake_lifecycle
  in
  let external_lifecycle_result =
    if Option.is_some fake_lifecycle_result then None
    else official_proof_tool_lifecycle
  in
  let external_lifecycle_succeeded =
    match external_lifecycle_result with
    | Some result -> result.proof_lifecycle_succeeded
    | None -> false
  in
  let external_lifecycle_invoked =
    match external_lifecycle_result with
    | Some result -> result.proof_lifecycle_invoked
    | None -> false
  in
  let external_lifecycle_failures =
    match external_lifecycle_result with
    | Some result -> result.proof_lifecycle_failures
    | None -> []
  in
  let external_lifecycle_generated_untrusted =
    match external_lifecycle_result with
    | Some result ->
        String.equal result.proof_lifecycle_status
          "external-proof-artifacts-generated-untrusted"
    | None -> false
  in
  let proof_runner_verified_success =
    match official_proof_runner_status with
    | Some "proof-runner-prove-and-verify-succeeded-verified" -> true
    | _ -> false
  in
  let proof_runner_incomplete_replay_coverage =
    match official_proof_runner_status with
    | Some "proof-runner-prove-and-verify-succeeded-incomplete-replay-coverage" ->
        true
    | _ -> false
  in
  let proof_runner_success_trusted =
    proof_runner_verified_success || proof_runner_incomplete_replay_coverage
  in
  let generated_paths =
    match external_lifecycle_result with
    | Some result -> result.proof_lifecycle_generated_paths
    | _ -> []
  in
  let trusted_paths = promoted_paths @ generated_paths in
  let existing_artifacts = official_direct_existing_artifacts ~output_dir in
  let stale_artifacts =
    existing_artifacts
    |> List.filter (fun path ->
           not
             (List.exists
                (fun trusted -> String.equal trusted path)
                trusted_paths))
  in
  let stale_artifacts_present = stale_artifacts <> [] in
  let stale_artifacts_block =
    stale_artifacts_present && not external_lifecycle_invoked
  in
  let proof_runner_blocker_status =
    match official_proof_runner_status with
    | Some "proof-runner-contract-ready-runtime-inputs-required" ->
        "proof-runner-inputs-required"
    | Some "proof-runner-tool-not-configured" -> "proof-runner-not-configured"
    | Some "proof-runner-tool-missing" -> "proof-runner-missing"
    | Some "proof-runner-version-probe-failed" ->
        "proof-runner-version-probe-failed"
    | Some "proof-runner-replay-input-validation-failed" ->
        "proof-runner-replay-input-validation-failed"
    | Some "proof-runner-invocation-failed" ->
        "proof-runner-invocation-failed"
    | Some "proof-runner-output-validation-failed" ->
        "proof-runner-output-validation-failed"
    | Some "proof-runner-contract-rejected" ->
        "proof-runner-contract-rejected"
    | Some "proof-runner-verifier-rejected" ->
        "proof-runner-verifier-rejected"
    | Some "proof-runner-prove-and-verify-succeeded-verified" ->
        "proof-runner-succeeded-verified"
    | Some "proof-runner-prove-and-verify-succeeded-incomplete-replay-coverage" ->
        "proof-runner-replay-incomplete-coverage"
    | Some "proof-runner-prove-and-verify-succeeded-untrusted" ->
        "proof-runner-succeeded-untrusted"
    | Some "blocked-before-proof-artifacts" -> "proof-runner-blocked"
    | Some status -> status
    | None -> "proof-runner-blocked"
  in
  let status =
    if stale_artifacts_block then "stale-official-artifacts-present"
    else
      match fake_lifecycle_result with
      | Some result -> result.fake_status
      | None ->
          if external_lifecycle_succeeded then
            "official-proof-artifacts-generated-" ^ proof_runner_blocker_status
          else (
            match external_lifecycle_result with
            | Some result
              when result.proof_lifecycle_invoked
                   || String.equal result.proof_lifecycle_version_probe_status
                        "version-probe-failed" ->
                result.proof_lifecycle_status
            | _ ->
                if not requested_official then "not-requested"
                else if promotion_succeeded then
                  "official-text-promoted-binary-key-lifecycle-blocked"
                else if not official_serializer_ready then
                  "blocked-before-artifact-generation"
                else "missing-official-proof-artifacts")
  in
  let generation_status =
    if Option.is_some fake_lifecycle_result then "fake-lifecycle"
    else if external_lifecycle_succeeded then "generated-current"
    else if external_lifecycle_generated_untrusted then
      "generated-current-untrusted"
    else if external_lifecycle_invoked then "proof-tool-lifecycle-failed"
    else if promotion_succeeded then "not-generated-binary-key-lifecycle"
    else if requested_official && official_serializer_ready then "missing"
    else "not-generated"
  in
  let failure_phase =
    if requested_official then Some "official-proof-artifact-lifecycle"
    else if stale_artifacts_present then Some "official-proof-artifact-lifecycle"
    else None
  in
  let generation_strategy =
    match fake_lifecycle_result with
    | Some _ -> "fake-official-proof-tool-lifecycle-test"
    | None ->
        if external_lifecycle_succeeded || external_lifecycle_invoked then
          match external_lifecycle_result with
          | Some result -> result.proof_lifecycle_generation_strategy
          | None -> "delegated-official-proof-tool-lifecycle"
        else if not requested_official then "not-requested"
        else if promotion_succeeded && not tool_contract.tool_configured then
          "pending-official-proof-tool-contract-after-text-promotion"
        else if promotion_succeeded && tool_contract.tool_available = Some false
        then "delegated-official-proof-tool-unavailable-after-text-promotion"
        else if promotion_succeeded then
          "delegated-official-proof-tool-pending-binary-key-generation"
        else if not tool_contract.tool_configured then
          "pending-official-tool-contract"
        else if tool_contract.tool_available = Some false then
          "delegated-official-proof-tool-unavailable"
        else if not official_serializer_ready then
          "delegated-official-proof-tool-pending-serializer"
        else "delegated-official-proof-tool-pending-artifact-generation"
  in
  let tool_version_probe_status =
    match fake_lifecycle_result with
    | Some result -> result.fake_version_probe_status
    | None -> (
        match external_lifecycle_result with
        | Some result -> result.proof_lifecycle_version_probe_status
        | None -> tool_contract.version_probe_status)
  in
  let tool_invocation_status =
    match fake_lifecycle_result with
    | Some result -> result.fake_invocation_status
    | None -> (
        match external_lifecycle_result with
        | Some result -> result.proof_lifecycle_invocation_status
        | None -> tool_contract.invocation_status)
  in
  let tool_version =
    match fake_lifecycle_result with
    | Some result -> result.fake_tool_version
    | None -> (
        match external_lifecycle_result with
        | Some result -> result.proof_lifecycle_tool_version
        | None -> None)
  in
  let fake_lifecycle_failures =
    match fake_lifecycle_result with
    | Some result -> result.fake_failures
    | None -> []
  in
  let fake_lifecycle_json =
    match fake_lifecycle_result with
    | Some result -> result.fake_json
    | None -> official_fake_tool_lifecycle_disabled_json
  in
  let fake_artifact_validation_status =
    match fake_lifecycle_result with
    | Some result -> result.fake_artifact_validation_status
    | None -> "not-run-fake-lifecycle-not-configured"
  in
  let external_lifecycle_json =
    match external_lifecycle_result with
    | Some result -> result.proof_lifecycle_json
    | None -> official_external_proof_tool_lifecycle_disabled_json
  in
  let external_artifact_validation_status =
    match external_lifecycle_result with
    | Some result -> result.proof_lifecycle_artifact_validation_status
    | None -> "not-run-external-lifecycle-not-configured"
  in
  let blockers =
    if stale_artifacts_block then
      "stale-official-artifacts-present" :: stale_artifacts
    else if requested_official then
      unique_strings
        (tool_contract.blockers @ fake_lifecycle_failures
        @ external_lifecycle_failures
        @
        (if external_lifecycle_succeeded then
          if proof_runner_verified_success && official_direct_success then []
          else if proof_runner_incomplete_replay_coverage then
            official_proof_runner_failures
          else if proof_runner_verified_success then
            [ "official-direct-backend-availability-not-promoted" ]
          else if official_proof_runner_failures = [] then
            [ "official-proof-runner-replay-not-run" ]
          else official_proof_runner_failures
        else if promotion_succeeded then
          [ "binary-zkir-key-lifecycle-unimplemented" ]
        else []))
    else []
  in
  let message =
    if stale_artifacts_block then
      "Official direct proof artifacts already exist under direct-zkir/official/, but CABOL did not generate trusted official artifacts for this compile."
    else
      match fake_lifecycle_result with
      | Some result when result.fake_failures = [] ->
          "Fake official proof-tool lifecycle completed, but CABOL keeps official-direct-zkir fail-closed and does not trust fake outputs."
      | Some _ ->
          "Fake official proof-tool lifecycle failed closed. CABOL did not write an official success manifest."
      | None
        when external_lifecycle_succeeded && proof_runner_verified_success
             && official_direct_success ->
          "Official text/source-map, binary ZKIR, prover-key, verifier-key, and verified proof-runner replay artifacts were generated for this compile; CABOL promoted official-direct-zkir for the supported official-direct subset."
      | None
        when external_lifecycle_succeeded
             && proof_runner_incomplete_replay_coverage ->
          "Official text/source-map, binary ZKIR, prover-key, verifier-key, and trusted selected-circuit proof-runner replay artifacts were generated for this compile, but proof-circuit replay coverage is incomplete. CABOL keeps official-direct-zkir fail-closed until every proof-required circuit has verified replay evidence."
      | None when external_lifecycle_succeeded && proof_runner_verified_success
        ->
          "Official text/source-map, binary ZKIR, prover-key, verifier-key, and verified proof-runner replay artifacts were generated for this compile, but not every official-success conjunct passed (serializer promotion and proof-runner digest binding must also complete). CABOL keeps official-direct-zkir fail-closed."
      | None when external_lifecycle_succeeded ->
          "Official text/source-map, binary ZKIR, prover-key, and verifier-key artifacts were generated for this compile, but proof-runner replay was not invoked."
      | None when external_lifecycle_generated_untrusted ->
          "Official text/source-map, binary ZKIR, prover-key, and verifier-key artifacts were generated for this compile, but the proof-tool contract pin was not verified official, so CABOL did not trust those artifacts."
      | None
        when external_lifecycle_invoked || external_lifecycle_failures <> [] ->
          "Configured official proof-tool lifecycle failed closed. CABOL did not claim official ZKIR success."
      | None when promotion_succeeded ->
          "Official text and source-map artifacts were promoted for this compile, but binary ZKIR and proof keys are not generated yet."
      | None when requested_official ->
          "Official direct proof artifacts are not generated because serializer promotion and the binary/key lifecycle did not produce trusted artifacts for this compile."
      | None ->
          "Official direct proof artifact generation was not requested for this backend mode."
  in
  let machine_phase =
    match failure_phase with
    | Some "official-proof-artifact-lifecycle" -> "artifact-lifecycle"
    | Some phase -> phase
    | None -> "configuration"
  in
  let machine_code =
    if stale_artifacts_block then "stale-official-artifacts-present" else status
  in
  let machine_status =
    `Assoc
      [
        ("target", `String "MIDNIGHT-ZKIR-V1");
        ("backendMode", `String (backend_mode_name backend_mode));
        ("phase", `String machine_phase);
        ( "failurePhase",
          match failure_phase with Some phase -> `String phase | None -> `Null
        );
        ("code", `String machine_code);
        ("status", `String status);
        ("officialZkir", `Bool official_direct_success);
        ("rawZkirEmitted", `Bool official_direct_success);
        ("staleArtifactsPresent", `Bool stale_artifacts_present);
        ("staleArtifactCount", `Int (List.length stale_artifacts));
      ]
  in
  let stale_artifact_machine_row path =
    `Assoc
      [
        ("target", `String "MIDNIGHT-ZKIR-V1");
        ("backendMode", `String (backend_mode_name backend_mode));
        ("phase", `String "artifact-lifecycle");
        ("failurePhase", `String "official-proof-artifact-lifecycle");
        ("layer", `String "official-direct-proof-artifacts");
        ("code", `String "stale-official-proof-artifact");
        ("locationKind", `String "official-direct-proof-artifact");
        ( "location",
          `Assoc
            [
              ("kind", `String "official-direct-proof-artifact");
              ("artifactRoot", `String "direct-zkir/official/");
              ("artifact", `String path);
              ("status", `String status);
            ] );
        ("redactionStatus", `String "public-artifact-metadata-only");
        ( "humanMessage",
          `String
            "A pre-existing untrusted official proof artifact blocks the current official-direct compile." );
      ]
  in
  let machine_diagnostics =
    if stale_artifacts_block then
      `Assoc
        [
          ("target", `String "MIDNIGHT-ZKIR-V1");
          ("backendMode", `String (backend_mode_name backend_mode));
          ("phase", `String "artifact-lifecycle");
          ("failurePhase", `String "official-proof-artifact-lifecycle");
          ("layer", `String "official-direct-proof-artifacts");
          ("code", `String "stale-official-artifacts-present");
          ( "locationKind",
            `String "official-direct-proof-artifact-lifecycle" );
          ( "location",
            `Assoc
              [
                ( "kind",
                  `String "official-direct-proof-artifact-lifecycle" );
                ("artifactRoot", `String "direct-zkir/official/");
                ("status", `String status);
                ("staleArtifactCount", `Int (List.length stale_artifacts));
                ("staleArtifacts", string_list_json stale_artifacts);
              ] );
          ("redactionStatus", `String "public-artifact-metadata-only");
          ("humanMessage", `String message);
        ]
      :: List.map stale_artifact_machine_row stale_artifacts
    else []
  in
  `Assoc
    [
      ("format", `String "cabol-official-direct-proof-artifacts");
      ("version", `Int 1);
      ("target", `String "MIDNIGHT-ZKIR-V1");
      ("requestedMode", `String (backend_mode_name backend_mode));
      ("status", `String status);
      ( "failurePhase",
        match failure_phase with Some phase -> `String phase | None -> `Null );
      ("machineStatus", machine_status);
      ("machineDiagnostics", `List machine_diagnostics);
      ("machineDiagnosticCount", `Int (List.length machine_diagnostics));
      ("officialZkir", `Bool official_direct_success);
      ("rawZkirEmitted", `Bool official_direct_success);
      ("officialDirectSuccessPromoted", `Bool official_direct_success);
      ("artifactRoot", `String "direct-zkir/official/");
      ( "officialDirectGenerationDecision",
        official_direct_generation_decision_json );
      ("generationStrategy", `String generation_strategy);
      ("toolDelegationConfigured", `Bool tool_contract.tool_configured);
      ("toolName", option_string_json tool_contract.tool_command);
      ("toolCommand", option_string_json tool_contract.tool_command);
      ("toolAvailable", option_bool_json tool_contract.tool_available);
      ("toolDiscoveryStatus", `String tool_contract.discovery_status);
      ("toolContractStatus", `String tool_contract.status);
      ("toolVersionProbeArgument", `String tool_contract.version_arg);
      ("toolVersionProbeStatus", `String tool_version_probe_status);
      ("toolInvocationStatus", `String tool_invocation_status);
      ("toolVersion", option_string_json tool_version);
      ("officialProofToolContract", tool_contract.json);
      ( "officialProofRunnerStatus",
        match official_proof_runner_status with
        | Some status -> `String status
        | None -> `String "not-evaluated" );
      ( "officialProofRunnerReadyForReplay",
        `Bool official_proof_runner_ready_for_replay );
      ( "officialProofRunnerSuccessTrusted",
        `Bool proof_runner_success_trusted );
      ( "officialProofRunnerBlockers",
        string_list_json official_proof_runner_failures );
      ("externalProofToolLifecycleImplemented", `Bool true);
      ( "externalProofToolLifecycleStatus",
        match external_lifecycle_result with
        | Some result -> `String result.proof_lifecycle_status
        | None -> `String "not-run" );
      ("externalProofToolInvoked", `Bool external_lifecycle_invoked);
      ("externalProofToolSucceeded", `Bool external_lifecycle_succeeded);
      ( "externalProofToolArtifactValidationStatus",
        `String external_artifact_validation_status );
      ( "generatedOfficialProofArtifacts",
        string_list_json generated_paths );
      ( "delegatedProofArtifactsTrusted",
        `Bool external_lifecycle_succeeded );
      ("externalProofToolLifecycle", external_lifecycle_json);
      ( "officialTextPromotionStatus",
        `String official_serializer_promotion.promotion_status );
      ( "officialTextPromotionSucceeded",
        `Bool official_serializer_promotion.promotion_succeeded );
      ( "promotedOfficialArtifacts",
        string_list_json
          official_serializer_promotion.promotion_promoted_paths );
      ("officialTextPromotion", official_serializer_promotion.promotion_json);
      ( "fakeProofToolLifecycleConfigured",
        `Bool (Option.is_some fake_lifecycle_result) );
      ( "fakeProofToolArtifactValidationStatus",
        `String fake_artifact_validation_status );
      ("fakeProofToolLifecycle", fake_lifecycle_json);
      ("staleArtifactCount", `Int (List.length stale_artifacts));
      ("staleArtifacts", string_list_json stale_artifacts);
      ("staleArtifactsPresent", `Bool stale_artifacts_present);
      ( "officialSerializerContractStatus",
        field_or_null "officialSerializerContractStatus" official_text );
      ( "officialSerializerBlockers",
        field_or_null "officialSerializerBlockers" official_text );
      ( "requiredArtifacts",
        string_list_json
          [ "textZkir"; "binaryZkir"; "proverKey"; "verifierKey"; "sourceMap" ]
      );
      ("circuitCount", `Int (List.length circuits));
      ( "circuits",
        `List
          (List.map
             (official_direct_circuit_proof_artifacts_json ~output_dir
                ~failure_phase ~generation_status
                ~promoted_paths ~generated_paths ~trusted_paths
                ~promotion_succeeded)
             circuits) );
      ("blockers", string_list_json blockers);
      ("message", `String message);
    ]

type artifact_staleness_family_summary = {
  family_json : Yojson.Safe.t;
  confirmed_stale_paths : string list;
  potentially_stale_paths : string list;
}

let artifact_status_present json = assoc_bool "present" json

let artifact_status_matches_expected = function
  | `Assoc fields -> (
    match List.assoc_opt "matchesExpectedContentDigest" fields with
    | Some (`Bool value) -> Some value
    | _ -> None )
  | _ -> None

let artifact_staleness_summary_json ~output_dir ~backend_mode ~toolchain
    ~proof_circuits ~direct_zkir_expected_contents ~direct_zkir_sidecar_files
    ~official_direct_proof_artifacts =
  let toolchain_status =
    Option.value (assoc_string "status" toolchain.manifest) ~default:"unknown"
  in
  let toolchain_succeeded = String.equal toolchain_status "success" in
  let compact_artifact_specs =
    proof_circuits
    |> List.concat_map (fun circuit ->
           let path suffix =
             Printf.sprintf "%s/%s.%s"
               (if suffix = "prover" || suffix = "verifier" then "keys"
                else "zkir")
               circuit suffix
           in
           [
             ("managed-text-zkir", circuit, path "zkir");
             ("managed-binary-zkir", circuit, path "bzkir");
             ("managed-prover-key", circuit, path "prover");
             ("managed-verifier-key", circuit, path "verifier");
           ])
  in
  let compact_rows, compact_potentially_stale =
    compact_artifact_specs
    |> List.fold_left
         (fun (rows, potentially_stale) (artifact_kind, circuit, path) ->
           let status = artifact_status_json ~output_dir path in
           let present = artifact_status_present status in
           let is_potentially_stale = present && not toolchain_succeeded in
           let freshness =
             if not present then "missing"
             else if toolchain_succeeded then "current-or-external-tool-output"
             else "potentially-stale-no-current-managed-success"
           in
           ( `Assoc
               [
                 ("artifactKind", `String artifact_kind);
                 ("circuit", `String circuit);
                 ("path", `String path);
                 ("artifactStatus", status);
                 ("freshnessStatus", `String freshness);
                 ("confirmedStale", `Bool false);
                 ("potentiallyStale", `Bool is_potentially_stale);
               ]
             :: rows,
             if is_potentially_stale then path :: potentially_stale
             else potentially_stale ))
         ([], [])
  in
  let compact_family =
    let potentially_stale = List.rev compact_potentially_stale in
    {
      family_json =
        `Assoc
          [
            ("family", `String "compact-managed-artifacts");
            ("statusPath", `String "proofArtifactStatus");
            ("artifactRoots", string_list_json [ "zkir/"; "keys/" ]);
            ("toolchainStatus", `String toolchain_status);
            ( "staleDetectionStatus",
              `String
                (if toolchain_succeeded then "current-toolchain-success"
                 else
                   "presence-only-potential-stale-when-toolchain-not-success")
            );
            ( "digestBinding",
              `String "external-tool-owned-not-cabol-digest-bound" );
            ("artifactCount", `Int (List.length compact_artifact_specs));
            ( "presentArtifactCount",
              `Int
                (List.length
                   (List.filter
                      (fun (_kind, _circuit, path) ->
                        artifact_status_json ~output_dir path
                        |> artifact_status_present)
                      compact_artifact_specs)) );
            ("confirmedStaleArtifactCount", `Int 0);
            ("confirmedStaleArtifacts", `List []);
            ( "potentiallyStaleArtifactCount",
              `Int (List.length potentially_stale) );
            ( "potentiallyStaleArtifacts",
              string_list_json potentially_stale );
            ("artifacts", `List (List.rev compact_rows));
          ];
      confirmed_stale_paths = [];
      potentially_stale_paths = potentially_stale;
    }
  in
  let candidate_specs =
    let top_level =
      direct_zkir_expected_contents
      |> List.map (fun (path, content) ->
             ("direct-json-artifact", None, path, content))
    in
    let sidecar kind files =
      files
      |> List.map (fun (circuit, path, content) ->
             (kind, Some circuit, path, content))
    in
    top_level
    @ sidecar "raw-preview" direct_zkir_sidecar_files.raw_preview_files
    @ sidecar "raw-preview-map" direct_zkir_sidecar_files.raw_preview_map_files
    @ sidecar "raw-preview-program"
        direct_zkir_sidecar_files.raw_preview_program_files
    @ sidecar "raw-encoder" direct_zkir_sidecar_files.raw_encoder_files
    @ sidecar "official-text-candidate"
        direct_zkir_sidecar_files.official_text_candidate_files
    @ sidecar "official-text-candidate-map"
        direct_zkir_sidecar_files.official_text_candidate_map_files
    @ sidecar "official-ir-source-candidate"
        direct_zkir_sidecar_files.official_ir_source_candidate_files
    @ sidecar "official-ir-source-candidate-map"
        direct_zkir_sidecar_files.official_ir_source_candidate_map_files
    @ sidecar "raw-text-candidate"
        direct_zkir_sidecar_files.raw_text_candidate_files
    @ sidecar "raw-text-candidate-map"
        direct_zkir_sidecar_files.raw_text_candidate_map_files
    @ sidecar "raw-artifact" direct_zkir_sidecar_files.raw_artifact_files
    @ sidecar "raw-artifact-map" direct_zkir_sidecar_files.raw_artifact_map_files
  in
  let candidate_rows, candidate_confirmed_stale =
    candidate_specs
    |> List.fold_left
         (fun (rows, confirmed_stale) (artifact_kind, circuit, path, content)
         ->
           let status =
             artifact_status_with_expected_json ~output_dir ~content path
           in
           let present = artifact_status_present status in
           let matches =
             Option.value (artifact_status_matches_expected status)
               ~default:false
           in
           let is_confirmed_stale = present && not matches in
           let freshness =
             if not present then "missing"
             else if matches then "matches-current-cabol-render"
             else "stale-digest-mismatch"
           in
           ( `Assoc
               ([
                  ("artifactKind", `String artifact_kind);
                  ("path", `String path);
                  ("artifactStatus", status);
                  ("freshnessStatus", `String freshness);
                  ("confirmedStale", `Bool is_confirmed_stale);
                  ("potentiallyStale", `Bool false);
                ]
               @
               match circuit with
               | Some circuit -> [ ("circuit", `String circuit) ]
               | None -> [])
             :: rows,
             if is_confirmed_stale then path :: confirmed_stale
             else confirmed_stale ))
         ([], [])
  in
  let candidate_confirmed_stale = List.rev candidate_confirmed_stale in
  let candidate_family =
    {
      family_json =
        `Assoc
          [
            ("family", `String "candidate-direct-artifacts");
            ( "manifestStatusPaths",
              string_list_json
                [
                  "directZkirArtifactStatus";
                  "directZkirRawPreviewFileStatus";
                  "directZkirRawEncoderFileStatus";
                  "directZkirOfficialTextCandidateFileStatus";
                  "directZkirOfficialIrSourceCandidateFileStatus";
                  "directZkirRawTextCandidateFileStatus";
                  "directZkirRawArtifactFileStatus";
                ] );
            ( "artifactRoots",
              string_list_json
                [
                  "direct-zkir/raw-preview/";
                  "direct-zkir/raw-encoder/";
                  "direct-zkir/raw-text/";
                  "direct-zkir/raw-artifact/";
                  "direct-zkir/official-text/";
                ] );
            ("staleDetectionStatus", `String "digest-bound-current-content");
            ("digestBinding", `String "cabol-rendered-expected-content-md5");
            ("artifactCount", `Int (List.length candidate_specs));
            ( "presentArtifactCount",
              `Int
                (List.length
                   (List.filter
                      (fun (_kind, _circuit, path, content) ->
                        artifact_status_with_expected_json ~output_dir ~content
                          path
                        |> artifact_status_present)
                      candidate_specs)) );
            ( "confirmedStaleArtifactCount",
              `Int (List.length candidate_confirmed_stale) );
            ( "confirmedStaleArtifacts",
              string_list_json candidate_confirmed_stale );
            ("potentiallyStaleArtifactCount", `Int 0);
            ("potentiallyStaleArtifacts", `List []);
            ("artifacts", `List (List.rev candidate_rows));
          ];
      confirmed_stale_paths = candidate_confirmed_stale;
      potentially_stale_paths = [];
    }
  in
  let official_confirmed_stale =
    string_list_field "staleArtifacts" official_direct_proof_artifacts
  in
  let official_family =
    {
      family_json =
        `Assoc
          [
            ("family", `String "official-direct-artifacts");
            ("statusPath", `String "officialDirectProofArtifacts");
            ("artifactRoot", `String "direct-zkir/official/");
            ( "lifecycleStatus",
              field_or_null "status" official_direct_proof_artifacts );
            ( "machineStatusPath",
              `String "officialDirectProofArtifacts.machineStatus" );
            ( "machineDiagnosticsPath",
              `String "officialDirectProofArtifacts.machineDiagnostics" );
            ( "machineDiagnosticCountPath",
              `String "officialDirectProofArtifacts.machineDiagnosticCount" );
            ( "staleDetectionStatus",
              `String "official-lifecycle-trust-boundary" );
            ( "digestBinding",
              `String "trusted-current-compile-official-artifact-list" );
            ( "confirmedStaleArtifactsPresent",
              field_or_null "staleArtifactsPresent"
                official_direct_proof_artifacts );
            ( "confirmedStaleArtifactCount",
              field_or_null "staleArtifactCount" official_direct_proof_artifacts
            );
            ( "confirmedStaleArtifacts",
              field_or_null "staleArtifacts" official_direct_proof_artifacts );
            ("potentiallyStaleArtifactCount", `Int 0);
            ("potentiallyStaleArtifacts", `List []);
          ];
      confirmed_stale_paths = official_confirmed_stale;
      potentially_stale_paths = [];
    }
  in
  let families = [ compact_family; candidate_family; official_family ] in
  let confirmed_stale_paths =
    families |> List.concat_map (fun family -> family.confirmed_stale_paths)
  in
  let potentially_stale_paths =
    families |> List.concat_map (fun family -> family.potentially_stale_paths)
  in
  `Assoc
    [
      ("format", `String "cabol-midnight-artifact-staleness-summary");
      ("version", `Int 1);
      ("target", `String "MIDNIGHT-ZKIR-V1");
      ("backendMode", `String (backend_mode_name backend_mode));
      ("familyCount", `Int (List.length families));
      ( "confirmedStaleArtifactsPresent",
        `Bool (confirmed_stale_paths <> []) );
      ( "confirmedStaleArtifactCount",
        `Int (List.length confirmed_stale_paths) );
      ("confirmedStaleArtifacts", string_list_json confirmed_stale_paths);
      ( "potentiallyStaleArtifactsPresent",
        `Bool (potentially_stale_paths <> []) );
      ( "potentiallyStaleArtifactCount",
        `Int (List.length potentially_stale_paths) );
      ( "potentiallyStaleArtifacts",
        string_list_json potentially_stale_paths );
      ( "staleOrPotentiallyStaleArtifactsPresent",
        `Bool (confirmed_stale_paths <> [] || potentially_stale_paths <> [])
      );
      ("families", `List (List.map (fun family -> family.family_json) families));
      ("compactManagedArtifacts", compact_family.family_json);
      ("candidateDirectArtifacts", candidate_family.family_json);
      ("officialDirectArtifacts", official_family.family_json);
      ( "redactionPolicy",
        `String "public-artifact-metadata-only-no-private-payloads" );
    ]

let proof_file_discovery_json ~output_dir ~backend_mode ~proof_circuits
    ~official_direct_proof_artifacts =
  let managed_artifact_path circuit suffix =
    Printf.sprintf "%s/%s.%s"
      (if suffix = "prover" || suffix = "verifier" then "keys" else "zkir")
      circuit suffix
  in
  let managed_file_row circuit_index circuit role status_field suffix =
    let path = managed_artifact_path circuit suffix in
    `Assoc
      [
        ("role", `String role);
        ("path", `String path);
        ( "statusPath",
          `String
            (Printf.sprintf "proofArtifactStatus[%d].%s" circuit_index
               status_field) );
        ("artifactStatus", artifact_status_json ~output_dir path);
      ]
  in
  let managed_circuit_row circuit_index circuit =
    `Assoc
      [
        ("circuit", `String circuit);
        ("artifactRoot", `String "zkir/");
        ("keyRoot", `String "keys/");
        ( "files",
          `List
            [
              managed_file_row circuit_index circuit "managed-text-zkir" "zkir"
                "zkir";
              managed_file_row circuit_index circuit "managed-binary-zkir"
                "bzkir" "bzkir";
              managed_file_row circuit_index circuit "managed-prover-key"
                "proverKey" "prover";
              managed_file_row circuit_index circuit "managed-verifier-key"
                "verifierKey" "verifier";
            ] );
      ]
  in
  let official_file_specs =
    [
      ("official-text-zkir", "textZkir", "zkir");
      ("official-binary-zkir", "binaryZkir", "bzkir");
      ("official-prover-key", "proverKey", "prover");
      ("official-verifier-key", "verifierKey", "verifier");
      ("official-zkir-source-map", "sourceMap", "zkir.map.json");
    ]
  in
  let official_file_row circuit_index circuit (role, status_field, suffix) =
    let status = field_or_null status_field circuit in
    let circuit_name =
      Option.value (assoc_string "circuit" circuit) ~default:"<unknown>"
    in
    let path =
      Option.value (assoc_string "path" status)
        ~default:(official_direct_artifact_path circuit_name suffix)
    in
    `Assoc
      [
        ("role", `String role);
        ("path", `String path);
        ( "statusPath",
          `String
            (Printf.sprintf "officialDirectProofArtifacts.circuits[%d].%s"
               circuit_index status_field) );
        ("artifactStatus", status);
        ("present", field_or_null "present" status);
        ("generationStatus", field_or_null "generationStatus" status);
        ( "trustedForCurrentCompile",
          field_or_null "trustedForCurrentCompile" status );
        ("stale", field_or_null "stale" status);
        ("failurePhase", field_or_null "failurePhase" status);
      ]
  in
  let official_circuit_row circuit_index circuit =
    `Assoc
      [
        ( "circuit",
          `String
            (Option.value (assoc_string "circuit" circuit)
               ~default:"<unknown>") );
        ("artifactRoot", `String "direct-zkir/official/");
        ( "files",
          `List
            (List.map
               (official_file_row circuit_index circuit)
               official_file_specs) );
      ]
  in
  let official_circuits =
    assoc_list "circuits" official_direct_proof_artifacts
  in
  let external_lifecycle =
    field_or_null "externalProofToolLifecycle" official_direct_proof_artifacts
  in
  `Assoc
    [
      ("format", `String "cabol-midnight-proof-file-discovery");
      ("version", `Int 1);
      ("target", `String "MIDNIGHT-ZKIR-V1");
      ("backendMode", `String (backend_mode_name backend_mode));
      ("manifest", `String "contract.midnight-artifacts.json");
      ("proofArtifactIndex", `String "contract.proof-artifacts.json");
      ("midnightAbi", `String midnight_abi_artifact_name);
      ("proofRunnerReplay", `String official_proof_runner_replay_artifact_name);
      ("proofArtifactsRequired", `Bool (proof_circuits <> []));
      ("proofCircuitCount", `Int (List.length proof_circuits));
      ("proofCircuits", string_list_json proof_circuits);
      ( "statusSources",
        `Assoc
          [
            ("managedCompactArtifacts", `String "proofArtifactStatus");
            ("officialDirectArtifacts", `String "officialDirectProofArtifacts");
            ( "officialDirectProofRunnerMachine",
              `String "officialDirectProofRunnerMachine" );
          ] );
      ( "managedCompactArtifacts",
        `Assoc
          [
            ("artifactRoot", `String "zkir/");
            ("keyRoot", `String "keys/");
            ("statusPath", `String "proofArtifactStatus");
            ( "requiredRoles",
              string_list_json
                [
                  "managed-text-zkir";
                  "managed-binary-zkir";
                  "managed-prover-key";
                  "managed-verifier-key";
                ] );
            ( "circuits",
              `List (List.mapi managed_circuit_row proof_circuits) );
          ] );
      ( "officialDirectArtifacts",
        `Assoc
          [
            ("artifactRoot", `String "direct-zkir/official/");
            ("statusPath", `String "officialDirectProofArtifacts");
            ( "lifecycleStatus",
              field_or_null "status" official_direct_proof_artifacts );
            ( "machineStatusPath",
              `String "officialDirectProofArtifacts.machineStatus" );
            ( "machineDiagnosticsPath",
              `String "officialDirectProofArtifacts.machineDiagnostics" );
            ( "machineDiagnosticCountPath",
              `String "officialDirectProofArtifacts.machineDiagnosticCount" );
            ( "staleArtifactsPresent",
              field_or_null "staleArtifactsPresent"
                official_direct_proof_artifacts );
            ( "staleArtifactCount",
              field_or_null "staleArtifactCount" official_direct_proof_artifacts
            );
            ( "staleArtifacts",
              field_or_null "staleArtifacts" official_direct_proof_artifacts );
            ( "generatedOfficialProofArtifacts",
              field_or_null "generatedOfficialProofArtifacts"
                official_direct_proof_artifacts );
            ( "promotedOfficialArtifacts",
              field_or_null "promotedOfficialArtifacts"
                official_direct_proof_artifacts );
            ( "trustedOfficialProofArtifacts",
              field_or_null "trustedOfficialProofArtifacts" external_lifecycle );
            ( "requiredRoles",
              string_list_json
                [
                  "official-text-zkir";
                  "official-binary-zkir";
                  "official-prover-key";
                  "official-verifier-key";
                  "official-zkir-source-map";
                ] );
            ( "circuits",
              `List (List.mapi official_circuit_row official_circuits) );
          ] );
      ( "officialDirectProofRunner",
        `Assoc
          [
            ( "replayArtifact",
              `String official_proof_runner_replay_artifact_name );
            ( "replayArtifactStatusPath",
              `String "officialDirectProofRunnerReplayArtifactStatus" );
            ( "machineSummaryPath",
              `String "officialDirectProofRunnerMachine" );
            ( "machineStatusPath",
              `String "officialDirectProofRunnerMachine.machineStatus" );
            ( "machineDiagnosticsPath",
              `String "officialDirectProofRunnerMachine.machineDiagnostics" );
            ( "machineDiagnosticCountPath",
              `String
                "officialDirectProofRunnerMachine.machineDiagnosticCount" );
          ] );
      ( "redactionPolicy",
        `String "public-artifact-metadata-only-no-private-payloads" );
    ]

let required_json_count values =
  values |> List.filter (fun row -> assoc_bool "required" row) |> List.length

let map_lookup_evidence_selected_key_compact evidence =
  match field_or_null "selectedKey" evidence with
  | `Assoc _ as selected_key -> assoc_string "compact" selected_key
  | _ -> None

let map_lookup_evidence_selected_value_boundary evidence =
  match field_or_null "selectedValueBoundary" evidence with
  | `Assoc _ as boundary -> Some boundary
  | _ -> None

let rec map_lookup_boundary_semantic_fingerprint boundary =
  let string_field name =
    match assoc_string name boundary with
    | Some value -> [ name ^ "=" ^ value ]
    | None -> []
  in
  let int_field name =
    match assoc name boundary with
    | Some (`Int value) -> [ name ^ "=" ^ string_of_int value ]
    | _ -> []
  in
  let bool_field name =
    match assoc name boundary with
    | Some (`Bool value) -> [ name ^ "=" ^ string_of_bool value ]
    | _ -> []
  in
  let base =
    string_field "boundaryKind" @ string_field "compactType"
    @ string_field "byteLengthPolicy" @ string_field "vectorElementType"
    @ string_field "vectorElementKind" @ int_field "exactByteLength"
    @ int_field "maxByteLength" @ int_field "occursCount"
    @ bool_field "required"
  in
  let map_fields =
    match field_or_null "mapBoundary" boundary with
    | `Assoc _ as map_boundary ->
        let component_fingerprint name =
          match assoc name map_boundary with
          | Some (`Assoc _ as component) ->
              [
                "map." ^ name ^ "={"
                ^ map_lookup_boundary_semantic_fingerprint component
                ^ "}";
              ]
          | _ -> []
        in
        component_fingerprint "key" @ component_fingerprint "value"
    | _ -> []
  in
  String.concat ";" (base @ map_fields)

let map_lookup_boundaries_semantically_match left right =
  String.equal
    (map_lookup_boundary_semantic_fingerprint left)
    (map_lookup_boundary_semantic_fingerprint right)

type map_lookup_contract_expected_value =
  | Expected_string of string
  | Expected_bool of bool
  | Expected_int_list of int list

let map_lookup_contract_value_matches expected actual =
  match (expected, actual) with
  | Expected_string expected, `String actual -> String.equal actual expected
  | Expected_bool expected, `Bool actual -> Bool.equal actual expected
  | Expected_int_list expected, `List actual ->
      let actual_ints =
        actual
        |> List.filter_map (function `Int value -> Some value | _ -> None)
      in
      List.length actual_ints = List.length actual && actual_ints = expected
  | _ -> false

let map_lookup_contract_fields_match expected_fields contract =
  expected_fields
  |> List.for_all (fun (field, expected) ->
         match assoc field contract with
         | Some actual -> map_lookup_contract_value_matches expected actual
         | None -> false)

let map_lookup_contract_object field expected_fields evidence =
  match field_or_null field evidence with
  | `Assoc _ as contract
    when map_lookup_contract_fields_match expected_fields contract ->
      Some contract
  | _ -> None

let map_lookup_contract_validation_failures ~fail ~field ~expected_fields
    ~missing_code ~malformed_code evidence =
  match field_or_null field evidence with
  | `Assoc _ as contract ->
      if map_lookup_contract_fields_match expected_fields contract then []
      else [ fail malformed_code ]
  | _ -> [ fail missing_code ]

let map_lookup_snapshot_commitment_expected_fields =
  [
    ("inputKind", Expected_string "map-snapshot-commitment");
    ("source", Expected_string "replay-adapter-map-snapshot-commitment");
    ("bindingKind", Expected_string "map-lookup-snapshot-commitment-proof-input");
    ("compactType", Expected_string "Bytes<32>");
    ("fieldByteWidths", Expected_int_list [ 1; 31 ]);
    ( "digestAlgorithm",
      Expected_string "sha256-adapter-map-snapshot-commitment-v1" );
    ("visibility", Expected_string "public-proof-input");
    ("payloadRedacted", Expected_bool true);
  ]

let map_lookup_selected_entry_commitment_expected_fields =
  [
    ("inputKind", Expected_string "map-selected-entry-commitment");
    ("source", Expected_string "selected-key-value-proof-inputs");
    ( "bindingKind",
      Expected_string "map-lookup-selected-entry-commitment-proof-input" );
    ("compactType", Expected_string "Bytes<32>");
    ("fieldByteWidths", Expected_int_list [ 1; 31 ]);
    ("digestAlgorithm", Expected_string "persistent-hash-selected-key-value-v1");
    ("visibility", Expected_string "public-proof-input");
    ("payloadRedacted", Expected_bool true);
  ]

let map_lookup_membership_proof_expected_fields =
  [
    ("inputKind", Expected_string "map-membership-proof");
    ("source", Expected_string "official-zkir-map-membership-proof");
    ("bindingKind", Expected_string "map-lookup-membership-proof");
    ( "rootBindingKind",
      Expected_string "map-lookup-snapshot-commitment-proof-input" );
    ( "selectedEntryBindingKind",
      Expected_string "map-lookup-selected-entry-commitment-proof-input" );
    ("visibility", Expected_string "proof-witness");
    ("payloadRedacted", Expected_bool true);
    ( "materializationStatus",
      Expected_string
        "adapter-derived-membership-proof-witness-awaiting-replay" );
  ]

let map_lookup_selected_value_membership_expected_fields =
  [
    ("inputKind", Expected_string "map-selected-value-membership-binding");
    ( "source",
      Expected_string "selected-value-entry-and-membership-proof-inputs" );
    ("bindingKind", Expected_string "map-lookup-selected-value-membership-binding");
    ( "selectedValueBindingKind",
      Expected_string "map-lookup-selected-value-proof-input" );
    ( "selectedEntryBindingKind",
      Expected_string "map-lookup-selected-entry-commitment-proof-input" );
    ( "membershipProofBindingKind",
      Expected_string "map-lookup-membership-proof" );
    ("compactType", Expected_string "Bytes<32>");
    ("fieldByteWidths", Expected_int_list [ 1; 31 ]);
    ("visibility", Expected_string "proof-witness");
    ("payloadRedacted", Expected_bool true);
    ( "materializationStatus",
      Expected_string
        "adapter-derived-selected-value-membership-binding-witness-awaiting-replay"
    );
    ("status", Expected_string "blocked-map-membership-proof-not-lowered");
    ( "failureCode",
      Expected_string
        "official-irsource-map-lookup-selected-value-membership-binding-constraints-not-lowered"
    );
  ]

let map_lookup_selected_entry_commitment_contract evidence =
  map_lookup_contract_object "selectedEntryCommitment"
    map_lookup_selected_entry_commitment_expected_fields evidence

let map_lookup_membership_proof_contract evidence =
  map_lookup_contract_object "membershipProof"
    map_lookup_membership_proof_expected_fields evidence

let map_lookup_selected_value_membership_binding_contract evidence =
  map_lookup_contract_object "selectedValueMembershipBinding"
    map_lookup_selected_value_membership_expected_fields evidence

let map_lookup_snapshot_commitment_contract evidence =
  map_lookup_contract_object "mapSnapshotCommitment"
    map_lookup_snapshot_commitment_expected_fields evidence

let derived_map_lookup_snapshot_proof_input_row ~snapshot_commitment
    ~map_name ~commitment_digest ~commitment_algorithm ~entry_count
    ~status =
  `Assoc
    [
      ("section", `String "derivedProofInputs");
      ("failurePhase", `String "input-adapter");
      ("sourceSection", `String "mapLookupEvidence");
      ("derivationKind", `String "map-lookup-snapshot-commitment");
      ("inputKind", field_or_null "inputKind" snapshot_commitment);
      ("mapName", `String map_name);
      ("bindingKind", field_or_null "bindingKind" snapshot_commitment);
      ("compactType", field_or_null "compactType" snapshot_commitment);
      ("fieldByteWidths", field_or_null "fieldByteWidths" snapshot_commitment);
      ("visibility", field_or_null "visibility" snapshot_commitment);
      ("replaySupplied", `Bool false);
      ("adapterDerived", `Bool true);
      ("proofRequired", `Bool true);
      ("mapSnapshotCommitmentDigest", option_string_json commitment_digest);
      ( "mapSnapshotCommitmentDigestAlgorithm",
        option_string_json commitment_algorithm );
      ("mapSnapshotEntryCount", option_int_json entry_count);
      ( "mapSnapshotCommitmentProofInputDigestAlgorithm",
        field_or_null "digestAlgorithm" snapshot_commitment );
      ("derivedProofInputStatus", `String status);
      ("payloadRedacted", `Bool true);
    ]

let derived_map_lookup_selected_entry_proof_input_row
    ~selected_entry_commitment ~map_name ~selected_key_compact
    ~material_digest ~material_digest_algorithm ~status =
  `Assoc
    [
      ("section", `String "derivedProofInputs");
      ("failurePhase", `String "input-adapter");
      ("sourceSection", `String "mapLookupEvidence");
      ( "derivationKind",
        `String "map-lookup-selected-entry-commitment" );
      ("inputKind", field_or_null "inputKind" selected_entry_commitment);
      ("mapName", `String map_name);
      ("selectedKeyCompact", option_string_json selected_key_compact);
      ( "bindingKind",
        field_or_null "bindingKind" selected_entry_commitment );
      ("compactType", field_or_null "compactType" selected_entry_commitment);
      ( "fieldByteWidths",
        field_or_null "fieldByteWidths" selected_entry_commitment );
      ("visibility", field_or_null "visibility" selected_entry_commitment);
      ("replaySupplied", `Bool false);
      ("adapterDerived", `Bool true);
      ("proofRequired", `Bool true);
      ( "selectedEntryCommitmentMaterialDigest",
        option_string_json material_digest );
      ( "selectedEntryCommitmentMaterialDigestAlgorithm",
        option_string_json material_digest_algorithm );
      ( "selectedEntryCommitmentProofInputDigestAlgorithm",
        field_or_null "digestAlgorithm" selected_entry_commitment );
      ("derivedProofInputStatus", `String status);
      ("payloadRedacted", `Bool true);
    ]

let derived_map_lookup_selected_value_proof_input_row
    ~selected_value_membership_binding ~selected_value_boundary ~map_name
    ~selected_key_compact ~selected_value_digest
    ~selected_value_digest_algorithm ~status =
  let compact_type = assoc_string "compactType" selected_value_boundary in
  `Assoc
    [
      ("section", `String "derivedProofInputs");
      ("failurePhase", `String "input-adapter");
      ("sourceSection", `String "mapLookupEvidence");
      ("derivationKind", `String "map-lookup-selected-value");
      ("inputKind", `String "map-selected-value");
      ("mapName", `String map_name);
      ("selectedKeyCompact", option_string_json selected_key_compact);
      ( "bindingKind",
        field_or_null "selectedValueBindingKind"
          selected_value_membership_binding );
      ("compactType", option_string_json compact_type);
      ( "fieldByteWidths",
        match compact_type with
        | Some compact_type -> proof_field_byte_widths_json compact_type
        | None -> `Null );
      ("boundaryKind", field_or_null "boundaryKind" selected_value_boundary);
      ("visibility", `String "public-proof-input");
      ("replaySupplied", `Bool false);
      ("adapterDerived", `Bool true);
      ("proofRequired", `Bool true);
      ("selectedValueDigestPresent", `Bool (Option.is_some selected_value_digest));
      ("selectedValueDigest", `Null);
      ( "selectedValueDigestAlgorithm",
        option_string_json selected_value_digest_algorithm );
      ( "selectedValueDigestRedacted",
        `Bool (Option.is_some selected_value_digest) );
      ("derivedProofInputStatus", `String status);
      ("payloadRedacted", `Bool true);
    ]

let derived_map_lookup_membership_proof_input_row ~membership_proof ~map_name
    ~selected_key_compact ~snapshot_commitment_bound
    ~selected_entry_commitment_bound ~status =
  `Assoc
    [
      ("section", `String "derivedProofInputs");
      ("failurePhase", `String "input-adapter");
      ("sourceSection", `String "mapLookupEvidence");
      ("derivationKind", `String "map-lookup-membership-proof");
      ("inputKind", field_or_null "inputKind" membership_proof);
      ("mapName", `String map_name);
      ("selectedKeyCompact", option_string_json selected_key_compact);
      ("bindingKind", field_or_null "bindingKind" membership_proof);
      ("rootBindingKind", field_or_null "rootBindingKind" membership_proof);
      ( "selectedEntryBindingKind",
        field_or_null "selectedEntryBindingKind" membership_proof );
      ("visibility", field_or_null "visibility" membership_proof);
      ("replaySupplied", `Bool false);
      ("adapterDerived", `Bool true);
      ("proofRequired", `Bool true);
      ("snapshotCommitmentBound", `Bool snapshot_commitment_bound);
      ( "selectedEntryCommitmentBound",
        `Bool selected_entry_commitment_bound );
      ("derivedProofInputStatus", `String status);
      ("payloadRedacted", `Bool true);
    ]

let derived_map_lookup_selected_value_membership_binding_input_row
    ~selected_value_membership_binding ~map_name ~selected_key_compact
    ~selected_value_proof_input_bound ~selected_entry_commitment_bound
    ~membership_proof_input_bound ~status =
  `Assoc
    [
      ("section", `String "derivedProofInputs");
      ("failurePhase", `String "input-adapter");
      ("sourceSection", `String "mapLookupEvidence");
      ( "derivationKind",
        `String "map-lookup-selected-value-membership-binding" );
      ("inputKind", field_or_null "inputKind" selected_value_membership_binding);
      ("mapName", `String map_name);
      ("selectedKeyCompact", option_string_json selected_key_compact);
      ("bindingKind", field_or_null "bindingKind" selected_value_membership_binding);
      ( "selectedValueBindingKind",
        field_or_null "selectedValueBindingKind"
          selected_value_membership_binding );
      ( "selectedEntryBindingKind",
        field_or_null "selectedEntryBindingKind"
          selected_value_membership_binding );
      ( "membershipProofBindingKind",
        field_or_null "membershipProofBindingKind"
          selected_value_membership_binding );
      ("compactType", field_or_null "compactType" selected_value_membership_binding);
      ( "fieldByteWidths",
        field_or_null "fieldByteWidths" selected_value_membership_binding );
      ("visibility", field_or_null "visibility" selected_value_membership_binding);
      ("replaySupplied", `Bool false);
      ("adapterDerived", `Bool true);
      ("proofRequired", `Bool true);
      ("selectedValueProofInputBound", `Bool selected_value_proof_input_bound);
      ( "selectedEntryCommitmentBound",
        `Bool selected_entry_commitment_bound );
      ("membershipProofInputBound", `Bool membership_proof_input_bound);
      ("derivedProofInputStatus", `String status);
      ("payloadRedacted", `Bool true);
    ]

let expected_map_lookup_derived_proof_inputs map_lookup_evidence =
  map_lookup_evidence
  |> List.concat_map (fun evidence ->
         let map_name =
           Option.value (assoc_string "mapName" evidence)
             ~default:"<unnamed-map>"
         in
         let snapshot_rows =
           match map_lookup_snapshot_commitment_contract evidence with
           | None -> []
           | Some snapshot_commitment ->
               [
                 derived_map_lookup_snapshot_proof_input_row
                   ~snapshot_commitment ~map_name ~commitment_digest:None
                   ~commitment_algorithm:None ~entry_count:None
                   ~status:
                     "adapter-derived-proof-input-awaiting-replay";
               ]
         in
         let selected_entry_rows =
           match map_lookup_selected_entry_commitment_contract evidence with
           | None -> []
           | Some selected_entry_commitment ->
               [
                 derived_map_lookup_selected_entry_proof_input_row
                   ~selected_entry_commitment ~map_name
                   ~selected_key_compact:
                     (map_lookup_evidence_selected_key_compact evidence)
                   ~material_digest:None ~material_digest_algorithm:None
                   ~status:
                     "adapter-derived-proof-input-awaiting-replay";
               ]
         in
         let selected_value_rows =
           match
             ( map_lookup_selected_value_membership_binding_contract evidence,
               map_lookup_evidence_selected_value_boundary evidence )
           with
           | Some selected_value_membership_binding, Some selected_value_boundary
             ->
               [
                 derived_map_lookup_selected_value_proof_input_row
                   ~selected_value_membership_binding ~selected_value_boundary
                   ~map_name
                   ~selected_key_compact:
                     (map_lookup_evidence_selected_key_compact evidence)
                   ~selected_value_digest:None
                   ~selected_value_digest_algorithm:
                     (Some semantic_value_digest_algorithm)
                   ~status:
                     "adapter-derived-proof-input-awaiting-replay";
               ]
           | _ -> []
         in
         let membership_rows =
           match map_lookup_membership_proof_contract evidence with
           | None -> []
           | Some membership_proof ->
               [
                 derived_map_lookup_membership_proof_input_row
                   ~membership_proof ~map_name
                   ~selected_key_compact:
                     (map_lookup_evidence_selected_key_compact evidence)
                   ~snapshot_commitment_bound:false
                   ~selected_entry_commitment_bound:false
                   ~status:
                     "adapter-derived-proof-input-awaiting-replay";
               ]
         in
         let selected_value_membership_binding_rows =
           match map_lookup_selected_value_membership_binding_contract evidence with
           | None -> []
           | Some selected_value_membership_binding ->
               [
                 derived_map_lookup_selected_value_membership_binding_input_row
                   ~selected_value_membership_binding ~map_name
                   ~selected_key_compact:
                     (map_lookup_evidence_selected_key_compact evidence)
                   ~selected_value_proof_input_bound:false
                   ~selected_entry_commitment_bound:false
                   ~membership_proof_input_bound:false
                   ~status:
                     "adapter-derived-proof-input-awaiting-replay";
               ]
         in
         snapshot_rows @ selected_entry_rows @ membership_rows
         @ selected_value_rows @ selected_value_membership_binding_rows)

let official_proof_runner_input_contract_json midnight_abi =
  let input_adapter = field_or_null "inputAdapterContract" midnight_abi in
  let circuits = assoc_list "circuits" input_adapter in
  let circuit_rows =
    circuits
    |> List.map (fun row ->
           let entry_arguments = assoc_list "entryArguments" row in
           let ledger_snapshots = assoc_list "ledgerSnapshots" row in
           let map_lookup_evidence = assoc_list "mapLookupEvidence" row in
           let derived_proof_inputs =
             expected_map_lookup_derived_proof_inputs map_lookup_evidence
           in
           let witness_returns = assoc_list "witnessReturns" row in
           let map_lookup_fields =
             if map_lookup_evidence = [] then []
             else
               [
                 ("mapLookupEvidence", `List map_lookup_evidence);
                 ( "mapLookupEvidenceCount",
                   `Int (List.length map_lookup_evidence) );
               ]
           in
           let derived_proof_input_fields =
             if derived_proof_inputs = [] then []
             else
               [
                 ("derivedProofInputs", `List derived_proof_inputs);
                 ( "derivedProofInputCount",
                   `Int (List.length derived_proof_inputs) );
                 ( "adapterDerivedProofInputCount",
                   `Int (List.length derived_proof_inputs) );
               ]
           in
           `Assoc
             ([
                ("compactName", field_or_null "compactName" row);
                ("proofSurface", field_or_null "proofSurface" row);
                ("proofRequired", field_or_null "proofRequired" row);
                ("entryArguments", `List entry_arguments);
                ("ledgerSnapshots", `List ledger_snapshots);
              ]
             @ map_lookup_fields
             @ derived_proof_input_fields
             @ [
                 ("witnessReturns", `List witness_returns);
                 ("entryArgumentCount", `Int (List.length entry_arguments));
                 ("ledgerSnapshotCount", `Int (List.length ledger_snapshots));
                 ("witnessReturnCount", `Int (List.length witness_returns));
                 ( "requiredWitnessReturnCount",
                   `Int (required_json_count witness_returns) );
               ]))
  in
  let sum_field name =
    circuit_rows
    |> List.fold_left
         (fun acc row ->
           match field_or_null name row with `Int value -> acc + value | _ -> acc)
         0
  in
  let entry_argument_count = sum_field "entryArgumentCount" in
  let ledger_snapshot_count = sum_field "ledgerSnapshotCount" in
  let witness_return_count = sum_field "requiredWitnessReturnCount" in
  let derived_proof_input_count = sum_field "derivedProofInputCount" in
  let required_replay_input_count =
    entry_argument_count + ledger_snapshot_count + witness_return_count
  in
  ( required_replay_input_count,
    `Assoc
      [
        ("format", `String "cabol-official-proof-runner-input-contract");
        ("version", `Int 1);
        ("target", `String "MIDNIGHT-ZKIR-V1");
        ("inputAdapterArtifact", `String midnight_abi_artifact_name);
        ("inputAdapterContract", input_adapter);
        ("circuitCount", `Int (List.length circuit_rows));
        ("circuits", `List circuit_rows);
        ("entryArgumentCount", `Int entry_argument_count);
        ("ledgerSnapshotCount", `Int ledger_snapshot_count);
        ("derivedProofInputCount", `Int derived_proof_input_count);
        ("adapterDerivedProofInputCount", `Int derived_proof_input_count);
        ("requiredWitnessReturnCount", `Int witness_return_count);
        ("requiredReplayInputCount", `Int required_replay_input_count);
        ("inputValueStatus", `String "not-supplied-by-compile");
      ] )

let duplicate_compact_names rows =
  let counts = Hashtbl.create 16 in
  rows
  |> List.iter (fun row ->
         match assoc_string "compactName" row with
         | None -> ()
         | Some name ->
             let count =
               Option.value (Hashtbl.find_opt counts name) ~default:0
             in
             Hashtbl.replace counts name (count + 1));
  Hashtbl.fold
    (fun name count acc -> if count > 1 then name :: acc else acc)
    counts []
  |> List.sort String.compare

let map_ledger_write_events rows =
  rows
  |> List.filter (fun row ->
         match assoc_string "writeKind" row with
         | Some "map-insert" -> true
         | _ -> false)

let json_non_null = function `Null -> false | _ -> true

let ledger_write_output_is_map row =
  match assoc_string "boundaryKind" row with
  | Some "map" -> true
  | _ -> field_or_null "mapBoundary" row |> json_non_null

let scalar_ledger_write_outputs rows =
  rows |> List.filter (fun row -> not (ledger_write_output_is_map row))

let scalar_ledger_write_events rows =
  rows
  |> List.filter (fun row ->
         match assoc_string "writeKind" row with
         | Some "map-insert" -> false
         | _ -> true)

let path_sensitive_ledger_write_events rows =
  rows
  |> scalar_ledger_write_events
  |> List.filter (fun row ->
         match json_bool_opt "pathSensitiveWrite" row with
         | Some true -> true
         | Some false | None -> false)

let ledger_write_event_target_name row =
  match assoc_string "compactName" row with
  | Some value -> value
  | None -> (
      match assoc_string "mapName" row with
      | Some value -> value
      | None -> (
          match assoc_string "writeEventId" row with
          | Some value -> value
          | None -> "unknown"))

let ledger_write_path_step row =
  match assoc_list "ledgerWritePath" row with [ step ] -> Some step | _ -> None

let ledger_write_path_step_string field step =
  assoc_string field step

let assoc_int_opt name json =
  match assoc name json with Some (`Int value) -> Some value | _ -> None

let ledger_write_path_step_int field step =
  assoc_int_opt field step

let ledger_write_path_step_location_key step =
  match assoc "location" step with
  | Some (`Assoc _ as loc) -> (
      match
        ( assoc_int_opt "line_start" loc,
          assoc_int_opt "col_start" loc,
          assoc_int_opt "line_end" loc,
          assoc_int_opt "col_end" loc )
      with
      | Some line_start, Some col_start, Some line_end, Some col_end ->
          Some
            (Printf.sprintf "%d:%d:%d:%d" line_start col_start line_end col_end)
      | _ -> None)
  | _ -> None

let ledger_write_path_step_condition_key step =
  match assoc "condition" step with
  | Some condition -> assoc_string "compact" condition
  | None -> None

let ledger_write_path_step_branch_key step =
  match
    ( ledger_write_path_step_string "branchKind" step,
      ledger_write_path_step_location_key step,
      ledger_write_path_step_condition_key step )
  with
  | Some branch_kind, Some loc_key, Some condition_key ->
      Some (branch_kind ^ ":" ^ loc_key ^ ":" ^ condition_key)
  | _ -> None

let ledger_write_event_disclosed row =
  match json_bool_opt "disclosure" row with Some true -> true | _ -> false

let ledger_write_event_native_scalar_field_boundary boundary =
  match
    ( assoc_string "compactType" boundary,
      assoc_string "fieldPayloadKind" boundary,
      assoc_string "fieldRangePolicy" boundary )
  with
  | Some "Field", Some payload_kind, Some range_policy ->
      String.equal payload_kind Field_policy.scalar_payload_kind
      && String.equal range_policy Field_policy.range_policy
  | _ -> false

let ledger_write_event_selectable_branch_boundary row =
  match assoc "boundary" row with
  | Some (`Assoc _ as boundary) -> (
      match assoc_string "boundaryKind" boundary with
      | Some ("uint" | "boolean" | "bytes") -> true
      | Some "field" -> ledger_write_event_native_scalar_field_boundary boundary
      | _ -> false)
  | _ -> false

type branch_ledger_write_event = {
  branch_ledger_write_event_id : string option;
  branch_ledger_write_target : string;
  branch_ledger_write_key : string;
  branch_ledger_write_arm : string;
  branch_ledger_write_arm_ordinal : int;
  branch_ledger_write_arm_statement_count : int;
}

let branch_ledger_write_event_of_row row =
  if
    ledger_write_event_disclosed row
    && ledger_write_event_selectable_branch_boundary row
  then
    match ledger_write_path_step row with
    | Some step -> (
        match
          ( ledger_write_path_step_branch_key step,
            ledger_write_path_step_string "branchArm" step,
            ledger_write_path_step_int "branchArmOrdinal" step,
            ledger_write_path_step_int "branchArmStatementCount" step )
        with
        | Some branch_key, Some arm, Some arm_ordinal, Some statement_count ->
            Some
              {
                branch_ledger_write_event_id =
                  assoc_string "writeEventId" row;
                branch_ledger_write_target = ledger_write_event_target_name row;
                branch_ledger_write_key = branch_key;
                branch_ledger_write_arm = arm;
                branch_ledger_write_arm_ordinal = arm_ordinal;
                branch_ledger_write_arm_statement_count = statement_count;
              }
        | _ -> None)
    | None -> None
  else None

let branch_ledger_write_event_groups rows =
  let groups = Hashtbl.create 16 in
  rows
  |> List.iter (fun row ->
         match branch_ledger_write_event_of_row row with
         | None -> ()
         | Some event ->
             let current =
               Option.value
                 (Hashtbl.find_opt groups event.branch_ledger_write_key)
                 ~default:[]
             in
             Hashtbl.replace groups event.branch_ledger_write_key
               (event :: current));
  Hashtbl.fold
    (fun branch_key rows acc -> (branch_key, List.rev rows) :: acc)
    groups []

let string_list_has_duplicates values =
  let sorted = List.sort String.compare values in
  let rec loop = function
    | first :: second :: _ when String.equal first second -> true
    | _ :: rest -> loop rest
    | [] -> false
  in
  loop sorted

let branch_arm_target_set events =
  events
  |> List.map (fun event -> event.branch_ledger_write_target)
  |> List.sort String.compare

let branch_arm_is_exhaustive_write_set events =
  match events with
  | [] -> false
  | _ :: _ ->
      let event_count = List.length events in
      List.for_all
        (fun event ->
          event.branch_ledger_write_arm_statement_count = event_count)
        events
      && not (string_list_has_duplicates (branch_arm_target_set events))

let selected_branch_ledger_write_targets_for_group events =
  let then_events =
    events
    |> List.filter (fun event ->
           String.equal event.branch_ledger_write_arm "then"
           && event.branch_ledger_write_arm_ordinal = 1)
  in
  let else_events =
    events
    |> List.filter (fun event ->
           String.equal event.branch_ledger_write_arm "else"
           && event.branch_ledger_write_arm_ordinal = 2)
  in
  let all_arm_event_count = List.length then_events + List.length else_events in
  let then_targets = branch_arm_target_set then_events in
  let else_targets = branch_arm_target_set else_events in
  if
    List.length events = all_arm_event_count
    && branch_arm_is_exhaustive_write_set then_events
    && branch_arm_is_exhaustive_write_set else_events
    && then_targets = else_targets
  then then_targets
  else []

let selected_branch_ledger_write_events_for_group events =
  match selected_branch_ledger_write_targets_for_group events with
  | [] -> []
  | _ :: _ -> events

let branch_ledger_write_event_identity event =
  match event.branch_ledger_write_event_id with
  | Some event_id -> "write-event-id:" ^ event_id
  | None ->
      String.concat ":"
        [
          "branch-write";
          event.branch_ledger_write_key;
          event.branch_ledger_write_arm;
          string_of_int event.branch_ledger_write_arm_ordinal;
          event.branch_ledger_write_target;
        ]

let selected_branch_ledger_write_event_identities rows =
  rows
  |> path_sensitive_ledger_write_events
  |> branch_ledger_write_event_groups
  |> List.concat_map (fun (_, events) ->
         selected_branch_ledger_write_events_for_group events)
  |> List.map branch_ledger_write_event_identity
  |> List.sort_uniq String.compare

let selected_branch_ledger_write_logical_targets rows =
  rows
  |> path_sensitive_ledger_write_events
  |> branch_ledger_write_event_groups
  |> List.concat_map (fun (_, events) ->
         selected_branch_ledger_write_targets_for_group events)

let ledger_write_row_selected_branch_event selected_identities row =
  match branch_ledger_write_event_of_row row with
  | None -> false
  | Some event ->
      List.exists
        (String.equal (branch_ledger_write_event_identity event))
        selected_identities

let scalar_ledger_write_event_groups rows =
  let groups = Hashtbl.create 16 in
  rows
  |> scalar_ledger_write_events
  |> List.iter (fun row ->
         let name = ledger_write_event_target_name row in
         let current = Option.value (Hashtbl.find_opt groups name) ~default:[] in
         Hashtbl.replace groups name (row :: current));
  Hashtbl.fold (fun name rows acc -> (name, List.rev rows) :: acc) groups []

let selected_branch_ledger_write_targets rows =
  selected_branch_ledger_write_logical_targets rows
  |> List.sort_uniq String.compare

let duplicate_scalar_ledger_write_targets rows =
  let selected_event_identities =
    selected_branch_ledger_write_event_identities rows
  in
  let selected_logical_targets =
    selected_branch_ledger_write_logical_targets rows
  in
  let nonselected_event_targets =
    rows
    |> scalar_ledger_write_events
    |> List.filter_map (fun row ->
           if
             ledger_write_row_selected_branch_event selected_event_identities
               row
           then None
           else Some (ledger_write_event_target_name row))
  in
  duplicate_strings (selected_logical_targets @ nonselected_event_targets)
  |> List.sort String.compare

let path_sensitive_ledger_write_targets rows =
  let selected_event_identities =
    selected_branch_ledger_write_event_identities rows
  in
  rows
  |> path_sensitive_ledger_write_events
  |> List.filter_map (fun row ->
         if
           ledger_write_row_selected_branch_event selected_event_identities row
         then None
         else Some (ledger_write_event_target_name row))
  |> List.sort_uniq String.compare

let ledger_write_path_selection_policy =
  "select-exhaustive-same-target-set-if-else-ledger-write-v1"

let ledger_write_path_policy = "block-path-sensitive-ledger-writes-v1"

let ledger_write_path_policy_phase = "proof-output-contract"

let ledger_write_path_policy_status =
  "blocked-branch-path-runtime-semantics-not-lowered"

let ledger_write_path_failure_code =
  "official-proof-runner-output-path-sensitive-expected-ledger-write"

let map_ledger_write_duplicate_key_policy =
  "reject-duplicate-normalized-map-output-keys-v1"

let map_ledger_write_duplicate_key_policy_phase = "proof-output"

let map_ledger_write_duplicate_key_policy_status =
  "proof-output-rejects-duplicate-normalized-map-keys-before-verifier"

let map_ledger_write_duplicate_key_failure_code =
  "official-proof-runner-output-duplicate-map-key"

let map_ledger_write_unfingerprintable_key_failure_code =
  "official-proof-runner-output-map-key-unfingerprintable"

let map_ledger_write_promoted_insert_status = "promoted-map-output-insert-v1"

let map_ledger_write_output_policy_promoted =
  "accept-structured-map-insert-outputs-v1"

let map_ledger_write_output_policy_blocked =
  "structured-event-contract-blocked-before-map-output-promotion"

let map_ledger_write_row_promoted row =
  match assoc_string "mapOutputSemanticsStatus" row with
  | Some status -> String.equal status map_ledger_write_promoted_insert_status
  | None -> false

let map_ledger_write_output_policy_for_rows rows =
  if rows <> [] && List.for_all map_ledger_write_row_promoted rows then
    map_ledger_write_output_policy_promoted
  else map_ledger_write_output_policy_blocked

let official_proof_runner_output_contract_json midnight_abi =
  let proof_plan = field_or_null "proofPlan" midnight_abi in
  let circuits = assoc_list "circuits" proof_plan in
  let circuit_rows =
    circuits
    |> List.map (fun row ->
           let local_outputs = field_or_null "localProofOutputs" row in
           let legacy_ledger_writes = assoc_list "ledgerWrites" local_outputs in
           let ledger_writes = scalar_ledger_write_outputs legacy_ledger_writes in
           let ledger_write_events =
             assoc_list "ledgerWriteEvents" local_outputs
           in
           let map_ledger_writes =
             match assoc "mapLedgerWrites" local_outputs with
             | Some (`List rows) -> rows
             | _ -> map_ledger_write_events ledger_write_events
           in
           let duplicate_ledger_write_targets =
             duplicate_scalar_ledger_write_targets ledger_write_events
           in
           let selected_branch_ledger_write_targets =
             selected_branch_ledger_write_targets ledger_write_events
           in
           let path_sensitive_ledger_write_targets =
             path_sensitive_ledger_write_targets ledger_write_events
           in
           let return_value = field_or_null "returnValue" local_outputs in
           let return_value_present =
             match json_bool_opt "present" return_value with
             | Some value -> value
             | None -> false
           in
           let return_output_count = if return_value_present then 1 else 0 in
           let ledger_write_output_count = List.length ledger_writes in
           let map_ledger_write_output_count = List.length map_ledger_writes in
           let map_ledger_write_output_policy =
             map_ledger_write_output_policy_for_rows map_ledger_writes
           in
           `Assoc
             [
               ("compactName", field_or_null "compactName" row);
               ("proofSurface", field_or_null "proofSurface" row);
               ("proofRequired", field_or_null "proofRequired" row);
               ("ledgerWrites", `List ledger_writes);
               ("legacyLedgerWrites", `List legacy_ledger_writes);
               ("ledgerWriteEvents", `List ledger_write_events);
               ("mapLedgerWrites", `List map_ledger_writes);
               ( "mapLedgerWriteOutputCount",
                 `Int map_ledger_write_output_count );
               ( "mapLedgerWriteOutputPolicy",
                 `String map_ledger_write_output_policy );
               ( "mapLedgerWriteDuplicateKeyPolicy",
                 `String map_ledger_write_duplicate_key_policy );
               ( "mapLedgerWriteDuplicateKeyPolicyPhase",
                 `String map_ledger_write_duplicate_key_policy_phase );
               ( "mapLedgerWriteDuplicateKeyPolicyStatus",
                 `String map_ledger_write_duplicate_key_policy_status );
               ( "mapLedgerWriteDuplicateKeyFailureCode",
                 `String map_ledger_write_duplicate_key_failure_code );
               ( "mapLedgerWriteUnfingerprintableKeyFailureCode",
                 `String map_ledger_write_unfingerprintable_key_failure_code );
               ( "duplicateLedgerWritePolicy",
                 `String "reject-repeated-targets-v1" );
               ( "duplicateLedgerWriteTargets",
                 string_list_json duplicate_ledger_write_targets );
               ( "duplicateLedgerWriteTargetCount",
                 `Int (List.length duplicate_ledger_write_targets) );
               ("ledgerWritePathPolicy", `String ledger_write_path_policy);
               ( "ledgerWritePathPolicyPhase",
                 `String ledger_write_path_policy_phase );
               ( "ledgerWritePathPolicyStatus",
                 `String ledger_write_path_policy_status );
               ( "ledgerWritePathFailureCode",
                 `String ledger_write_path_failure_code );
               ( "ledgerWritePathSelectionPolicy",
                 `String ledger_write_path_selection_policy );
               ( "selectedBranchLedgerWriteTargets",
                 string_list_json selected_branch_ledger_write_targets );
               ( "selectedBranchLedgerWriteTargetCount",
                 `Int (List.length selected_branch_ledger_write_targets) );
               ( "pathSensitiveLedgerWriteTargets",
                 string_list_json path_sensitive_ledger_write_targets );
               ( "pathSensitiveLedgerWriteTargetCount",
                 `Int (List.length path_sensitive_ledger_write_targets) );
               ("returnValue", return_value);
               ("ledgerWriteOutputCount", `Int ledger_write_output_count);
               ("ledgerWriteEventCount", `Int (List.length ledger_write_events));
               ("returnValuePresent", `Bool return_value_present);
               ("returnOutputCount", `Int return_output_count);
               ( "requiredProofOutputCount",
                 `Int
                   (ledger_write_output_count + map_ledger_write_output_count
                  + return_output_count) );
             ])
  in
  let sum_field name =
    circuit_rows
    |> List.fold_left
         (fun acc row ->
           match field_or_null name row with `Int value -> acc + value | _ -> acc)
         0
  in
  let ledger_write_output_count = sum_field "ledgerWriteOutputCount" in
  let map_ledger_write_output_count = sum_field "mapLedgerWriteOutputCount" in
  let map_ledger_write_output_policy =
    circuit_rows
    |> List.concat_map (fun row -> assoc_list "mapLedgerWrites" row)
    |> map_ledger_write_output_policy_for_rows
  in
  let duplicate_ledger_write_target_count =
    sum_field "duplicateLedgerWriteTargetCount"
  in
  let path_sensitive_ledger_write_target_count =
    sum_field "pathSensitiveLedgerWriteTargetCount"
  in
  let selected_branch_ledger_write_target_count =
    sum_field "selectedBranchLedgerWriteTargetCount"
  in
  let return_output_count = sum_field "returnOutputCount" in
  let required_proof_output_count =
    ledger_write_output_count + map_ledger_write_output_count
    + return_output_count
  in
  ( required_proof_output_count,
    ledger_write_output_count,
    map_ledger_write_output_count,
    return_output_count,
    `Assoc
      [
        ("format", `String "cabol-official-proof-runner-output-contract");
        ("version", `Int 1);
        ("target", `String "MIDNIGHT-ZKIR-V1");
        ("proofPlanArtifact", `String midnight_abi_artifact_name);
        ("proofPlan", proof_plan);
        ("circuitCount", `Int (List.length circuit_rows));
        ("circuits", `List circuit_rows);
        ("ledgerWriteOutputCount", `Int ledger_write_output_count);
        ("mapLedgerWriteOutputCount", `Int map_ledger_write_output_count);
        ( "mapLedgerWriteOutputPolicy",
          `String map_ledger_write_output_policy );
        ( "mapLedgerWriteDuplicateKeyPolicy",
          `String map_ledger_write_duplicate_key_policy );
        ( "mapLedgerWriteDuplicateKeyPolicyPhase",
          `String map_ledger_write_duplicate_key_policy_phase );
        ( "mapLedgerWriteDuplicateKeyPolicyStatus",
          `String map_ledger_write_duplicate_key_policy_status );
        ( "mapLedgerWriteDuplicateKeyFailureCode",
          `String map_ledger_write_duplicate_key_failure_code );
        ( "mapLedgerWriteUnfingerprintableKeyFailureCode",
          `String map_ledger_write_unfingerprintable_key_failure_code );
        ( "duplicateLedgerWriteTargetCount",
          `Int duplicate_ledger_write_target_count );
        ("ledgerWritePathPolicy", `String ledger_write_path_policy);
        ( "ledgerWritePathPolicyPhase",
          `String ledger_write_path_policy_phase );
        ( "ledgerWritePathPolicyStatus",
          `String ledger_write_path_policy_status );
        ("ledgerWritePathFailureCode", `String ledger_write_path_failure_code);
        ( "ledgerWritePathSelectionPolicy",
          `String ledger_write_path_selection_policy );
        ( "selectedBranchLedgerWriteTargetCount",
          `Int selected_branch_ledger_write_target_count );
        ( "pathSensitiveLedgerWriteTargetCount",
          `Int path_sensitive_ledger_write_target_count );
        ("returnOutputCount", `Int return_output_count);
        ("requiredProofOutputCount", `Int required_proof_output_count);
        ("outputValueStatus", `String "not-supplied-by-proof-runner");
      ] )

let absolute_file_size path =
  try
    let stat = Unix.stat path in
    if stat.Unix.st_kind = Unix.S_REG then Some stat.Unix.st_size else None
  with _ -> None

let absolute_file_digest path =
  try
    let stat = Unix.stat path in
    if stat.Unix.st_kind = Unix.S_REG then
      Some (Digest.file path |> Digest.to_hex)
    else None
  with _ -> None

let absolute_file_sha256_digest = file_sha256_digest

let absolute_file_status_json path =
  let byte_length = absolute_file_size path in
  let digest = absolute_file_digest path in
  `Assoc
    [
      ("path", `String path);
      ("present", `Bool (byte_length <> None));
      ( "byteLength",
        match byte_length with Some size -> `Int size | None -> `Null );
      ( "nonEmpty",
        `Bool
          (match byte_length with Some size -> size > 0 | None -> false) );
      ( "contentDigest",
        match digest with Some value -> `String value | None -> `Null );
      ( "digestAlgorithm",
        match digest with Some _ -> `String "md5" | None -> `Null );
    ]

let absolute_file_sha256_status_json path =
  let byte_length = absolute_file_size path in
  let digest = absolute_file_sha256_digest path in
  `Assoc
    [
      ("path", `String path);
      ("present", `Bool (byte_length <> None));
      ( "byteLength",
        match byte_length with Some size -> `Int size | None -> `Null );
      ( "nonEmpty",
        `Bool
          (match byte_length with Some size -> size > 0 | None -> false) );
      ( "contentDigest",
        match digest with Some value -> `String value | None -> `Null );
      ( "digestAlgorithm",
        match digest with Some _ -> `String "sha256" | None -> `Null );
    ]

let normalized_replay_name value =
  value |> String.trim |> String.lowercase_ascii
  |> String.map (function '-' -> '_' | ch -> ch)

let replay_row_name row =
  match assoc_string "compactName" row with
  | Some value -> Some value
  | None -> (
      match assoc_string "sourceName" row with
      | Some value -> Some value
      | None -> (
          match assoc_string "callbackCompactName" row with
          | Some value -> Some value
          | None -> assoc_string "callbackSourceName" row))

let replay_row_display_name row =
  Option.value (replay_row_name row) ~default:"<unnamed>"

type replay_name_field = Absent | Invalid | Present of string

let replay_name_field name row =
  match assoc name row with
  | None -> Absent
  | Some (`String value) when String.trim value <> "" -> Present value
  | Some _ -> Invalid

let replay_name_fields =
  [ "compactName"; "sourceName"; "callbackCompactName"; "callbackSourceName" ]

let replay_allowed_name_fields section =
  if String.equal section "witnessReturns" then replay_name_fields
  else [ "compactName"; "sourceName" ]

let replay_disallowed_name_fields section =
  if String.equal section "witnessReturns" then []
  else [ "callbackCompactName"; "callbackSourceName" ]

let replay_first_present_name fields row =
  fields
  |> List.find_map (fun field ->
         match replay_name_field field row with
         | Present value -> Some value
         | Absent | Invalid -> None)

let replay_row_name_for_section section row =
  replay_first_present_name (replay_allowed_name_fields section) row

let replay_row_key_for_section section row =
  Option.map normalized_replay_name (replay_row_name_for_section section row)

let replay_row_display_name_for_section section row =
  match replay_row_name_for_section section row with
  | Some value -> value
  | None ->
      Option.value
        (replay_first_present_name (replay_disallowed_name_fields section) row)
        ~default:"<unnamed>"

type replay_string_field = Missing_string | Invalid_string | Present_string of string

type replay_value_ref_field =
  | Missing_value_ref
  | Invalid_value_ref
  | Empty_value_ref
  | Present_value_ref

let replay_payload row =
  match assoc "value" row with Some value -> value | None -> row

let replay_payload_has_value row =
  match assoc "value" row with
  | Some `Null | None -> (
      match
        ( assoc "bytesHex" row,
          assoc "integer" row,
          assoc "boolean" row,
          assoc "mapEntries" row,
          assoc "vectorElements" row )
      with
      | None, None, None, None, None -> false
      | _ -> true)
  | Some _ -> true

let replay_payload_field name row =
  let payload = replay_payload row in
  match assoc name payload with Some value -> Some value | None -> assoc name row

let replay_payload_value_ref_field row =
  match replay_payload_field "valueRef" row with
  | None -> Missing_value_ref
  | Some (`String value) when String.trim value = "" -> Empty_value_ref
  | Some (`String _) -> Present_value_ref
  | Some _ -> Invalid_value_ref

let replay_payload_has_value_ref row =
  match replay_payload_value_ref_field row with
  | Missing_value_ref -> false
  | Invalid_value_ref | Empty_value_ref | Present_value_ref -> true

let replay_payload_value_field_names row =
  [ "bytesHex"; "integer"; "boolean"; "mapEntries"; "vectorElements" ]
  |> List.filter (fun name ->
         match replay_payload_field name row with
         | Some `Null | None -> false
         | Some _ -> true)

let replay_payload_value_ref_status_name = function
  | Missing_value_ref -> "missing"
  | Invalid_value_ref -> "invalid"
  | Empty_value_ref -> "empty"
  | Present_value_ref -> "present"

let replay_payload_shape_summary row =
  let value_fields = replay_payload_value_field_names row in
  let value_present = replay_payload_has_value row in
  let value_ref_status = replay_payload_value_ref_field row in
  let value_ref_present =
    match value_ref_status with Missing_value_ref -> false | _ -> true
  in
  let value_field_count = List.length value_fields in
  let shape, status =
    if (not value_present) && not value_ref_present then
      ("missing", "payload-missing")
    else if value_present && value_ref_present then
      ("ambiguous", "payload-ambiguous-value-ref")
    else if value_field_count > 1 then
      ("ambiguous", "payload-ambiguous-value-payload")
    else if value_ref_present then
      match value_ref_status with
      | Present_value_ref -> ("valueRef", "payload-value-ref")
      | Empty_value_ref -> ("valueRef", "payload-value-ref-empty")
      | Invalid_value_ref -> ("valueRef", "payload-value-ref-invalid")
      | Missing_value_ref -> ("missing", "payload-missing")
    else
      match value_fields with
      | [ field ] -> (field, "payload-single-value")
      | [] -> ("emptyValue", "payload-empty-value")
      | _ -> ("ambiguous", "payload-ambiguous-value-payload")
  in
  (shape, status, value_fields, value_field_count, value_ref_status)

let replay_payload_shape_metadata_json ?(prefix = "payload") row =
  let shape, status, value_fields, value_field_count, value_ref_status =
    replay_payload_shape_summary row
  in
  [
    (prefix ^ "Shape", `String shape);
    (prefix ^ "ShapeStatus", `String status);
    (prefix ^ "ValueFields", string_list_json value_fields);
    (prefix ^ "ValueFieldCount", `Int value_field_count);
    ( prefix ^ "ValueRefStatus",
      `String (replay_payload_value_ref_status_name value_ref_status) );
  ]

let replay_absent_payload_shape_metadata_json ?(prefix = "payload") () =
  [
    (prefix ^ "Shape", `String "missing");
    (prefix ^ "ShapeStatus", `String "payload-missing");
    (prefix ^ "ValueFields", string_list_json []);
    (prefix ^ "ValueFieldCount", `Int 0);
    (prefix ^ "ValueRefStatus", `String "missing");
  ]

let replay_payload_shape_metadata_json_opt ?(prefix = "payload") = function
  | None -> replay_absent_payload_shape_metadata_json ~prefix ()
  | Some row -> replay_payload_shape_metadata_json ~prefix row

let replay_payload_string_field name row =
  match replay_payload_field name row with
  | Some (`String value) -> Some value
  | Some _ | None -> None

let replay_payload_string_field_status name row =
  match replay_payload_field name row with
  | None -> Missing_string
  | Some (`String value) -> Present_string value
  | Some _ -> Invalid_string

let replay_payload_bool_field name row =
  match replay_payload_field name row with
  | Some (`Bool value) -> Some value
  | _ -> None

let strip_hex_prefix value =
  let value = String.trim value in
  if
    String.length value >= 2
    && value.[0] = '0'
    && (value.[1] = 'x' || value.[1] = 'X')
  then String.sub value 2 (String.length value - 2)
  else value

let is_hex_char = function
  | '0' .. '9' | 'a' .. 'f' | 'A' .. 'F' -> true
  | _ -> false

let is_hex_string value =
  value <> "" && String.for_all is_hex_char value

let decimal_string_is_nonnegative value =
  Field_policy.decimal_string_is_nonnegative value

let normalized_decimal_string value =
  Field_policy.normalized_decimal_string value

let decimal_double value =
  let carry = ref 0 in
  let chars = ref [] in
  for index = String.length value - 1 downto 0 do
    let digit = Char.code value.[index] - Char.code '0' in
    let doubled = (digit * 2) + !carry in
    chars := Char.chr (Char.code '0' + (doubled mod 10)) :: !chars;
    carry := doubled / 10
  done;
  let chars =
    if !carry = 0 then !chars
    else Char.chr (Char.code '0' + !carry) :: !chars
  in
  String.of_seq (List.to_seq chars)

(* DEF-E-19: 2^bits as a decimal string is quadratic to build and `bits` is
   source-controlled (Uint<N> boundary rows), so the construction is
   memoized; a huge exponent with a small literal never reaches it (see
   decimal_string_fits_uint_bits). *)
let decimal_power_of_two_cache : (int, string) Hashtbl.t = Hashtbl.create 8

let decimal_power_of_two exponent =
  match Hashtbl.find_opt decimal_power_of_two_cache exponent with
  | Some value -> value
  | None ->
      let rec loop remaining value =
        if remaining <= 0 then value else loop (remaining - 1) (decimal_double value)
      in
      let value = loop exponent "1" in
      Hashtbl.replace decimal_power_of_two_cache exponent value;
      value

let decimal_compare left right =
  Field_policy.decimal_compare left right

let decimal_string_fits_uint_bits value bits =
  match normalized_decimal_string value with
  | None -> false
  | Some normalized ->
      (* DEF-E-19: a literal with `digits` digits is below 10^digits ≤
         2^(digits*log2 10), so when bits ≥ 10*digits/3 + 2 the comparison
         is decided without ever building 2^bits (quadratic in bits). *)
      let digits = String.length normalized in
      if bits >= ((10 * digits) / 3) + 2 then true
      else decimal_compare normalized (decimal_power_of_two bits) < 0

let boundary_field_or_return primary fallback row =
  match field_or_null primary row with
  | `Null -> field_or_null fallback row
  | value -> value

let boundary_string_or_return primary fallback row =
  match assoc_string primary row with
  | Some value -> Some value
  | None -> assoc_string fallback row

let boundary_compact_type row =
  boundary_string_or_return "compactType" "returnType" row

let exact_byte_length row =
  match boundary_field_or_return "exactByteLength" "returnExactByteLength" row with
  | `Int value -> Some value
  | _ -> None

let byte_length_policy row =
  Option.value
    (boundary_string_or_return "byteLengthPolicy" "returnByteLengthPolicy" row)
    ~default:"none"

let validation_phase_for_section = function
  | "witnessReturns" -> "proof-setup"
  | "ledgerWrites" | "mapLedgerWrites" | "returnValue" -> "proof-output"
  | _ -> "input-adapter"

let replay_failure ~section ~name code =
  let phase = validation_phase_for_section section in
  Printf.sprintf "%s:%s:%s:%s" code phase section name

let replay_validation_failure_phase = function
  | "input-adapter" | "proof-setup" | "contract-reject" | "proof-output"
  | "verification" | "verifier-reject" | "proof-generation"
  | "replay-coverage" | "artifact-lifecycle" ->
      true
  | _ -> false

let replay_validation_default_phase_for_status = function
  | "not-requested" -> "configuration"
  | _ -> "input-adapter"

let replay_validation_failure_parts ~status failure =
  match String.split_on_char ':' failure with
  | code :: phase :: rest when replay_validation_failure_phase phase ->
      let section, name =
        match rest with
        | section :: name_parts ->
            (Some section, Some (String.concat ":" name_parts))
        | [] -> (None, None)
      in
      (code, phase, section, name)
  | _ -> (failure, replay_validation_default_phase_for_status status, None, None)

let replay_validation_human_message phase =
  match phase with
  | "proof-setup" ->
      "Replay witness-return validation failed before proof generation."
  | "proof-output" ->
      "Proof-runner output validation failed before verifier acceptance."
  | "verification" | "verifier-reject" ->
      "Proof-runner verification validation failed."
  | "proof-generation" -> "Proof-runner generation failed."
  | "contract-reject" ->
      "The proof runner observed a contract-level rejection."
  | "configuration" ->
      "Proof-runner replay validation was not requested."
  | "artifact-lifecycle" ->
      "Replay validation was blocked by artifact lifecycle state."
  | "replay-coverage" ->
      "Replay validation did not cover every required proof circuit."
  | _ ->
      "Replay input-adapter validation failed before proof generation."

let replay_validation_machine_diagnostics ~status ~contract ~circuit
    ~replay_input_path ~file_status failures =
  failures
  |> List.map (fun failure ->
         let code, phase, section, name =
           replay_validation_failure_parts ~status failure
         in
         let optional_fields =
           [
             ("section", option_string_json section);
             ("name", option_string_json name);
           ]
         in
         let location =
           `Assoc
             ([
                ( "kind",
                  `String "official-proof-runner-replay-input-validation" );
                ( "artifact",
                  `String
                    (official_proof_runner_replay_artifact_name
                   ^ "#replayInputValidation") );
                ("replayInputPath", option_string_json replay_input_path);
                ("replayInputFile", file_status);
                ("contract", option_string_json contract);
                ("circuit", option_string_json circuit);
                ("status", `String status);
                ("failure", `String failure);
              ]
             @ optional_fields)
         in
         `Assoc
           [
             ("target", `String "MIDNIGHT-ZKIR-V1");
             ( "backendMode",
               `String (backend_mode_name Official_direct_zkir) );
             ("phase", `String phase);
             ("layer", `String "official-proof-runner-replay-input-validation");
             ("code", `String code);
             ( "locationKind",
               `String "official-proof-runner-replay-input-validation" );
             ("location", location);
             ("redactionStatus", `String "replay-input-payload-redacted");
             ("humanMessage", `String (replay_validation_human_message phase));
           ])

let replay_row_name_failures ~section row =
  let fail code =
    replay_failure ~section
      ~name:(replay_row_display_name_for_section section row)
      code
  in
  let fields_present fields =
    fields
    |> List.exists (fun field ->
           match replay_name_field field row with Absent -> false | _ -> true)
  in
  let invalid_allowed_fields =
    replay_allowed_name_fields section
    |> List.filter (fun field ->
           match replay_name_field field row with Invalid -> true | _ -> false)
  in
  let disallowed_fields_present =
    replay_disallowed_name_fields section |> fields_present
  in
  let normalized_allowed_names =
    replay_allowed_name_fields section
    |> List.filter_map (fun field ->
           match replay_name_field field row with
           | Present value -> Some (normalized_replay_name value)
           | Absent | Invalid -> None)
    |> List.sort_uniq String.compare
  in
  let identity_fields_present = fields_present replay_name_fields in
  let missing =
    if identity_fields_present then []
    else [ fail "official-proof-runner-replay-row-missing-name" ]
  in
  let invalid =
    if
      invalid_allowed_fields <> []
      || disallowed_fields_present
      || List.length normalized_allowed_names > 1
    then [ fail "official-proof-runner-replay-row-invalid-name-field" ]
    else []
  in
  missing @ invalid

let replay_section_shape_failure section code =
  let phase = validation_phase_for_section section in
  Printf.sprintf "%s:%s:%s" code phase section

let replay_section_shape_row replay_json section =
  let present, is_array, status, failures, rows =
    match assoc section replay_json with
    | Some (`List rows) -> (true, true, "array", [], rows)
    | None ->
        ( false,
          false,
          "missing",
          [
            replay_section_shape_failure section
              "official-proof-runner-replay-section-missing";
          ],
          [] )
    | Some _ ->
        ( true,
          false,
          "not-array",
          [
            replay_section_shape_failure section
              "official-proof-runner-replay-section-not-array";
          ],
          [] )
  in
  ( failures,
    rows,
    `Assoc
      [
        ("section", `String section);
        ("failurePhase", `String (validation_phase_for_section section));
        ("present", `Bool present);
        ("isArray", `Bool is_array);
        ("status", `String status);
      ] )

let replay_required_sections = [ "entryArguments"; "ledgerSnapshots"; "witnessReturns" ]

let replay_proof_semantic_top_level_sections =
  [
    ( "derivedProofInputs",
      "adapter-derived-proof-inputs" );
    ("mapLookupEvidence", "abi-derived-map-lookup-evidence");
  ]

let replay_proof_semantic_forbidden_fields =
  [
    ("membershipProof", "official-map-membership-proof");
    ( "selectedValueMembershipBinding",
      "selected-value-membership-binding" );
  ]

let replay_proof_semantic_rejected_row ~section ~field ~source_section
    ~semantic_kind ~failure_code =
  `Assoc
    ([
       ("section", `String section);
       ("failurePhase", `String "input-adapter");
       ("sourceSection", `String source_section);
       ("proofSemanticKind", `String semantic_kind);
       ("replayPayloadAccepted", `Bool false);
       ("adapterDerived", `Bool false);
       ("proofRequired", `Bool true);
       ("spoofRejected", `Bool true);
       ("failureCode", `String failure_code);
       ("payloadRedacted", `Bool true);
     ]
    @
    match field with
    | None -> []
    | Some field -> [ ("field", `String field) ])

let replay_proof_semantic_top_level_section_rejections replay_json =
  replay_proof_semantic_top_level_sections
  |> List.filter_map (fun (field, semantic_kind) ->
         match assoc field replay_json with
         | None -> None
         | Some _ ->
             Some
               (replay_proof_semantic_rejected_row ~section:field
                  ~field:None
                  ~source_section:"replay-top-level" ~semantic_kind
                  ~failure_code:
                    "official-proof-runner-replay-map-lookup-proof-semantic-section-not-allowed"))

let replay_proof_semantic_top_level_field_rejections replay_json =
  replay_proof_semantic_forbidden_fields
  |> List.filter_map (fun (field, semantic_kind) ->
         match assoc field replay_json with
         | None -> None
         | Some _ ->
             Some
               (replay_proof_semantic_rejected_row
                  ~section:"mapLookupEvidence" ~field:(Some field)
                  ~source_section:"replay-top-level" ~semantic_kind
                  ~failure_code:
                    "official-proof-runner-replay-map-lookup-proof-semantic-field-not-allowed"))

let replay_proof_semantic_nested_field_rejections replay_json =
  match assoc "mapLookupEvidence" replay_json with
  | Some (`List rows) ->
      rows
      |> List.concat_map (fun row ->
             replay_proof_semantic_forbidden_fields
             |> List.filter_map (fun (field, semantic_kind) ->
                    match assoc field row with
                    | None -> None
                    | Some _ ->
                        Some
                          (replay_proof_semantic_rejected_row
                             ~section:"mapLookupEvidence" ~field:(Some field)
                             ~source_section:"mapLookupEvidence"
                             ~semantic_kind
                             ~failure_code:
                               "official-proof-runner-replay-map-lookup-proof-semantic-field-not-allowed")))
  | _ -> []

let replay_proof_semantic_spoof_rows replay_json =
  replay_proof_semantic_top_level_section_rejections replay_json
  @ replay_proof_semantic_top_level_field_rejections replay_json
  @ replay_proof_semantic_nested_field_rejections replay_json

let replay_proof_semantic_spoof_failures replay_json =
  replay_proof_semantic_spoof_rows replay_json
  |> List.filter_map (fun row ->
         match (assoc_string "section" row, assoc_string "field" row) with
         | Some section, None ->
             Some
               (replay_section_shape_failure section
                  "official-proof-runner-replay-map-lookup-proof-semantic-section-not-allowed")
         | Some section, Some field ->
             Some
               (replay_failure ~section ~name:field
                  "official-proof-runner-replay-map-lookup-proof-semantic-field-not-allowed")
         | None, _ -> None)

let replay_boundary_kind boundary =
  Option.value
    (boundary_string_or_return "boundaryKind" "returnBoundaryKind" boundary)
    ~default:"unknown"

let replay_field_payload_kind boundary =
  Option.value
    (boundary_string_or_return "fieldPayloadKind" "returnFieldPayloadKind"
       boundary)
    ~default:Field_policy.scalar_payload_kind

let replay_boundary_named name = function
  | `Assoc fields ->
      let fields =
        fields
        |> List.remove_assoc "compactName"
        |> List.remove_assoc "sourceName"
      in
      `Assoc (("compactName", `String name) :: fields)
  | _ -> `Assoc [ ("compactName", `String name) ]

let map_component_boundary boundary component =
  match field_or_null "mapBoundary" boundary with
  | `Assoc _ as map_boundary -> (
      match assoc component map_boundary with
      | Some (`Assoc _ as component_boundary) -> Some component_boundary
      | _ -> None)
  | _ -> None

let vector_occurs_count boundary =
  match boundary_field_or_return "occursCount" "returnOccursCount" boundary with
  | `Int value -> Some value
  | _ -> None

let vector_element_boundary boundary =
  match boundary_string_or_return "vectorElementType" "returnVectorElementType" boundary with
  | None -> None
  | Some element_type ->
      let usage =
        match boundary_string_or_return "usage" "returnUsage" boundary with
        | Some "OCTET-VECTOR" -> Some OctetVector
        | _ -> None
      in
      Some
        (`Assoc
          ([ ("compactType", `String element_type);
             ("exactByteLength", exact_byte_length_json element_type) ]
          @ abi_boundary_fields ?usage element_type))

let length_prefixed value =
  Printf.sprintf "%d:%s" (String.length value) value

let rec replay_value_fingerprint boundary replay_row =
  match replay_boundary_kind boundary with
  | "bytes" -> (
      match replay_payload_string_field "bytesHex" replay_row with
      | None -> None
      | Some raw_hex ->
          let hex = strip_hex_prefix raw_hex |> String.lowercase_ascii in
          if String.length hex mod 2 = 0 && is_hex_string hex then
            Some ("bytes:" ^ hex)
          else None)
  | "uint" -> (
      match replay_payload_string_field "integer" replay_row with
      | None -> None
      | Some integer ->
          normalized_decimal_string integer
          |> Option.map (fun value -> "uint:" ^ value))
  | "field" -> (
      match replay_payload_string_field "integer" replay_row with
      | None -> None
      | Some integer ->
          normalized_decimal_string integer
          |> Option.map (fun value -> "field:" ^ value))
  | "boolean" -> (
      match replay_payload_bool_field "boolean" replay_row with
      | Some value -> Some ("boolean:" ^ string_of_bool value)
      | None -> None)
  | "vector" -> replay_vector_fingerprint boundary replay_row
  | "map" -> replay_map_fingerprint boundary replay_row
  | _ -> None

and replay_vector_fingerprint boundary replay_row =
  match
    ( vector_element_boundary boundary,
      replay_payload_field "vectorElements" replay_row )
  with
  | Some element_boundary, Some (`List elements) ->
      let element_fingerprints =
        elements
        |> List.mapi (fun index element ->
               let element_name =
                 Printf.sprintf "%s.element%d"
                   (replay_row_display_name boundary)
                   (index + 1)
               in
               replay_value_fingerprint
                 (replay_boundary_named element_name element_boundary)
                 element
               |> Option.map length_prefixed)
      in
      if List.for_all Option.is_some element_fingerprints then
        Some
          (Printf.sprintf "vector:%d:%s" (List.length elements)
             (element_fingerprints
             |> List.filter_map Fun.id
             |> String.concat ""))
      else None
  | _ -> None

and replay_map_fingerprint boundary replay_row =
  match
    ( map_component_boundary boundary "key",
      map_component_boundary boundary "value",
      replay_payload_field "mapEntries" replay_row )
  with
  | Some key_boundary, Some value_boundary, Some (`List entries) ->
      let entry_fingerprints =
        entries
        |> List.mapi (fun index entry ->
               let position = index + 1 in
               match entry with
               | `Assoc _ -> (
                   match (assoc "key" entry, assoc "value" entry) with
                   | Some key_payload, Some value_payload -> (
                       let key_name =
                         Printf.sprintf "%s.key%d"
                           (replay_row_display_name boundary)
                           position
                       in
                       let value_name =
                         Printf.sprintf "%s.value%d"
                           (replay_row_display_name boundary)
                           position
                       in
                       match
                         ( replay_value_fingerprint
                             (replay_boundary_named key_name key_boundary)
                             key_payload,
                           replay_value_fingerprint
                             (replay_boundary_named value_name value_boundary)
                             value_payload )
                       with
                       | Some key_fingerprint, Some value_fingerprint ->
                           Some
                             (length_prefixed key_fingerprint ^ "=>"
                            ^ length_prefixed value_fingerprint)
                       | _ -> None)
                   | _ -> None)
               | _ -> None)
      in
      if List.for_all Option.is_some entry_fingerprints then
        Some
          (Printf.sprintf "map:%d:%s" (List.length entries)
             (entry_fingerprints
             |> List.filter_map Fun.id
             |> List.sort String.compare
             |> List.map length_prefixed
             |> String.concat ""))
      else None
  | _ -> None

let replay_key_fingerprint = replay_value_fingerprint

let duplicate_map_key_failures ~section ~name fingerprints =
  let seen = Hashtbl.create 16 in
  fingerprints
  |> List.filter_map (fun (position, fingerprint) ->
         match Hashtbl.find_opt seen fingerprint with
         | Some _first_position ->
             Some
               (replay_failure ~section ~name
                  "official-proof-runner-replay-duplicate-map-key")
         | None ->
             Hashtbl.add seen fingerprint position;
             None)
  |> unique_strings

let rec replay_value_validation_failures_named ~section ~name boundary
    replay_row =
  let fail code = replay_failure ~section ~name code in
  let boundary_kind =
    replay_boundary_kind boundary
  in
  let value_present = replay_payload_has_value replay_row in
  let value_ref_status = replay_payload_value_ref_field replay_row in
  let value_ref_present =
    match value_ref_status with Missing_value_ref -> false | _ -> true
  in
  if (not value_present) && not value_ref_present then
    [ fail "official-proof-runner-replay-missing-value" ]
  else if value_present && value_ref_present then
    [ fail "official-proof-runner-replay-ambiguous-value-ref" ]
  else if
    value_present
    && List.length (replay_payload_value_field_names replay_row) > 1
  then [ fail "official-proof-runner-replay-ambiguous-value-payload" ]
  else if value_ref_present then
    if String.equal section "witnessReturns" then
      match value_ref_status with
      | Present_value_ref -> []
      | Empty_value_ref -> [ fail "official-proof-runner-replay-value-ref-empty" ]
      | Invalid_value_ref ->
          [ fail "official-proof-runner-replay-value-ref-not-string" ]
      | Missing_value_ref -> []
    else [ fail "official-proof-runner-replay-value-ref-not-allowed" ]
  else
    match boundary_kind with
    | "bytes" -> (
        match replay_payload_string_field_status "bytesHex" replay_row with
        | Missing_string ->
            [ fail "official-proof-runner-replay-missing-bytes-hex" ]
        | Invalid_string ->
            [ fail "official-proof-runner-replay-bytes-hex-not-string" ]
        | Present_string raw_hex ->
            let hex = strip_hex_prefix raw_hex in
            let shape_failures =
              (if String.length hex mod 2 = 0 then []
               else [ fail "official-proof-runner-replay-bytes-hex-odd-length" ])
              @
              if is_hex_string hex then []
              else [ fail "official-proof-runner-replay-bytes-hex-invalid" ]
            in
            let byte_count = String.length hex / 2 in
            let width_failures =
              match exact_byte_length boundary with
              | None -> []
              | Some width ->
                  if String.equal (byte_length_policy boundary) "max" then
                    if byte_count <= width then []
                    else
                      [
                        fail
                          "official-proof-runner-replay-bytes-over-maximum-width";
                      ]
                  else if byte_count = width then []
                  else
                    [
                      fail
                        "official-proof-runner-replay-bytes-wrong-exact-width";
                    ]
            in
            shape_failures @ width_failures)
    | "uint" -> (
        match replay_payload_string_field_status "integer" replay_row with
        | Missing_string ->
            [ fail "official-proof-runner-replay-missing-integer" ]
        | Invalid_string ->
            [ fail "official-proof-runner-replay-integer-not-string" ]
        | Present_string integer ->
            let compact_type =
              boundary_compact_type boundary |> Option.value ~default:"Uint<64>"
            in
            match uint_bits_of_compact_type compact_type with
            | Some bits when decimal_string_fits_uint_bits integer bits -> []
            | Some _ | None ->
                [ fail "official-proof-runner-replay-integer-out-of-range" ])
    | "field" -> (
        match replay_payload_string_field_status "integer" replay_row with
        | Missing_string ->
            [ fail "official-proof-runner-replay-missing-integer" ]
        | Invalid_string ->
            [ fail "official-proof-runner-replay-integer-not-string" ]
        | Present_string integer ->
            if
              String.equal (replay_field_payload_kind boundary)
                Field_policy.raw_data_payload_kind
            then
              if decimal_string_is_nonnegative integer then []
              else [ fail "official-proof-runner-replay-integer-out-of-range" ]
            else if Field_policy.decimal_string_in_scalar_field_range integer
            then []
            else [ fail "official-proof-runner-replay-integer-out-of-range" ])
    | "boolean" -> (
        match replay_payload_bool_field "boolean" replay_row with
        | Some _ -> []
        | None -> [ fail "official-proof-runner-replay-missing-boolean" ])
    | "vector" ->
        replay_vector_validation_failures ~section ~name boundary replay_row
    | "map" ->
        replay_map_validation_failures ~section ~name boundary replay_row
    | "unit" -> []
    | _ ->
        (* Unknown boundary kind: never silently skip payload validation.
           "unknown" (boundary_kind's fallback for unrecognized compact
           types) and any forged kind fail closed here; nested vector/map
           element boundaries recurse through this same match. *)
        [ fail "official-proof-runner-replay-unknown-boundary-kind" ]

and replay_vector_validation_failures ~section ~name boundary replay_row =
  let fail code = replay_failure ~section ~name code in
  let boundary_failures, element_boundary, expected_count =
    match (vector_element_boundary boundary, vector_occurs_count boundary) with
    | Some element_boundary, Some count when count >= 0 ->
        ([], Some element_boundary, Some count)
    | _ ->
        ( [ fail "official-proof-runner-replay-vector-boundary-missing" ],
          None,
          None )
  in
  match replay_payload_field "vectorElements" replay_row with
  | None ->
      boundary_failures
      @ [ fail "official-proof-runner-replay-missing-vector-elements" ]
  | Some (`List elements) -> (
      let count_failures =
        match expected_count with
        | Some expected when List.length elements = expected -> []
        | Some _ -> [ fail "official-proof-runner-replay-vector-count-mismatch" ]
        | None -> []
      in
      let element_failures =
        match element_boundary with
        | None -> []
        | Some element_boundary ->
            elements
            |> List.mapi (fun index element ->
                   let element_name =
                     Printf.sprintf "%s.element%d" name (index + 1)
                   in
                   replay_value_validation_failures_named ~section
                     ~name:element_name
                     (replay_boundary_named element_name element_boundary)
                     element)
            |> List.concat
      in
      boundary_failures @ count_failures @ element_failures)
  | Some _ ->
      boundary_failures
      @ [ fail "official-proof-runner-replay-vector-elements-invalid" ]

and replay_map_validation_failures ~section ~name boundary replay_row =
  let fail code = replay_failure ~section ~name code in
  match
    ( map_component_boundary boundary "key",
      map_component_boundary boundary "value" )
  with
  | None, _ | _, None ->
      [ fail "official-proof-runner-replay-map-boundary-missing" ]
  | Some key_boundary, Some value_boundary -> (
      match replay_payload_field "mapEntries" replay_row with
      | None -> [ fail "official-proof-runner-replay-missing-map-entries" ]
      | Some (`List entries) ->
          let entry_failures, fingerprints =
            entries
            |> List.mapi (fun index entry ->
                   let position = index + 1 in
                   let entry_name =
                     Printf.sprintf "%s.entry%d" name position
                   in
                   match entry with
                   | `Assoc _ ->
                       let key_name =
                         Printf.sprintf "%s.key%d" name position
                       in
                       let value_name =
                         Printf.sprintf "%s.value%d" name position
                       in
                       let key_result =
                         match assoc "key" entry with
                         | None ->
                             ( [
                                 replay_failure ~section ~name:entry_name
                                   "official-proof-runner-replay-missing-map-key";
                               ],
                               None )
                         | Some key_payload ->
                             let named_key_boundary =
                               replay_boundary_named key_name key_boundary
                             in
                             let failures =
                               replay_value_validation_failures_named
                                 ~section ~name:key_name
                                 named_key_boundary key_payload
                             in
                             let fingerprint =
                               if failures = [] then
                                 replay_key_fingerprint named_key_boundary
                                   key_payload
                               else None
                             in
                             (failures, fingerprint)
                       in
                       let value_failures =
                         match assoc "value" entry with
                         | None ->
                             [
                               replay_failure ~section ~name:entry_name
                                 "official-proof-runner-replay-missing-map-value";
                             ]
                         | Some value_payload ->
                             replay_value_validation_failures_named
                               ~section ~name:value_name
                               (replay_boundary_named value_name value_boundary)
                               value_payload
                       in
                       let key_failures, fingerprint = key_result in
                       ( key_failures @ value_failures,
                         Option.map
                           (fun fingerprint -> (position, fingerprint))
                           fingerprint )
                   | _ ->
                       ( [
                           replay_failure ~section ~name:entry_name
                             "official-proof-runner-replay-map-entry-invalid";
                         ],
                         None ))
            |> List.split
          in
          List.concat entry_failures
          @ duplicate_map_key_failures ~section ~name
              (List.filter_map Fun.id fingerprints)
      | Some _ -> [ fail "official-proof-runner-replay-map-entries-invalid" ])

let replay_value_validation_failures ~section boundary replay_row =
  let name = replay_row_display_name boundary in
  replay_value_validation_failures_named ~section ~name boundary replay_row

let semantic_value_digest_result ~section ~name boundary row =
  match replay_value_validation_failures_named ~section ~name boundary row with
  | _ :: _ -> None
  | [] -> (
      match replay_value_fingerprint boundary row with
      | None -> None
      | Some fingerprint ->
          Some
            ( semantic_value_digest fingerprint,
              semantic_value_digest_algorithm ))

let absent_semantic_value_digest_metadata_json ?(prefix = "semanticValue") () =
  [
    (prefix ^ "DigestPresent", `Bool false);
    (prefix ^ "Digest", `Null);
    (prefix ^ "DigestAlgorithm", `String semantic_value_digest_algorithm);
    (prefix ^ "DigestRedacted", `Bool false);
  ]

let semantic_value_digest_metadata_json ?(prefix = "semanticValue") ~section
    ~name boundary row =
  match semantic_value_digest_result ~section ~name boundary row with
  | None -> absent_semantic_value_digest_metadata_json ~prefix ()
  | Some (_digest, algorithm) ->
      [
        (prefix ^ "DigestPresent", `Bool true);
        (prefix ^ "Digest", `Null);
        (prefix ^ "DigestAlgorithm", `String algorithm);
        (prefix ^ "DigestRedacted", `Bool true);
      ]

let semantic_value_digest_metadata_json_opt ?(prefix = "semanticValue")
    ~section ~name boundary payload =
  match (boundary, payload) with
  | Some boundary, Some payload ->
      semantic_value_digest_metadata_json ~prefix ~section ~name boundary
        payload
  | None, _ | _, None -> absent_semantic_value_digest_metadata_json ~prefix ()

let redacted_replay_input_row_json ~section boundary replay_row =
  let name = replay_row_display_name boundary in
  `Assoc
    ([
      ("section", `String section);
      ("compactName", `String name);
      ("failurePhase", `String (validation_phase_for_section section));
      ( "boundaryKind",
        boundary_field_or_return "boundaryKind" "returnBoundaryKind" boundary );
      ("compactType", boundary_field_or_return "compactType" "returnType" boundary);
      ("occursCount", boundary_field_or_return "occursCount" "returnOccursCount" boundary);
      ( "vectorElementType",
        boundary_field_or_return "vectorElementType" "returnVectorElementType"
          boundary );
      ( "vectorElementKind",
        boundary_field_or_return "vectorElementKind" "returnVectorElementKind"
          boundary );
      ("mapBoundary", field_or_null "mapBoundary" boundary);
      ("required", field_or_null "required" boundary);
      ("valuePresent", `Bool (replay_payload_has_value replay_row));
      ("valueRefPresent", `Bool (replay_payload_has_value_ref replay_row));
    ]
    @ replay_payload_shape_metadata_json replay_row
    @ [
      ("payloadRedacted", `Bool true);
    ])

let duplicate_replay_names ~section rows =
  let counts = Hashtbl.create 16 in
  rows
  |> List.iter (fun row ->
         match replay_row_key_for_section section row with
         | None -> ()
         | Some key ->
             let count = Option.value (Hashtbl.find_opt counts key) ~default:0 in
             Hashtbl.replace counts key (count + 1));
  Hashtbl.fold
    (fun key count acc -> if count > 1 then key :: acc else acc)
    counts []
  |> List.sort String.compare

let replay_section_validation ~section ~expected_rows replay_rows =
  let required_expected_rows =
    match section with
    | "witnessReturns" ->
        expected_rows |> List.filter (fun row -> assoc_bool "required" row)
    | _ -> expected_rows
  in
  let expected_names =
    required_expected_rows
    |> List.filter_map (fun row ->
           replay_row_key_for_section section row
           |> Option.map (fun key -> (key, row)))
  in
  let replay_names =
    replay_rows
    |> List.filter_map (fun row ->
           replay_row_key_for_section section row
           |> Option.map (fun key -> (key, row)))
  in
  let replay_keys = List.map fst replay_names in
  let expected_keys = List.map fst expected_names in
  let missing =
    expected_names
    |> List.filter_map (fun (key, row) ->
           if List.exists (String.equal key) replay_keys then None
           else
             Some
               (Printf.sprintf
                  "official-proof-runner-replay-missing-input:%s:%s:%s"
                  (validation_phase_for_section section) section
                  (replay_row_display_name row)))
  in
  let extra =
    replay_names
    |> List.filter_map (fun (key, row) ->
           if List.exists (String.equal key) expected_keys then None
           else
             Some
               (Printf.sprintf
                  "official-proof-runner-replay-extra-input:%s:%s:%s"
                  (validation_phase_for_section section) section
                  (replay_row_display_name row)))
  in
  let duplicate =
    duplicate_replay_names ~section replay_rows
    |> List.map (fun key ->
           Printf.sprintf
             "official-proof-runner-replay-duplicate-input:%s:%s:%s"
             (validation_phase_for_section section) section key)
  in
  let row_identity_failures =
    replay_rows |> List.concat_map (replay_row_name_failures ~section)
  in
  let value_failures, redacted_rows =
    expected_names
    |> List.filter_map (fun (key, boundary) ->
           match List.assoc_opt key replay_names with
           | None -> None
           | Some replay_row -> Some (boundary, replay_row))
    |> List.map (fun (boundary, replay_row) ->
           ( replay_value_validation_failures ~section boundary replay_row,
             redacted_replay_input_row_json ~section boundary replay_row ))
    |> List.split
  in
  ( row_identity_failures @ missing @ extra @ duplicate
    @ List.concat value_failures,
    redacted_rows )

let replay_row_by_key ~section (rows : Yojson.Safe.t list) name =
  let key = normalized_replay_name name in
  rows
  |> List.find_opt (fun row ->
         match replay_row_key_for_section section row with
         | Some row_key -> String.equal row_key key
         | None -> false)

let map_lookup_evidence_name (evidence : Yojson.Safe.t) =
  match assoc_string "ledgerSnapshotCompactName" evidence with
  | Some name -> Some name
  | None -> assoc_string "mapName" evidence

let map_lookup_selected_key_boundary (evidence : Yojson.Safe.t) =
  match field_or_null "selectedKey" evidence with
  | `Assoc _ as boundary -> Some boundary
  | _ -> None

let map_lookup_selected_key_compact (evidence : Yojson.Safe.t) =
  match map_lookup_selected_key_boundary evidence with
  | Some boundary -> assoc_string "compact" boundary
  | None -> None

let map_entries_with_key_fingerprints ~section ~map_name
    (map_boundary : Yojson.Safe.t) (map_row : Yojson.Safe.t) =
  match map_component_boundary map_boundary "key" with
  | None -> []
  | Some key_boundary -> (
      match replay_payload_field "mapEntries" map_row with
      | Some (`List entries) ->
          entries
          |> List.mapi (fun index entry ->
                 match entry with
                 | `Assoc _ -> (
                     match assoc "key" entry with
                     | None -> None
                     | Some key_payload ->
                         let key_name =
                           Printf.sprintf "%s.key%d" map_name (index + 1)
                         in
                         let named_key_boundary =
                           replay_boundary_named key_name key_boundary
                         in
                         let failures =
                           replay_value_validation_failures_named ~section
                             ~name:key_name named_key_boundary key_payload
                         in
                         if failures <> [] then None
                         else
                           replay_key_fingerprint named_key_boundary key_payload
                           |> Option.map (fun fingerprint ->
                                  (fingerprint, entry)))
                 | _ -> None)
          |> List.filter_map Fun.id
      | _ -> [])

let map_snapshot_commitment_preimage ~map_name ~canonical_entries =
  String.concat "\n"
    [
      "cabol-midnight-map-snapshot-commitment-v1";
      "map:" ^ map_name;
      "entries:";
      canonical_entries;
    ]

let selected_entry_commitment_material_preimage ~map_name ~canonical_entry =
  String.concat "\n"
    [
      "cabol-midnight-map-selected-entry-material-v1";
      "map:" ^ map_name;
      "entry:" ^ canonical_entry;
    ]

let map_snapshot_commitment ~section ~map_name (map_boundary : Yojson.Safe.t)
    (map_row : Yojson.Safe.t) =
  match
    ( map_component_boundary map_boundary "key",
      map_component_boundary map_boundary "value",
      replay_payload_field "mapEntries" map_row )
  with
  | Some key_boundary, Some value_boundary, Some (`List entries) ->
      let entry_fingerprints =
        entries
        |> List.mapi (fun index entry ->
               match entry with
               | `Assoc _ -> (
                   match (assoc "key" entry, assoc "value" entry) with
                   | Some key_payload, Some value_payload ->
                       let position = index + 1 in
                       let key_name =
                         Printf.sprintf "%s.key%d" map_name position
                       in
                       let value_name =
                         Printf.sprintf "%s.value%d" map_name position
                       in
                       let named_key_boundary =
                         replay_boundary_named key_name key_boundary
                       in
                       let named_value_boundary =
                         replay_boundary_named value_name value_boundary
                       in
                       let key_failures =
                         replay_value_validation_failures_named ~section
                           ~name:key_name named_key_boundary key_payload
                       in
                       let value_failures =
                         replay_value_validation_failures_named ~section
                           ~name:value_name named_value_boundary value_payload
                       in
                       if key_failures <> [] || value_failures <> [] then None
                       else
                         (match
                            ( replay_key_fingerprint named_key_boundary
                                key_payload,
                              replay_value_fingerprint named_value_boundary
                                value_payload )
                          with
                         | Some key_fingerprint, Some value_fingerprint ->
                             Some (key_fingerprint ^ "=>" ^ value_fingerprint)
                         | _ -> None)
                   | _ -> None)
               | _ -> None)
        |> List.filter_map Fun.id
      in
      if List.length entry_fingerprints <> List.length entries then None
      else
        let canonical =
          entry_fingerprints |> List.sort String.compare |> String.concat "\n"
        in
        Some
          ( sha256_hex
              (map_snapshot_commitment_preimage ~map_name
                 ~canonical_entries:canonical),
            "sha256-adapter-map-snapshot-commitment-v1",
            List.length entries )
  | _ -> None

let selected_entry_commitment_material ~map_name ~selected_key_fingerprint
    ~matched_entry ~value_boundary =
  match (selected_key_fingerprint, matched_entry, value_boundary) with
  | Some key_fingerprint, Some (`Assoc _ as entry), Some value_boundary -> (
      match assoc "value" entry with
      | Some value_payload ->
          let named_value_boundary =
            replay_boundary_named (map_name ^ ".selectedValue") value_boundary
          in
          replay_value_fingerprint named_value_boundary value_payload
          |> Option.map (fun value_fingerprint ->
                 let canonical = key_fingerprint ^ "=>" ^ value_fingerprint in
                 ( sha256_hex
                     (selected_entry_commitment_material_preimage ~map_name
                        ~canonical_entry:canonical),
                   "sha256-adapter-selected-entry-material-v1" ))
      | None -> None)
  | _ -> None

let replay_supplied_selected_entry_material_mismatch_failures ~map_name
    ~selected_entry_commitment_material replay_json =
  match selected_entry_commitment_material with
  | None -> []
  | Some (adapter_digest, _algorithm) ->
      assoc_list "derivedProofInputs" replay_json
      |> List.filter_map (fun row ->
             match
               ( assoc_string "derivationKind" row,
                 assoc_string "mapName" row,
                 assoc_string "selectedEntryCommitmentMaterialDigest" row )
             with
             | ( Some "map-lookup-selected-entry-commitment",
                 Some replay_map_name,
                 Some replay_digest )
               when String.equal replay_map_name map_name
                    && not (String.equal replay_digest adapter_digest) ->
                 Some
                   (replay_failure ~section:"derivedProofInputs"
                      ~name:(map_name ^ ".selectedEntryCommitment")
                      "official-proof-runner-replay-map-lookup-selected-entry-material-mismatch")
             | _ -> None)

let map_lookup_evidence_contract_failures ~map_name evidence =
  let section = "mapLookupEvidence" in
  let fail code = replay_failure ~section ~name:map_name code in
  map_lookup_contract_validation_failures ~fail
    ~field:"mapSnapshotCommitment"
    ~expected_fields:map_lookup_snapshot_commitment_expected_fields
    ~missing_code:
      "official-proof-runner-replay-map-lookup-snapshot-commitment-contract-missing"
    ~malformed_code:
      "official-proof-runner-replay-map-lookup-snapshot-commitment-contract-malformed"
    evidence
  @ map_lookup_contract_validation_failures ~fail
      ~field:"selectedEntryCommitment"
      ~expected_fields:map_lookup_selected_entry_commitment_expected_fields
      ~missing_code:
        "official-proof-runner-replay-map-lookup-selected-entry-commitment-contract-missing"
      ~malformed_code:
        "official-proof-runner-replay-map-lookup-selected-entry-commitment-contract-malformed"
      evidence
  @ map_lookup_contract_validation_failures ~fail ~field:"membershipProof"
      ~expected_fields:map_lookup_membership_proof_expected_fields
      ~missing_code:
        "official-proof-runner-replay-map-lookup-membership-proof-contract-missing"
      ~malformed_code:
        "official-proof-runner-replay-map-lookup-membership-proof-contract-malformed"
      evidence
  @ map_lookup_contract_validation_failures ~fail
      ~field:"selectedValueMembershipBinding"
      ~expected_fields:map_lookup_selected_value_membership_expected_fields
      ~missing_code:
        "official-proof-runner-replay-map-lookup-selected-value-membership-binding-contract-missing"
      ~malformed_code:
        "official-proof-runner-replay-map-lookup-selected-value-membership-binding-contract-malformed"
      evidence

let redacted_map_lookup_evidence_row_json (evidence : Yojson.Safe.t) ~map_name
    ~selected_key_compact ~map_snapshot_present ~selected_key_present
    ~membership_matched ~selected_value_present ~blocked_by_map_validation
    ~blocked_by_selected_key_validation ~selected_value_boundary_status
    ~proof_semantic_spoofed ~map_snapshot_commitment
    ~selected_entry_commitment_material =
  let commitment_digest, commitment_algorithm, commitment_entry_count =
    match map_snapshot_commitment with
    | Some (digest, algorithm, entry_count) ->
        (`String digest, `String algorithm, `Int entry_count)
    | None -> (`Null, `Null, `Null)
  in
  let selected_entry_material_digest, selected_entry_material_algorithm =
    match selected_entry_commitment_material with
    | Some (digest, algorithm) -> (`String digest, `String algorithm)
    | None -> (`Null, `Null)
  in
  let snapshot_commitment_contract =
    map_lookup_snapshot_commitment_contract evidence
  in
  let selected_entry_commitment_contract =
    map_lookup_selected_entry_commitment_contract evidence
  in
  let membership_proof = map_lookup_membership_proof_contract evidence in
  let selected_value_membership_binding =
    map_lookup_selected_value_membership_binding_contract evidence
  in
  let selected_entry_commitment_materialized =
    Option.is_some selected_entry_commitment_contract
    && Option.is_some selected_entry_commitment_material
  in
  let membership_proof_materialized =
    Option.is_some membership_proof
    && Option.is_some map_snapshot_commitment
    && selected_entry_commitment_materialized
  in
  let selected_value_membership_binding_materialized =
    Option.is_some selected_value_membership_binding
    && membership_proof_materialized
    && selected_value_present
    && String.equal selected_value_boundary_status
         "selected-value-boundary-matches-map-value"
  in
  let read_only_lookup_evidence_complete =
    map_snapshot_present && selected_key_present && membership_matched
    && selected_value_present
    && not proof_semantic_spoofed
    && not blocked_by_map_validation
    && not blocked_by_selected_key_validation
    && String.equal selected_value_boundary_status
         "selected-value-boundary-matches-map-value"
    && Option.is_some snapshot_commitment_contract
    && Option.is_some map_snapshot_commitment
    && Option.is_some selected_entry_commitment_contract
    && Option.is_some selected_entry_commitment_material
    && membership_proof_materialized
    && selected_value_membership_binding_materialized
  in
  `Assoc
    [
      ("section", `String "mapLookupEvidence");
      ("failurePhase", `String "input-adapter");
      ("inputKind", field_or_null "inputKind" evidence);
      ("evidenceKind", field_or_null "evidenceKind" evidence);
      ("mapName", `String map_name);
      ("ledgerSnapshotCompactName", field_or_null "ledgerSnapshotCompactName" evidence);
      ("selectedKeyCompact", option_string_json selected_key_compact);
      ("mapSnapshotPresent", `Bool map_snapshot_present);
      ("selectedKeyValuePresent", `Bool selected_key_present);
      ("membershipMatched", `Bool membership_matched);
      ("selectedValuePresent", `Bool selected_value_present);
      ("selectedValueBoundaryStatus", `String selected_value_boundary_status);
      ("proofSemanticSpoofed", `Bool proof_semantic_spoofed);
      ( "readOnlyLookupEvidenceComplete",
        `Bool read_only_lookup_evidence_complete );
      ( "readOnlyLookupEvidenceStatus",
        `String
          (if read_only_lookup_evidence_complete then
             "adapter-read-only-map-lookup-evidence-complete"
           else "adapter-read-only-map-lookup-evidence-incomplete") );
      ( "readOnlyLookupEvidencePromotionStatus",
        `String "blocked-official-map-membership-proof-not-lowered" );
      ( "mapSnapshotCommitmentContractPresent",
        `Bool (Option.is_some snapshot_commitment_contract) );
      ( "selectedEntryCommitmentContractPresent",
        `Bool (Option.is_some selected_entry_commitment_contract) );
      ( "mapSnapshotCommitmentPresent",
        `Bool (Option.is_some map_snapshot_commitment) );
      ("mapSnapshotCommitmentDigest", commitment_digest);
      ("mapSnapshotCommitmentDigestAlgorithm", commitment_algorithm);
      ("mapSnapshotEntryCount", commitment_entry_count);
      ( "mapSnapshotCommitmentStatus",
        `String
          (if
             Option.is_some map_snapshot_commitment
             && Option.is_some snapshot_commitment_contract
           then
             "adapter-snapshot-commitment-computed"
           else if Option.is_some map_snapshot_commitment then
             "blocked-map-snapshot-commitment-contract-missing"
           else "blocked-map-snapshot-commitment-unavailable") );
      ( "selectedEntryCommitmentMaterialPresent",
        `Bool (Option.is_some selected_entry_commitment_material) );
      ( "selectedEntryCommitmentMaterialDigest",
        selected_entry_material_digest );
      ( "selectedEntryCommitmentMaterialDigestAlgorithm",
        selected_entry_material_algorithm );
      ( "selectedEntryCommitmentProofInputDigestAlgorithm",
        match selected_entry_commitment_contract with
        | Some (`Assoc fields) -> (
            match List.assoc_opt "digestAlgorithm" fields with
            | Some value -> value
            | None -> `Null)
        | _ -> `Null );
      ( "selectedEntryCommitmentStatus",
        `String
          (if
             Option.is_some selected_entry_commitment_material
             && Option.is_some selected_entry_commitment_contract
           then
             "adapter-selected-entry-material-bound-as-redacted-proof-input"
           else if Option.is_some selected_entry_commitment_material then
             "blocked-selected-entry-commitment-contract-missing"
           else if not membership_matched then
             "blocked-selected-entry-membership-not-matched"
           else "blocked-selected-entry-commitment-material-unavailable") );
      ("membershipProofRequired", `Bool (Option.is_some membership_proof));
      ("membershipProofMaterialized", `Bool membership_proof_materialized);
      ( "membershipProofBindingKind",
        match membership_proof with
        | Some proof -> field_or_null "bindingKind" proof
        | None -> `Null );
      ( "membershipProofRootBindingKind",
        match membership_proof with
        | Some proof -> field_or_null "rootBindingKind" proof
        | None -> `Null );
      ( "membershipProofSelectedEntryBindingKind",
        match membership_proof with
        | Some proof -> field_or_null "selectedEntryBindingKind" proof
        | None -> `Null );
      ( "membershipProofStatus",
        if membership_proof_materialized then
          `String "adapter-membership-proof-witness-input-materialized"
        else
          match membership_proof with
          | None -> `String "blocked-map-membership-proof-contract-missing"
          | Some _ when Option.is_none map_snapshot_commitment ->
              `String "blocked-map-membership-proof-root-unavailable"
          | Some _ when Option.is_none selected_entry_commitment_contract ->
              `String "blocked-map-membership-proof-selected-entry-contract-unavailable"
          | Some _ when Option.is_none selected_entry_commitment_material ->
              `String "blocked-map-membership-proof-selected-entry-unavailable"
          | Some proof -> field_or_null "materializationStatus" proof );
      ( "selectedValueMembershipBindingRequired",
        `Bool (Option.is_some selected_value_membership_binding) );
      ( "selectedValueMembershipBindingMaterialized",
        `Bool selected_value_membership_binding_materialized );
      ( "selectedValueMembershipBindingKind",
        match selected_value_membership_binding with
        | Some binding -> field_or_null "bindingKind" binding
        | None -> `Null );
      ( "selectedValueMembershipBindingInputKind",
        match selected_value_membership_binding with
        | Some binding -> field_or_null "inputKind" binding
        | None -> `Null );
      ( "selectedValueMembershipBindingInputType",
        match selected_value_membership_binding with
        | Some binding when selected_value_membership_binding_materialized ->
            field_or_null "compactType" binding
        | _ -> `Null );
      ( "selectedValueMembershipBindingInputFieldByteWidths",
        match selected_value_membership_binding with
        | Some binding when selected_value_membership_binding_materialized ->
            field_or_null "fieldByteWidths" binding
        | _ -> `Null );
      ( "selectedValueMembershipBindingVisibility",
        match selected_value_membership_binding with
        | Some binding -> field_or_null "visibility" binding
        | None -> `Null );
      ("selectedValueMembershipBindingBound", `Bool false);
      ( "selectedValueMembershipBindingSemanticBindingStatus",
        `String
          "blocked-official-selected-value-membership-binding-constraints-not-lowered"
      );
      ( "selectedValueMembershipBindingStatus",
        if selected_value_membership_binding_materialized then
          `String
            "adapter-selected-value-membership-binding-witness-input-materialized"
        else
          match selected_value_membership_binding with
        | Some binding -> field_or_null "status" binding
        | None ->
            `String "blocked-map-selected-value-membership-contract-missing"
      );
      ( "selectedValueMembershipBindingFailureCode",
        match selected_value_membership_binding with
        | Some binding -> field_or_null "failureCode" binding
        | None -> `Null );
      ("blockedByMapValidation", `Bool blocked_by_map_validation);
      ( "blockedBySelectedKeyValidation",
        `Bool blocked_by_selected_key_validation );
      ("promotionStatus", field_or_null "promotionStatus" evidence);
      ("payloadRedacted", `Bool true);
    ]

(* Lane M3/replay (2026-10-05): the transcriptOps replay section. A map
   replay input may carry the claimed queryLedgerState op program (the
   gathered-transcript JSON form parsed by Transcript_repr.of_json) so the
   claimed popeq value is validated against what the emitter actually
   binds — the entryArguments key and the ledgerSnapshots selected entry —
   instead of trusted. Absent transcriptOps keeps the standing behavior
   exactly (the map path stays fail-closed at proof semantics: the
   promotion statuses below stay blocked); the section never unlocks
   anything on its own. The programs are validated per mapLookupEvidence
   row, in evidence order: one claimed program per circuit map lookup. *)

let transcript_ops_section = "transcriptOps"

(* The execution and native emitters enumerate all ledger declarations in
   source order. A circuit's selected snapshots are only a subset of that
   layout, and replay order is caller-controlled. Resolve the cell from the
   live ABI's full declaration list, not either of those partial lists. *)
let replay_ledger_map_cell_index ~midnight_abi ~map_name =
  match assoc "declarationAbi" midnight_abi with
  | Some declaration_abi -> (
      match assoc "storage" declaration_abi with
      | Some (`List declarations)
        when List.for_all
               (fun declaration ->
                 match assoc_string "storage" declaration with
                 | Some ("working" | "ledger" | "witness" | "linkage") -> true
                 | _ -> false)
               declarations ->
          let ledger =
            List.filter
              (fun declaration -> assoc_string "storage" declaration = Some "ledger")
              declarations
          in
          let matches =
            List.mapi (fun index declaration -> (index, declaration)) ledger
            |> List.filter (fun (_, declaration) ->
                   match assoc_string "compactName" declaration with
                   | Some name ->
                       String.equal (normalized_replay_name name)
                         (normalized_replay_name map_name)
                   | None -> false)
          in
          (match matches with
          | [ (index, declaration) ]
            when index >= 0 && index <= 255
                 && assoc_string "boundaryKind" declaration = Some "map"
                 && (match assoc_string "compactType" declaration with
                    | Some typ -> String.starts_with ~prefix:"Map<" typ
                    | None -> false) -> Some index
          | _ -> None)
      | _ -> None)
  | None -> None

let replay_transcript_hex_bytes hex =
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

(* Minimal little-endian byte leaf of a magnitude (the gathered-transcript
   form: trailing zero bytes stripped, [[]] for zero). *)
let replay_transcript_minimal_leaf (magnitude : Z.t) =
  if Z.sign magnitude <= 0 then []
  else
    let rec loop rest acc =
      let q, r = Z.div_rem rest (Z.of_int 256) in
      let acc' = Z.to_int r :: acc in
      if Z.sign q > 0 then loop q acc' else List.rev acc'
    in
    loop magnitude []

(* The alignment atom width of one boundary row: exactByteLength when the
   boundary pins it, else the compact type (Bytes<N> / Uint<N> / Boolean /
   Field). This is the same width the emitter's transcript prologue pins
   per query (transcript_query_widths). *)
let replay_transcript_boundary_width boundary =
  match json_int_opt "exactByteLength" boundary with
  | Some width when width > 0 -> Some width
  | _ -> (
      match assoc_string "compactType" boundary with
      | Some compact_type -> (
          match bytes_length_of_compact_type compact_type with
          | Some width -> Some width
          | None -> (
              match uint_bits_of_compact_type compact_type with
              | Some bits when bits mod 8 = 0 -> Some (bits / 8)
              | _ ->
                  if String.equal compact_type "Boolean" then Some 1
                  else if String.equal compact_type "Field" then Some 32
                  else None))
      | None -> None)

(* AlignedValue of a replay value payload under its ABI boundary — the
   replay wire data converted to the transcript alignment the encoder
   consumes. Returns None when the payload/boundary pair has no transcript
   alignment (wrong domain, unknown width). *)
let replay_transcript_aligned_value boundary payload =
  let width () = replay_transcript_boundary_width boundary in
  match replay_boundary_kind boundary with
  | "bytes" -> (
      match (assoc "bytesHex" payload, width ()) with
      | Some (`String hex), Some width -> (
          match replay_transcript_hex_bytes hex with
          | Some bytes when List.length bytes = width ->
              Some { Transcript_repr.leaves = [ bytes ]; atoms = [ Bytes width ] }
          | _ -> None)
      | _ -> None)
  | "uint" | "field" -> (
      match (assoc "integer" payload, width ()) with
      | Some (`String integer), Some width -> (
          (* Full-width Z parse: OCaml ints are 63-bit, and an
             int_of_string failure here would silently SKIP the
             claimed-value check for large snapshots (M3 review F1). A
             well-formed integer string (guaranteed when the standing
             evidence checks are clean) always parses as Z. *)
          match (try Some (Z.of_string integer) with _ -> None) with
          | Some value when Z.sign value >= 0 ->
              Some
                {
                  Transcript_repr.leaves =
                    [ replay_transcript_minimal_leaf value ];
                  atoms = [ Bytes width ];
                }
          | _ -> None)
      | _ -> None)
  | "boolean" -> (
      match assoc "boolean" payload with
      | Some (`Bool value) ->
          Some
            {
              Transcript_repr.leaves = [ if value then [ 1 ] else [] ];
              atoms = [ Bytes 1 ];
            }
      | _ -> None)
  | _ -> None

(* Structural classification of a claimed program against the exec-IR step
   vocabulary (SCHEMA §3.1 / ANALYSIS §2.1 builders). The read shape's
   second Idx — the key disclosed as a path Value — is the defining map
   property; a scalar read carries exactly one Idx. *)
type replay_transcript_program_shape =
  | Transcript_map_read of {
      cell : Transcript_repr.aligned_value;
      key : Transcript_repr.aligned_value;
      claimed : Transcript_repr.aligned_value;
    }
  | Transcript_member of {
      cell : Transcript_repr.aligned_value;
      key : Transcript_repr.aligned_value;
      claimed : Transcript_repr.aligned_value;
    }
  | Transcript_map_insert of {
      cell : Transcript_repr.aligned_value;
      key : Transcript_repr.aligned_value;
      value : Transcript_repr.aligned_value;
    }
  | Transcript_scalar_read
  | Transcript_map_init
  | Transcript_unrecognized

let replay_transcript_single_value_path path =
  match path with
  | [ Transcript_repr.Value value ] -> Some value
  | _ -> None

let replay_transcript_program_shape ops =
  match ops with
  | [
      Transcript_repr.Dup 0;
      Idx { cached = false; push_path = false; path = field_path };
      Idx { cached = false; push_path = false; path = key_path };
      Popeq { cached = false; result = claimed };
    ] -> (
      match
        (replay_transcript_single_value_path field_path,
         replay_transcript_single_value_path key_path)
      with
      | Some cell, Some key -> Transcript_map_read { cell; key; claimed }
      | _ -> Transcript_unrecognized)
  | [
      Dup 0;
      Idx { cached = false; push_path = false; path = field_path };
      Push { storage = false; value = key };
      Member;
      Popeq { cached = true; result = claimed };
    ] -> (
      match replay_transcript_single_value_path field_path with
      | Some cell -> Transcript_member { cell; key; claimed }
      | None -> Transcript_unrecognized)
  | [
      Idx { cached = false; push_path = true; path = field_path };
      Push { storage = false; value = key };
      Push { storage = true; value };
      Ins { cached = false; n = 1 };
      Ins { cached = true; n = 1 };
    ] -> (
      match replay_transcript_single_value_path field_path with
      | Some cell -> Transcript_map_insert { cell; key; value }
      | None -> Transcript_unrecognized)
  | [
      Dup 0;
      Idx { cached = false; push_path = false; path = _ };
      Popeq { cached = false; result = _ };
    ] ->
      Transcript_scalar_read
  | [
      Push { storage = false; value = _ };
      Push { storage = true; value = { leaves = []; atoms = [] } };
      Ins { cached = false; n = 1 };
    ] ->
      Transcript_map_init
  | _ -> Transcript_unrecognized

(* Parse the top-level transcriptOps section: one op program per map
   lookup. Returns (programs, failures): [None] means the section is
   absent (standing behavior, no failures); a non-list section or a
   program count different from the evidence-row count fails every
   evidence row's name (unique_strings dedups). *)
let replay_transcript_programs ?(ledger_v9 = false)
    ~(fail : string -> string -> string) ~(row_names : string list)
    (replay_json : Yojson.Safe.t) :
    (Transcript_repr.op list, string) result list option * string list =
  (* The frozen replay route stays on the v2 line (proof-server 8.0.3), so
     v9 conformance is opt-in: ledger-v9 callers pass ledger_v9:true and
     any noop-0 / non-canonical / array-bound / backstop violation fails
     the row exactly like a malformed program. *)
  let fail_all code = row_names |> List.map (fun name -> fail name code) in
  match assoc transcript_ops_section replay_json with
  | None -> (None, [])
  | Some (`List programs) -> (
      let parsed =
        programs
        |> List.map (fun program ->
               (program, Transcript_repr.of_json ~ledger_v9 program))
      in
      let malformed =
        parsed
        |> List.filter_map (fun (_, result) ->
               match result with Error _ -> Some () | Ok _ -> None)
        |> List.length
      in
      if malformed > 0 then
        (None, fail_all "official-proof-runner-replay-transcript-ops-malformed")
      else if List.length programs <> List.length row_names then
        ( None,
          fail_all
            "official-proof-runner-replay-transcript-ops-lookup-count-mismatch"
        )
      else (Some (List.map (fun (_, result) -> result) parsed), []))
  | Some _ ->
      ( None,
        fail_all "official-proof-runner-replay-transcript-ops-not-array" )

(* Field-list equality through the encoder (Transcript_repr.value_fields):
   comparing encoded fields canonicalizes minimal-vs-padded leaves — the
   encoder pads to the atom width — so the claimed program and the
   replay's own wire data are compared at exactly the granularity the
   circuit's transcript constants bind. *)
let replay_transcript_value_fields_equal left right =
  match
    (try
       Some (Transcript_repr.value_fields left, Transcript_repr.value_fields right)
     with Invalid_argument _ -> None)
  with
  | Some (left_fields, right_fields) ->
      List.length left_fields = List.length right_fields
      && List.for_all2 Z.equal left_fields right_fields
  | None -> false

(* Per-evidence-row validation of one claimed program. The expected key is
   the replay's own entryArguments selected-key row; the expected claimed
   value is the replay's own ledgerSnapshots matched-entry value under the
   evidence's selected-value boundary. Prerequisite failures (missing key
   row, no matched entry) skip the corresponding check — those already
   fail the input through the standing evidence validation — and the
   returned flags record which semantic checks actually ran. *)
let replay_transcript_program_failures ?(ledger_v9 = false)
    ?(expected_key_unverifiable = false)
    ?(expected_claimed_unverifiable = false)
    ~(fail : string -> string -> string)
    ~map_name (program : (Transcript_repr.op list, string) result)
    ~expected_cell:(expected_cell : Transcript_repr.aligned_value option)
    ~expected_key:(expected_key : Transcript_repr.aligned_value option)
    ~expected_claimed :
    (Transcript_repr.aligned_value option * bool * bool) * string list =
  match program with
  | Error _ ->
      ( (None, false, false),
        [
          fail map_name
            "official-proof-runner-replay-transcript-ops-malformed";
        ] )
  | Ok ops -> (
      (* Encodability first: the claimed opcode sequence must be encodable
         by the field_repr table (ranges, path lengths, byte domains). *)
      match
        (try Some (Transcript_repr.encode ops) with Invalid_argument _ -> None)
      with
      | None ->
          ( (None, false, false),
            [
              fail map_name
                "official-proof-runner-replay-transcript-ops-vocabulary-mismatch";
            ] )
      | Some _encoded -> (
          (* ledger-v9 conformance on the parsed program (opt-in): noop
             counts, canonical fields, the array bound, and the
             public-input backstop. Violations fail the row before the
             shape checks run. *)
          let v9_failures =
            if not ledger_v9 then []
            else
              match
                (try
                   Transcript_repr.validate_transcript_for_ledger_v9 ops;
                   None
                 with Invalid_argument _ ->
                   Some
                     (fail map_name
                        "official-proof-runner-replay-transcript-ops-ledger-v9-conformance"))
              with
              | None -> []
              | Some failure -> [ failure ]
          in
          if v9_failures <> [] then ((None, false, false), v9_failures)
          else (
          match replay_transcript_program_shape ops with
          | Transcript_map_read { cell; key; claimed } -> (
              let cell_failures =
                match expected_cell with
                | None ->
                    [ fail map_name
                        "official-proof-runner-replay-transcript-ops-cell-binding-missing" ]
                | Some expected
                  when not (replay_transcript_value_fields_equal cell expected) ->
                    [ fail map_name
                        "official-proof-runner-replay-transcript-ops-cell-mismatch" ]
                | Some _ -> []
              in
              let key_checked = Option.is_some expected_key in
              let key_failures =
                match expected_key with
                | Some expected
                  when not (replay_transcript_value_fields_equal key expected) ->
                    [
                      fail map_name
                        "official-proof-runner-replay-transcript-ops-key-mismatch";
                    ]
                | Some _ -> []
                | None when expected_key_unverifiable ->
                    [
                      fail map_name
                        "official-proof-runner-replay-transcript-ops-key-unverifiable";
                    ]
                | None -> []
              in
              let claim_checked = Option.is_some expected_claimed in
              let claimed_failures =
                match expected_claimed with
                | Some expected
                  when not (replay_transcript_value_fields_equal claimed expected)
                  ->
                    [
                      fail map_name
                        "official-proof-runner-replay-transcript-ops-claimed-value-mismatch";
                    ]
                | Some _ -> []
                | None when expected_claimed_unverifiable ->
                    (* Standing checks passed but the selected-value
                       boundary has no transcript alignment (non-scalar or
                       unknown kind): fail closed instead of silently
                       skipping claimed-value verification. *)
                    [
                      fail map_name
                        "official-proof-runner-replay-transcript-ops-claimed-value-unverifiable";
                    ]
                | None -> []
              in
              ( (Some claimed, key_checked, claim_checked),
                cell_failures @ key_failures @ claimed_failures ))
          | _ ->
              (* A member/insert/init/scalar program in a ledger-map-lookup
                 evidence row is outside this circuit's op vocabulary. *)
              ( (None, false, false),
                [
                  fail map_name
                    "official-proof-runner-replay-transcript-ops-vocabulary-mismatch";
                ] ))))

let replay_map_lookup_evidence_validation ?midnight_abi ~proof_semantic_spoofed
    ?(ledger_v9 = false) (adapter_row : Yojson.Safe.t)
    (replay_json : Yojson.Safe.t) =
  let section = "mapLookupEvidence" in
  let fail name code = replay_failure ~section ~name code in
  let entry_rows = assoc_list "entryArguments" replay_json in
  let ledger_rows = assoc_list "ledgerSnapshots" replay_json in
  let ledger_boundaries = assoc_list "ledgerSnapshots" adapter_row in
  let evidence_rows = assoc_list "mapLookupEvidence" adapter_row in
  let evidence_row_names =
    evidence_rows
    |> List.map (fun evidence ->
           Option.value (map_lookup_evidence_name evidence)
             ~default:"<unnamed-map>")
  in
  (* Lane M3/replay: parse the claimed transcriptOps programs once; the
     count must match the evidence rows (one program per map lookup).
     ledger_v9:true additionally enforces the v9 conformance bundle
     (noop/canonical/array/backstop) at parse time. *)
  let transcript_programs, transcript_section_failures =
    replay_transcript_programs ~ledger_v9 ~fail
      ~row_names:evidence_row_names replay_json
  in
  List.mapi
    (fun evidence_index evidence ->
         let map_name =
           Option.value (map_lookup_evidence_name evidence) ~default:"<unnamed-map>"
         in
         (* None = section absent (or section-level failure already
            recorded): no per-row semantic checks, standing behavior. *)
         let claimed_program =
           match (transcript_section_failures, transcript_programs) with
           | _ :: _, _ | _, None -> None
           | [], Some programs -> List.nth_opt programs evidence_index
         in
         let proof_contract_failures =
           map_lookup_evidence_contract_failures ~map_name evidence
         in
         let selected_key_compact = map_lookup_selected_key_compact evidence in
         let map_snapshot =
           replay_row_by_key ~section:"ledgerSnapshots" ledger_rows map_name
         in
         let map_boundary =
           replay_row_by_key ~section:"ledgerSnapshots" ledger_boundaries
             map_name
         in
         let selected_key_row =
           Option.bind selected_key_compact
             (replay_row_by_key ~section:"entryArguments" entry_rows)
         in
         let selected_key_boundary =
           map_lookup_selected_key_boundary evidence
         in
         let selected_key_failures =
           match (selected_key_compact, selected_key_row, selected_key_boundary) with
           | None, _, _ ->
               [
                 fail map_name
                   "official-proof-runner-replay-map-lookup-selected-key-boundary-missing";
               ]
           | Some selected_key_name, None, _ ->
               [
                 fail map_name
                   "official-proof-runner-replay-map-lookup-selected-key-not-found";
                 fail selected_key_name
                   "official-proof-runner-replay-map-lookup-selected-key-not-materialized";
               ]
           | Some selected_key_name, Some row, Some boundary ->
               replay_value_validation_failures_named ~section:"entryArguments"
                 ~name:selected_key_name boundary row
           | Some _, Some _, None ->
               [
                 fail map_name
                   "official-proof-runner-replay-map-lookup-selected-key-boundary-missing";
               ]
         in
         let map_validation_failures =
           match (map_boundary, map_snapshot) with
           | Some boundary, Some row ->
               replay_value_validation_failures_named ~section:"ledgerSnapshots"
                 ~name:map_name boundary row
           | _ -> []
         in
         let map_lookup_failures =
           (match map_snapshot with
           | Some _ -> []
           | None ->
               [
                 fail map_name
                   "official-proof-runner-replay-map-lookup-snapshot-not-found";
               ])
           @
           (match map_boundary with
           | Some _ -> []
           | None ->
               [
                 fail map_name
                   "official-proof-runner-replay-map-lookup-boundary-not-found";
               ])
         in
         let selected_key_fingerprint =
           match (selected_key_row, selected_key_boundary, selected_key_failures) with
           | Some row, Some boundary, [] -> replay_key_fingerprint boundary row
           | _ -> None
         in
         let key_fingerprint_failure =
           match (selected_key_row, selected_key_boundary, selected_key_failures) with
           | Some _, Some _, [] when selected_key_fingerprint = None ->
               [
                 fail map_name
                   "official-proof-runner-replay-map-lookup-selected-key-unfingerprintable";
               ]
           | _ -> []
         in
         let matched_entry =
           match (map_boundary, map_snapshot, selected_key_fingerprint) with
           | Some boundary, Some row, Some fingerprint
             when map_validation_failures = [] ->
               map_entries_with_key_fingerprints ~section:"ledgerSnapshots"
                 ~map_name boundary row
               |> List.find_opt (fun (entry_fingerprint, _entry) ->
                      String.equal entry_fingerprint fingerprint)
               |> Option.map snd
           | _ -> None
         in
         let membership_failures =
           match
             ( map_boundary,
               map_snapshot,
               selected_key_row,
               selected_key_fingerprint,
               map_validation_failures )
           with
           | Some _, Some _, Some _, Some _, [] when matched_entry = None ->
               [
                 fail map_name
                   "official-proof-runner-replay-map-lookup-key-not-found";
               ]
           | _ -> []
         in
         let selected_value_boundary =
           map_lookup_evidence_selected_value_boundary evidence
         in
         let map_value_boundary =
           Option.bind map_boundary (fun boundary ->
               map_component_boundary boundary "value")
         in
         let selected_value_boundary_status, selected_value_boundary_failures =
           match (selected_value_boundary, map_value_boundary) with
           | Some selected_boundary, Some map_value_boundary ->
               if
                 map_lookup_boundaries_semantically_match selected_boundary
                   map_value_boundary
               then ("selected-value-boundary-matches-map-value", [])
               else
                 ( "blocked-selected-value-boundary-mismatch",
                   [
                     fail (map_name ^ ".selectedValue")
                       "official-proof-runner-replay-map-lookup-selected-value-boundary-mismatch";
                   ] )
           | None, _ when Option.is_some matched_entry ->
               ("blocked-selected-value-boundary-missing", [])
           | None, _ -> ("blocked-selected-value-boundary-unavailable", [])
           | Some _, None ->
               ( "blocked-map-value-boundary-unavailable",
                 [
                   fail (map_name ^ ".selectedValue")
                     "official-proof-runner-replay-map-lookup-selected-value-boundary-mismatch";
                 ] )
         in
         let selected_value_failures =
           match selected_value_boundary_failures with
           | _ :: _ as failures -> failures
           | [] -> (
               match (matched_entry, selected_value_boundary) with
               | Some (`Assoc _ as entry), Some value_boundary -> (
                   match assoc "value" entry with
                   | Some value_payload ->
                       replay_value_validation_failures_named ~section
                         ~name:(map_name ^ ".selectedValue")
                         (replay_boundary_named (map_name ^ ".selectedValue")
                            value_boundary)
                         value_payload
                   | None ->
                       [
                         fail (map_name ^ ".selectedValue")
                           "official-proof-runner-replay-map-lookup-selected-value-missing";
                       ])
               | Some _, None ->
                   [
                     fail (map_name ^ ".selectedValue")
                       "official-proof-runner-replay-map-lookup-selected-value-boundary-missing";
                   ]
               | Some _, Some _ ->
                   [
                     fail (map_name ^ ".selectedValue")
                       "official-proof-runner-replay-map-lookup-selected-entry-invalid";
                   ]
               | None, _ -> [])
         in
         let selected_entry_commitment_material =
           if selected_value_failures = [] then
             selected_entry_commitment_material ~map_name
               ~selected_key_fingerprint ~matched_entry
               ~value_boundary:selected_value_boundary
           else None
         in
         let selected_entry_material_mismatch_failures =
           replay_supplied_selected_entry_material_mismatch_failures ~map_name
             ~selected_entry_commitment_material replay_json
         in
         let map_snapshot_commitment =
           match (map_boundary, map_snapshot, map_validation_failures) with
           | Some boundary, Some row, [] ->
               map_snapshot_commitment ~section:"ledgerSnapshots" ~map_name
                 boundary row
           | _ -> None
         in
         let selected_value_present =
           match matched_entry with
           | Some (`Assoc _ as entry) -> Option.is_some (assoc "value" entry)
           | _ -> false
         in
         let snapshot_proof_input_rows =
           match
             ( map_snapshot_commitment,
               map_lookup_snapshot_commitment_contract evidence )
           with
           | ( Some (digest, algorithm, entry_count),
               Some snapshot_commitment )
             when map_validation_failures = [] ->
               [
                 derived_map_lookup_snapshot_proof_input_row
                   ~snapshot_commitment ~map_name
                   ~commitment_digest:(Some digest)
                   ~commitment_algorithm:(Some algorithm)
                   ~entry_count:(Some entry_count)
                   ~status:
                     "adapter-map-snapshot-commitment-bound-as-redacted-proof-input";
               ]
           | _ -> []
         in
         let selected_entry_proof_input_rows =
           match
             ( selected_entry_commitment_material,
               map_lookup_selected_entry_commitment_contract evidence )
           with
           | Some (digest, algorithm), Some selected_entry_commitment ->
               [
                 derived_map_lookup_selected_entry_proof_input_row
                   ~selected_entry_commitment ~map_name
                   ~selected_key_compact ~material_digest:(Some digest)
                   ~material_digest_algorithm:(Some algorithm)
                   ~status:
                     "adapter-selected-entry-material-bound-as-redacted-proof-input";
               ]
           | _ -> []
         in
         let membership_proof_input_rows =
           match
             ( map_lookup_membership_proof_contract evidence,
               map_snapshot_commitment,
               selected_entry_commitment_material,
               selected_entry_proof_input_rows )
           with
           | Some membership_proof, Some _, Some _, _ :: _ ->
               [
                 derived_map_lookup_membership_proof_input_row
                   ~membership_proof ~map_name ~selected_key_compact
                   ~snapshot_commitment_bound:true
                   ~selected_entry_commitment_bound:true
                   ~status:
                     "adapter-membership-proof-witness-input-materialized";
               ]
           | _ -> []
         in
         let selected_value_payload =
           match matched_entry with
           | Some (`Assoc _ as entry) -> assoc "value" entry
           | _ -> None
         in
         let selected_value_proof_input_rows =
           match
             ( map_lookup_selected_value_membership_binding_contract evidence,
               selected_value_boundary,
               selected_value_payload,
               selected_value_failures )
           with
           | ( Some selected_value_membership_binding,
               Some selected_value_boundary,
               Some selected_value_payload,
               [] ) ->
               let selected_value_digest =
                 replay_value_fingerprint selected_value_boundary
                   selected_value_payload
                 |> Option.map semantic_value_digest
               in
               [
                 derived_map_lookup_selected_value_proof_input_row
                   ~selected_value_membership_binding
                   ~selected_value_boundary ~map_name ~selected_key_compact
                   ~selected_value_digest
                   ~selected_value_digest_algorithm:
                     (Some semantic_value_digest_algorithm)
                   ~status:
                     "adapter-selected-value-bound-as-redacted-proof-input";
               ]
           | _ -> []
         in
         let selected_value_membership_binding_input_rows =
           match
             ( map_lookup_selected_value_membership_binding_contract evidence,
               membership_proof_input_rows,
               selected_entry_proof_input_rows,
               selected_value_proof_input_rows )
           with
           | ( Some selected_value_membership_binding,
               _ :: _,
               _ :: _,
               _ :: _ ) ->
               [
                 derived_map_lookup_selected_value_membership_binding_input_row
                   ~selected_value_membership_binding ~map_name
                   ~selected_key_compact
                   ~selected_value_proof_input_bound:true
                   ~selected_entry_commitment_bound:true
                   ~membership_proof_input_bound:true
                   ~status:
                     "adapter-selected-value-membership-binding-witness-input-materialized";
               ]
           | _ -> []
         in
         (* Lane M3/replay: validate the claimed transcript op program
            against the replay's own wire data (never trust the claim).
            The expected key/claimed-value alignments are only computable
            when the standing evidence checks are clean; otherwise those
            failures already fail the input and the checks are skipped. *)
         let expected_transcript_key =
           match
             (selected_key_row, selected_key_boundary, selected_key_failures)
           with
           | Some row, Some boundary, [] -> (
               match assoc "value" row with
               | Some payload ->
                   replay_transcript_aligned_value boundary payload
               | None -> None)
           | _ -> None
         in
         let expected_transcript_claimed =
           match
             ( selected_value_boundary,
               selected_value_payload,
               selected_value_failures )
           with
           | Some boundary, Some payload, [] ->
               replay_transcript_aligned_value boundary payload
           | _ -> None
         in
         (* Prerequisite-clean but alignment-less key/claimed boundaries
            (non-scalar or unknown boundary kinds) are unverifiable: the
            claimed-program check must fail closed on them rather than
            report an unchecked status. When prerequisites are unclean the
            standing failures already fail the row and the skip is sound. *)
         let transcript_key_unverifiable =
           (match
              (selected_key_row, selected_key_boundary, selected_key_failures)
            with
           | Some _, Some _, [] -> expected_transcript_key = None
           | _ -> false)
         in
         let transcript_claimed_unverifiable =
           (match
              ( selected_value_boundary,
                selected_value_payload,
                selected_value_failures )
            with
           | Some _, Some _, [] -> expected_transcript_claimed = None
           | _ -> false)
         in
         let transcript_row_failures, transcript_ops_status =
           match claimed_program with
           | None -> ([], "absent")
           | Some program -> (
               let (_claimed, key_checked, claim_checked), failures =
                 let expected_cell =
                   Option.bind midnight_abi (fun abi ->
                       Option.map Transcript_repr.field_index_value
                         (replay_ledger_map_cell_index ~midnight_abi:abi ~map_name))
                 in
                 replay_transcript_program_failures ~ledger_v9
                   ~expected_key_unverifiable:transcript_key_unverifiable
                   ~expected_claimed_unverifiable:transcript_claimed_unverifiable
                   ~fail
                   ~map_name program ~expected_cell
                   ~expected_key:expected_transcript_key
                   ~expected_claimed:expected_transcript_claimed
               in
               let status =
                 match failures with
                 | [] ->
                     if key_checked && claim_checked then "validated-map-read"
                     else if key_checked then
                       "map-read-key-checked-claim-unchecked"
                     else if claim_checked then
                       "map-read-claim-checked-key-unchecked"
                     else "map-read-shape-unchecked"
                 | _ -> (
                     let code_of failure =
                       match String.index_opt failure ':' with
                       | Some i -> String.sub failure 0 i
                       | None -> failure
                     in
                     let prefix = "official-proof-runner-replay-transcript-ops-" in
                     match
                       List.map code_of failures
                       |> List.find_opt (fun code ->
                              String.length code > String.length prefix
                              && String.sub code 0 (String.length prefix) = prefix)
                     with
                     | Some code ->
                         String.sub code (String.length prefix)
                           (String.length code - String.length prefix)
                     | None -> "invalid")
               in
               (failures, status))
         in
         let evidence_row =
           (* Lane M3/replay: the transcriptOps status is appended at the
              call site so the exported row builder keeps its frozen
              signature (backend.mli is not touched by this change). *)
           match
             redacted_map_lookup_evidence_row_json evidence ~map_name
               ~selected_key_compact
               ~map_snapshot_present:(Option.is_some map_snapshot)
               ~selected_key_present:(Option.is_some selected_key_row)
               ~membership_matched:(Option.is_some matched_entry)
               ~selected_value_present
               ~blocked_by_map_validation:(map_validation_failures <> [])
               ~blocked_by_selected_key_validation:(selected_key_failures <> [])
               ~selected_value_boundary_status ~proof_semantic_spoofed
               ~map_snapshot_commitment
               ~selected_entry_commitment_material
           with
           | `Assoc fields ->
               `Assoc
                 (fields @ [ ("transcriptOpsStatus", `String transcript_ops_status) ])
           | row -> row
         in
         ( selected_key_failures @ map_validation_failures @ map_lookup_failures
           @ key_fingerprint_failure @ membership_failures
           @ selected_value_failures @ selected_entry_material_mismatch_failures
           @ proof_contract_failures @ transcript_section_failures
           @ transcript_row_failures,
           [ evidence_row ] @ snapshot_proof_input_rows
           @ selected_entry_proof_input_rows @ membership_proof_input_rows
           @ selected_value_proof_input_rows
           @ selected_value_membership_binding_input_rows ))
    evidence_rows
  |> List.split
  |> fun (failures, rows) -> (List.concat failures, List.concat rows)

type official_replay_input_validation_result = {
  replay_input_path : string option;
  replay_input_circuit : string option;
  replay_input_valid : bool;
  replay_input_status : string;
  replay_input_failures : string list;
  replay_input_json : Yojson.Safe.t;
}

type official_replay_input_expansion = {
  expanded_replay_input_paths : string list;
  replay_input_expansion_status : string;
  replay_input_expansion_failures : string list;
  replay_input_expansion_json : Yojson.Safe.t;
  replay_input_expansion_is_bundle : bool;
}

type official_verified_replay_run = {
  verified_replay_circuit : string;
  verified_replay_input_path : string;
  verified_replay_input_validation : Yojson.Safe.t;
  verified_replay_invocation : Yojson.Safe.t;
  verified_replay_proof_output : Yojson.Safe.t;
  verified_replay_verification_output : Yojson.Safe.t;
  verified_replay_verifier_result : Yojson.Safe.t;
  verified_replay_output_validation : Yojson.Safe.t;
}

let replay_bundle_safe_name index replay_json =
  let base =
    match assoc_string "circuit" replay_json with
    | Some circuit -> normalized_replay_name circuit
    | None -> Printf.sprintf "replay_%03d" index
  in
  let safe =
    String.map
      (fun ch ->
        match ch with
        | 'a' .. 'z' | '0' .. '9' | '_' -> ch
        | _ -> '_')
      base
  in
  if String.trim safe = "" then Printf.sprintf "replay_%03d" index else safe

let replay_bundle_member_with_defaults bundle_json member_json =
  match member_json with
  | `Assoc fields ->
      let has_field name =
        List.exists (fun (field, _value) -> String.equal field name) fields
      in
      let add_if_missing name value fields =
        if has_field name then fields else (name, value) :: fields
      in
      fields
      |> add_if_missing "format"
             (`String Official_external_contract.replay_input_schema_format)
      |> add_if_missing "version" (field_or_null "version" bundle_json)
      |> add_if_missing "target" (field_or_null "target" bundle_json)
      |> add_if_missing "contract" (field_or_null "contract" bundle_json)
      |> add_if_missing "backendMode" (field_or_null "backendMode" bundle_json)
      |> add_if_missing "midnightAbiDigest"
           (field_or_null "midnightAbiDigest" bundle_json)
      |> add_if_missing "proofArtifactIndexDigest"
           (field_or_null "proofArtifactIndexDigest" bundle_json)
      |> fun fields -> `Assoc (List.rev fields)
  | _ -> member_json

let official_replay_input_expansion_json ~input_path ~status ~is_bundle
    ~expanded_paths ~failures =
  `Assoc
    [
      ( "format",
        `String "cabol-official-proof-runner-replay-input-expansion" );
      ("version", `Int 1);
      ("target", `String "MIDNIGHT-ZKIR-V1");
      ("inputPath", `String input_path);
      ("inputFile", absolute_file_status_json input_path);
      ("bundleInput", `Bool is_bundle);
      ("status", `String status);
      ("valid", `Bool (failures = []));
      ("expandedReplayInputPaths", string_list_json expanded_paths);
      ("expandedReplayInputCount", `Int (List.length expanded_paths));
      ("failures", string_list_json failures);
      ( "redactionPolicy",
        `String "bundle-member-payloads-written-to-generated-replay-files-v1" );
    ]

let official_replay_input_expansion ~output_dir replay_input_path =
  let single status failures =
    {
      expanded_replay_input_paths = [ replay_input_path ];
      replay_input_expansion_status = status;
      replay_input_expansion_failures = failures;
      replay_input_expansion_is_bundle = false;
      replay_input_expansion_json =
        official_replay_input_expansion_json ~input_path:replay_input_path
          ~status ~is_bundle:false ~expanded_paths:[ replay_input_path ]
          ~failures;
    }
  in
  try
    let replay_json = Yojson.Safe.from_file replay_input_path in
    if not (json_string_equals "format" "cabol-midnight-replay-input-bundle" replay_json)
    then single "single-replay-input" []
    else
      let replay_rows, replay_section_failures =
        match assoc "replays" replay_json with
        | Some (`List rows) -> (rows, [])
        | Some _ ->
            ( [],
              [ "official-proof-runner-replay-bundle-replays-not-array" ] )
        | None ->
            ( [], [ "official-proof-runner-replay-bundle-replays-missing" ] )
      in
      let row_shape_failures =
        replay_rows
        |> List.mapi (fun index row ->
               match row with
               | `Assoc _ -> []
               | _ ->
                   [
                     Printf.sprintf
                       "official-proof-runner-replay-bundle-row-not-object:replays:%d"
                       (index + 1);
                   ])
        |> List.concat
      in
      let top_failures =
        [
          ( json_int_opt "version" replay_json = Some 1,
            "official-proof-runner-replay-bundle-version-mismatch" );
          ( json_string_equals "target" "MIDNIGHT-ZKIR-V1" replay_json,
            "official-proof-runner-replay-bundle-target-mismatch" );
          ( json_string_equals "backendMode"
              (backend_mode_name Official_direct_zkir)
              replay_json,
            "official-proof-runner-replay-bundle-backend-mode-mismatch" );
        ]
        |> failure_list_from_checks
      in
      let empty_failures =
        if replay_rows = [] then
          [ "official-proof-runner-replay-bundle-replays-empty" ]
        else []
      in
      let failures =
        unique_strings
          (top_failures @ replay_section_failures @ row_shape_failures
         @ empty_failures)
      in
      if failures <> [] then
        {
          expanded_replay_input_paths = [];
          replay_input_expansion_status = "replay-bundle-validation-failed";
          replay_input_expansion_failures = failures;
          replay_input_expansion_is_bundle = true;
          replay_input_expansion_json =
            official_replay_input_expansion_json ~input_path:replay_input_path
              ~status:"replay-bundle-validation-failed" ~is_bundle:true
              ~expanded_paths:[] ~failures;
        }
      else
        let expanded_paths =
          replay_rows
          |> List.mapi (fun index row ->
                 let member =
                   replay_bundle_member_with_defaults replay_json row
                 in
                 let safe_name = replay_bundle_safe_name (index + 1) member in
                 let relative_path =
                   Printf.sprintf
                     "direct-zkir/official/replay-inputs/%03d-%s.json"
                     (index + 1) safe_name
                 in
                 let path = Filename.concat output_dir relative_path in
                 write_file path (Midnight_ir.pp_json member);
                 path)
        in
        {
          expanded_replay_input_paths = expanded_paths;
          replay_input_expansion_status = "replay-bundle-expanded";
          replay_input_expansion_failures = [];
          replay_input_expansion_is_bundle = true;
          replay_input_expansion_json =
            official_replay_input_expansion_json ~input_path:replay_input_path
              ~status:"replay-bundle-expanded" ~is_bundle:true
              ~expanded_paths ~failures:[];
        }
  (* M53: the blanket catch degraded ANY exception — including internal
     bugs — into "treat as a single replay input". Only the two causes
     that legitimately mean "not a (readable) bundle" fall back now:
     unparseable JSON and an unreadable/missing file. Everything else
     propagates. *)
  with
  | Yojson.Json_error _ -> single "single-replay-input" []
  | Sys_error _ -> single "single-replay-input" []

let official_verified_replay_run_summary_json run =
  `Assoc
    [
      ("circuit", `String run.verified_replay_circuit);
      ("replayInputPath", `String run.verified_replay_input_path);
      ("replayInputValidation", run.verified_replay_input_validation);
      ("proofRunnerInvocation", run.verified_replay_invocation);
      ("proofOutput", run.verified_replay_proof_output);
      ("verificationOutput", run.verified_replay_verification_output);
      ("verifierResult", run.verified_replay_verifier_result);
      ("proofRunnerOutputValidation", run.verified_replay_output_validation);
    ]

(* ledger-v9 replay conformance follows the selected era: v3/v9 era
   selection activates the transcript bundle on the production replay
   path, while the frozen v2/v8 line keeps the historical behavior. *)
let ledger_v9_of_env () =
  match Official_external_contract.version_selection_of_env () with
  | Ok selection ->
      selection.Official_external_contract.sel_ir_major = 3
  | Error _ -> false

let official_replay_input_validation_json ~requested_official ~output_dir
    ~midnight_abi ~proof_artifacts_file
    ?(ledger_v9 = ledger_v9_of_env ())
    ~replay_input_path () =
  let file_status =
    match replay_input_path with
    | None -> `Null
    | Some path -> absolute_file_status_json path
  in
  let contract = assoc_string "contract" midnight_abi in
  let not_valid ~status ~circuit ~failures ~message
      ?(top_level_shape_status = "not-run") ?(replay_json = `Null) () =
    let machine_diagnostics =
      replay_validation_machine_diagnostics ~status ~contract ~circuit
        ~replay_input_path ~file_status failures
    in
    {
      replay_input_path;
      replay_input_circuit = circuit;
      replay_input_valid = false;
      replay_input_status = status;
      replay_input_failures = failures;
      replay_input_json =
        `Assoc
          [
            ("format", `String "cabol-official-proof-runner-replay-input-validation");
            ("version", `Int 1);
            ("target", `String "MIDNIGHT-ZKIR-V1");
            ("requestedOfficial", `Bool requested_official);
            ("status", `String status);
            ("valid", `Bool false);
            ("replayInputPath", option_string_json replay_input_path);
            ("replayInputFile", file_status);
            ("replayInputCircuit", option_string_json circuit);
            ("topLevelShapeStatus", `String top_level_shape_status);
            ("replayInputPayload", replay_json);
            ("payloadRedacted", `Bool true);
            ("failures", string_list_json failures);
            ("machineDiagnostics", `List machine_diagnostics);
            ("machineDiagnosticCount", `Int (List.length machine_diagnostics));
            ("message", `String message);
          ];
    }
  in
  if not requested_official then
    not_valid ~status:"not-requested" ~circuit:None ~failures:[]
      ~message:"Replay input validation was not requested for this backend mode."
      ()
  else
    match replay_input_path with
    | None ->
        not_valid ~status:"not-supplied" ~circuit:None
          ~failures:[ "official-proof-runner-replay-inputs-not-supplied" ]
          ~message:
            "No official proof-runner replay input artifact was supplied."
          ()
    | Some path ->
        if not (Sys.file_exists path) then
          not_valid ~status:"missing-file" ~circuit:None
            ~failures:[ "official-proof-runner-replay-input-file-missing" ]
            ~message:"The configured proof-runner replay input file is missing."
            ()
        else if absolute_file_size path = Some 0 then
          not_valid ~status:"empty-file" ~circuit:None
            ~failures:[ "official-proof-runner-replay-input-file-empty" ]
            ~message:"The configured proof-runner replay input file is empty."
            ()
        else
          (* DEF-E-14: only the JSON parse itself may downgrade this row to
             "invalid-json" (M53 law, cf. official_replay_input_expansion):
             an internal bug inside the validation body must propagate
             instead of masquerading as a malformed replay input. *)
          (match
             (try Ok (Yojson.Safe.from_file path) with
             | Yojson.Json_error msg -> Error msg
             | Sys_error msg -> Error msg)
           with
           | Error msg ->
               not_valid ~status:"invalid-json" ~circuit:None
                 ~top_level_shape_status:"replay-top-level-unparseable"
                 ~replay_json:
                   (`Assoc
                     [
                       ( "topLevelShapeStatus",
                         `String "replay-top-level-unparseable" );
                       ("payloadRedacted", `Bool true);
                     ])
                 ~failures:[ "official-proof-runner-replay-input-invalid-json" ]
                 ~message:
                   (Printf.sprintf
                      "The configured proof-runner replay input file is not valid JSON: %s"
                      msg)
                 ()
           | Ok replay_json ->
            match replay_json with
            | `Assoc _ ->
            let circuit = assoc_string "circuit" replay_json in
            let contract = assoc_string "contract" midnight_abi in
            let input_adapter = field_or_null "inputAdapterContract" midnight_abi in
            let adapter_rows = assoc_list "circuits" input_adapter in
            let adapter_row =
              match circuit with
              | None -> None
              | Some circuit_name ->
                  adapter_rows
                  |> List.find_opt (fun row ->
                         match assoc_string "compactName" row with
                         | Some compact_name ->
                             String.equal
                               (normalized_replay_name compact_name)
                               (normalized_replay_name circuit_name)
                         | None -> false)
            in
            let canonical_circuit =
              match adapter_row with
              | Some row -> (
                  match assoc_string "compactName" row with
                  | Some compact_name -> Some compact_name
                  | None -> circuit)
              | None -> circuit
            in
            let top_failures =
              ([
                ( json_string_equals "format" "cabol-midnight-replay-input"
                    replay_json,
                  "official-proof-runner-replay-format-mismatch" );
                ( json_int_opt "version" replay_json = Some 1,
                  "official-proof-runner-replay-version-mismatch" );
                ( json_string_equals "target" "MIDNIGHT-ZKIR-V1" replay_json,
                  "official-proof-runner-replay-target-mismatch" );
                ( json_string_equals "backendMode"
                    (backend_mode_name Official_direct_zkir)
                    replay_json,
                  "official-proof-runner-replay-backend-mode-mismatch" );
              ]
              |> failure_list_from_checks)
              @
              (match contract with
              | Some expected when json_string_equals "contract" expected replay_json ->
                  []
              | Some _ -> [ "official-proof-runner-replay-contract-mismatch" ]
              | None -> [ "official-proof-runner-replay-abi-contract-missing" ])
              @
              (match circuit, adapter_row with
              | None, _ -> [ "official-proof-runner-replay-circuit-missing" ]
              | Some _, Some _ -> []
              | Some _circuit, None ->
                  [ "official-proof-runner-replay-circuit-not-in-abi" ])
            in
            let section_shape_results =
              replay_required_sections
              |> List.map (replay_section_shape_row replay_json)
            in
            let section_shape_failures =
              section_shape_results
              |> List.concat_map (fun (failures, _rows, _shape) -> failures)
            in
            let proof_semantic_spoof_failures =
              replay_proof_semantic_spoof_failures replay_json
            in
            let proof_semantic_spoof_rows =
              replay_proof_semantic_spoof_rows replay_json
            in
            let section_shape_rows =
              section_shape_results
              |> List.map (fun (_failures, _rows, shape) -> shape)
            in
            let replay_rows_for_section section =
              section_shape_results
              |> List.find_map (fun (failures, rows, shape) ->
                     match assoc_string "section" shape with
                     | Some candidate when String.equal candidate section ->
                         Some (failures, rows)
                     | _ -> None)
              |> Option.value ~default:([], [])
            in
            let digest_failures =
              let check_digest field current_digests failure =
                match field_or_null field replay_json with
                | `Null -> []
                | `String expected ->
                    if
                      List.exists
                        (function
                          | Some actual -> String.equal expected actual
                          | None -> false)
                        current_digests
                    then []
                    else if List.exists Option.is_some current_digests then
                      [ failure ]
                    else [ failure ^ ":missing-current-digest" ]
                | _ -> [ failure ]
              in
              check_digest "midnightAbiDigest"
                [
                  artifact_digest ~output_dir midnight_abi_artifact_name;
                  artifact_sha256_digest ~output_dir midnight_abi_artifact_name;
                ]
                "official-proof-runner-replay-abi-digest-mismatch"
              @ check_digest "proofArtifactIndexDigest"
                  [
                    absolute_file_digest proof_artifacts_file;
                    absolute_file_sha256_digest proof_artifacts_file;
                  ]
                  "official-proof-runner-replay-proof-artifact-digest-mismatch"
            in
            let section_failures, redacted_rows =
              match adapter_row with
              | None -> ([], [])
              | Some row ->
                  let validate section =
                    match replay_rows_for_section section with
                    | [], replay_rows ->
                        replay_section_validation ~section
                          ~expected_rows:(assoc_list section row)
                          replay_rows
                    | failures, _rows -> (failures, [])
                  in
                  let entry_failures, entry_rows = validate "entryArguments" in
                  let ledger_failures, ledger_rows = validate "ledgerSnapshots" in
                  let map_lookup_failures, map_lookup_rows =
                    match
                      ( replay_rows_for_section "entryArguments",
                        replay_rows_for_section "ledgerSnapshots" )
                    with
                    | ([], _), ([], _) ->
                        replay_map_lookup_evidence_validation ~midnight_abi
                          ~proof_semantic_spoofed:
                            (proof_semantic_spoof_failures <> [])
                          ~ledger_v9 row replay_json
                    | _ -> ([], [])
                  in
                  let witness_failures, witness_rows = validate "witnessReturns" in
                  ( entry_failures @ ledger_failures @ map_lookup_failures
                    @ witness_failures,
                    entry_rows @ ledger_rows @ map_lookup_rows @ witness_rows )
            in
            let failures =
              unique_strings
                (top_failures @ section_shape_failures @ digest_failures
               @ proof_semantic_spoof_failures @ section_failures)
            in
            let status =
              if failures = [] then "replay-input-valid"
              else "replay-input-validation-failed"
            in
            let section_shape_status =
              if section_shape_failures = [] then "replay-sections-valid"
              else "replay-section-shape-invalid"
            in
            let redacted_replay =
              `Assoc
                [
                  ("topLevelShapeStatus", `String "replay-top-level-valid");
                  ("format", field_or_null "format" replay_json);
                  ("version", field_or_null "version" replay_json);
                  ("target", field_or_null "target" replay_json);
                  ("contract", field_or_null "contract" replay_json);
                  ("backendMode", field_or_null "backendMode" replay_json);
                  ("circuit", field_or_null "circuit" replay_json);
                  ( "midnightAbiDigest",
                    field_or_null "midnightAbiDigest" replay_json );
                  ( "proofArtifactIndexDigest",
                    field_or_null "proofArtifactIndexDigest" replay_json );
                  ("sectionShapeStatus", `String section_shape_status);
                  ("sectionShapes", `List section_shape_rows);
                  ( "inputRows",
                    `List (redacted_rows @ proof_semantic_spoof_rows) );
                  ("payloadRedacted", `Bool true);
                ]
            in
            let machine_diagnostics =
              replay_validation_machine_diagnostics ~status ~contract
                ~circuit:canonical_circuit ~replay_input_path ~file_status
                failures
            in
            {
              replay_input_path;
              replay_input_circuit = canonical_circuit;
              replay_input_valid = failures = [];
              replay_input_status = status;
              replay_input_failures = failures;
              replay_input_json =
                `Assoc
                  [
                    ( "format",
                      `String
                        "cabol-official-proof-runner-replay-input-validation" );
                    ("version", `Int 1);
                    ("target", `String "MIDNIGHT-ZKIR-V1");
                    ("requestedOfficial", `Bool requested_official);
                    ("status", `String status);
                    ("valid", `Bool (failures = []));
                    ("replayInputPath", `String path);
                    ("replayInputFile", file_status);
                    ( "replayInputCircuit",
                      option_string_json canonical_circuit );
                    ( "topLevelShapeStatus",
                      `String "replay-top-level-valid" );
                    ("sectionShapeStatus", `String section_shape_status);
                    ("sectionShapes", `List section_shape_rows);
                    ("replayInputPayload", redacted_replay);
                    ("payloadRedacted", `Bool true);
                    ("failures", string_list_json failures);
                    ("machineDiagnostics", `List machine_diagnostics);
                    ( "machineDiagnosticCount",
                      `Int (List.length machine_diagnostics) );
                    ( "message",
                      `String
                        (if failures = [] then
                           "The replay input artifact matches the ABI input adapter contract and is ready for proof-runner invocation."
                         else
                           "The replay input artifact failed ABI input-adapter or proof-setup validation; CABOL did not invoke proof generation.") );
                  ];
            }
            | _ ->
                not_valid ~status:"replay-input-validation-failed" ~circuit:None
                  ~top_level_shape_status:"replay-top-level-not-object"
                  ~replay_json:
                    (`Assoc
                      [
                        ( "topLevelShapeStatus",
                          `String "replay-top-level-not-object" );
                        ("payloadRedacted", `Bool true);
                      ])
                  ~failures:
                    [ "official-proof-runner-replay-top-level-not-object" ]
                  ~message:
                    "The configured proof-runner replay input JSON must be an object."
                  ())

let official_proof_runner_default_prove_and_verify_command =
  "zkir prove-and-verify <contract.midnight-abi.json> <contract.proof-artifacts.json> <replay-input.json> <proof-output.json> <verification-output.json>"

(* DEF-E-12: the proof-runner pin template is validated (it must name
   `prove-and-verify` and carry the five path placeholders), so execution
   must substitute that verified template — mirroring
   official_proof_tool_compile_command — instead of always issuing the
   hard-coded argv. The first token of the template names the runner
   binary; execution always uses the configured command path. Placeholders
   are substituted globally so glued spellings like
   `--abi=<contract.midnight-abi.json>` cannot survive verbatim (DEF-E-13). *)
let official_proof_runner_command ~prove_and_verify_template ~runner_command
    ~midnight_abi ~proof_artifacts ~replay_input ~proof_output
    ~verification_output =
  let template =
    match prove_and_verify_template with
    | Some template when String.trim template <> "" ->
        template
    | _ -> official_proof_runner_default_prove_and_verify_command
  in
  let substitute placeholder quoted_path body =
    replace_global ~needle:placeholder ~replacement:quoted_path body
  in
  match String.split_on_char ' ' template |> List.filter (fun t -> t <> "") with
  | [] ->
      Printf.sprintf "%s prove-and-verify %s %s %s %s %s"
        (Filename.quote runner_command) (Filename.quote midnight_abi)
        (Filename.quote proof_artifacts) (Filename.quote replay_input)
        (Filename.quote proof_output) (Filename.quote verification_output)
  | _first :: rest ->
      let body =
        String.concat " " rest
        |> substitute "<contract.midnight-abi.json>"
             (Filename.quote midnight_abi)
        |> substitute "<contract.proof-artifacts.json>"
             (Filename.quote proof_artifacts)
        |> substitute "<replay-input.json>" (Filename.quote replay_input)
        |> substitute "<proof-output.json>" (Filename.quote proof_output)
        |> substitute "<verification-output.json>"
             (Filename.quote verification_output)
      in
      Printf.sprintf "%s %s" (Filename.quote runner_command) body

let verifier_result_json ~status ?expected_circuit ?actual_circuit
    ?circuit_matches_replay ?success_field ?success ?contract_reject_code
    ?contract_reject_reason ?(failure_codes = []) () =
  let normalized_expected_circuit =
    Option.map normalized_replay_name expected_circuit
  in
  let normalized_actual_circuit =
    Option.map normalized_replay_name actual_circuit
  in
  `Assoc
    [
      ("format", `String Official_external_contract.verifier_result_schema_format);
      ("version", `Int Official_external_contract.verifier_result_schema_version);
      ("status", `String status);
      ("expectedCircuit", option_string_json expected_circuit);
      ("actualCircuit", option_string_json actual_circuit);
      ("normalizedExpectedCircuit", option_string_json normalized_expected_circuit);
      ("normalizedActualCircuit", option_string_json normalized_actual_circuit);
      ("circuitMatchesReplay", option_bool_json circuit_matches_replay);
      ("circuitMatches", option_bool_json circuit_matches_replay);
      ("successField", option_string_json success_field);
      ("success", option_bool_json success);
      ("verified", option_bool_json success);
      ( "failurePhase",
        match contract_reject_code with
        | Some _ -> `String "contract-reject"
        | None -> `Null );
      ("contractRejectCode", option_string_json contract_reject_code);
      ("contractRejectReason", option_string_json contract_reject_reason);
      ( "failureCode",
        match failure_codes with first :: _ -> `String first | [] -> `Null );
      ("failureCodes", string_list_json failure_codes);
      ("payloadRedacted", `Bool true);
    ]

type verifier_success_alias =
  | Missing_verifier_success_alias
  | Invalid_verifier_success_alias
  | Present_verifier_success_alias of bool

let verifier_success_alias name json =
  match assoc name json with
  | None -> Missing_verifier_success_alias
  | Some (`Bool value) -> Present_verifier_success_alias value
  | Some _ -> Invalid_verifier_success_alias

let verifier_success_alias_result verification_json =
  let verified = verifier_success_alias "verified" verification_json in
  let success = verifier_success_alias "success" verification_json in
  match (verified, success) with
  | Invalid_verifier_success_alias, _
  | _, Invalid_verifier_success_alias ->
      ( None,
        None,
        [ "official-proof-runner-verification-success-flag-not-boolean" ] )
  | Present_verifier_success_alias verified,
    Present_verifier_success_alias success
    when not (Bool.equal verified success) ->
      ( None,
        None,
        [ "official-proof-runner-verification-success-flag-conflict" ] )
  | Present_verifier_success_alias value, _ -> (Some "verified", Some value, [])
  | _, Present_verifier_success_alias value -> (Some "success", Some value, [])
  | Missing_verifier_success_alias, Missing_verifier_success_alias ->
      ( None,
        None,
        [ "official-proof-runner-verification-success-flag-missing" ] )

let verification_contract_reject_metadata verification_json =
  let failure_phase =
    match assoc_string "failurePhase" verification_json with
    | Some phase -> Some phase
    | None -> assoc_string "phase" verification_json
  in
  match failure_phase with
  | Some phase when String.equal phase "contract-reject" -> (
      let code =
        match assoc_string "contractRejectCode" verification_json with
        | Some code when String.trim code <> "" -> Some code
        | _ -> None
      in
      match code with
      | None -> None
      | Some code ->
          let reason =
            match assoc_string "contractRejectReason" verification_json with
            | Some reason -> Some reason
            | None -> assoc_string "reason" verification_json
          in
          Some (code, reason))
  | _ -> None

let contract_reject_failure code =
  Printf.sprintf "MIDNIGHT-CONTRACT-REJECT:contract-reject:rejections:%s" code

let is_contract_reject_failure failure =
  match String.split_on_char ':' failure with
  | "MIDNIGHT-CONTRACT-REJECT" :: "contract-reject" :: _ -> true
  | _ -> false

let verifier_result_from_output ~expected_circuit ~verification_output
    ~verification_output_file_failures =
  if verification_output_file_failures <> [] then
    ( verifier_result_json ~status:"schema-invalid" ~expected_circuit
        ~failure_codes:verification_output_file_failures (),
      [] )
  else
    (* DEF-E-14: only the JSON parse may downgrade to an invalid-json verdict;
       internal bugs in the schema walk must propagate, not be swallowed. *)
    (match
       (try Ok (Yojson.Safe.from_file verification_output) with
       | Yojson.Json_error msg -> Error msg
       | Sys_error msg -> Error msg)
     with
    | Error _msg ->
        let failure_codes =
          [ "official-proof-runner-verification-output-invalid-json" ]
        in
        ( verifier_result_json ~status:"schema-invalid" ~expected_circuit
            ~failure_codes (),
          failure_codes )
    | Ok verification_json ->
      (match verification_json with
      | `Assoc _ ->
          let success_field, success, success_failures =
            verifier_success_alias_result verification_json
          in
          let actual_circuit = json_string_opt "circuit" verification_json in
          let contract_reject_metadata =
            verification_contract_reject_metadata verification_json
          in
          let circuit_matches_replay =
            Option.map
              (fun actual ->
                String.equal
                  (normalized_replay_name actual)
                  (normalized_replay_name expected_circuit))
              actual_circuit
          in
          let circuit_failures =
            match actual_circuit with
            | None -> [ "official-proof-runner-verification-circuit-missing" ]
            | Some _ when circuit_matches_replay = Some true -> []
            | Some _ -> [ "official-proof-runner-verification-circuit-mismatch" ]
          in
          let success_failures =
            match success_failures with
            | [] -> (
                match success with
                | Some true -> []
                | Some false -> (
                    match (circuit_failures, contract_reject_metadata) with
                    | [], Some (code, _reason) -> [ contract_reject_failure code ]
                    | _ -> [ "official-proof-runner-verifier-rejected" ])
                | None ->
                    [
                      "official-proof-runner-verification-success-flag-missing";
                    ])
            | failures -> failures
          in
          let failure_codes = circuit_failures @ success_failures in
          let status =
            match failure_codes with
            | [] -> "accepted"
            | [ failure ] when is_contract_reject_failure failure ->
                "contract-rejected"
            | [ "official-proof-runner-verifier-rejected" ] -> "rejected"
            | _ -> "schema-invalid"
          in
          let contract_reject_code, contract_reject_reason =
            match (status, contract_reject_metadata) with
            | "contract-rejected", Some (code, reason) -> (Some code, reason)
            | _ -> (None, None)
          in
          ( verifier_result_json ~status ~expected_circuit ?actual_circuit
              ?circuit_matches_replay ?success_field ?success
              ?contract_reject_code ?contract_reject_reason ~failure_codes (),
            failure_codes )
      | _ ->
          let failure_codes =
            [ "official-proof-runner-verification-output-not-object" ]
          in
          ( verifier_result_json ~status:"schema-invalid" ~expected_circuit
              ~failure_codes (),
            failure_codes )))

let proof_output_failure ~section ~name code =
  Printf.sprintf "%s:proof-output:%s:%s" code section name

let proof_output_section_failure section code =
  Printf.sprintf "%s:proof-output:%s" code section

let proof_output_row_name_failures ~section row =
  let fail code =
    proof_output_failure ~section
      ~name:(replay_row_display_name_for_section section row)
      code
  in
  let fields_present fields =
    fields
    |> List.exists (fun field ->
           match replay_name_field field row with Absent -> false | _ -> true)
  in
  let invalid_allowed_fields =
    replay_allowed_name_fields section
    |> List.filter (fun field ->
           match replay_name_field field row with Invalid -> true | _ -> false)
  in
  let disallowed_fields_present =
    replay_disallowed_name_fields section |> fields_present
  in
  let normalized_allowed_names =
    replay_allowed_name_fields section
    |> List.filter_map (fun field ->
           match replay_name_field field row with
           | Present value -> Some (normalized_replay_name value)
           | Absent | Invalid -> None)
    |> List.sort_uniq String.compare
  in
  let identity_fields_present = fields_present replay_name_fields in
  let missing =
    if identity_fields_present then []
    else [ fail "official-proof-runner-output-row-missing-name" ]
  in
  let invalid =
    if
      invalid_allowed_fields <> []
      || disallowed_fields_present
      || List.length normalized_allowed_names > 1
    then [ fail "official-proof-runner-output-row-invalid-name-field" ]
    else []
  in
  missing @ invalid

let proof_output_contract_circuit output_contract circuit =
  assoc_list "circuits" output_contract
  |> List.find_opt (fun row ->
         match assoc_string "compactName" row with
         | Some name ->
             String.equal (normalized_replay_name name)
               (normalized_replay_name circuit)
         | None -> false)

let assoc_string_list_field name json =
  assoc_list name json
  |> List.filter_map (function `String value -> Some value | _ -> None)

let proof_output_contract_duplicate_ledger_write_targets output_contract =
  assoc_list "circuits" output_contract
  |> List.concat_map (assoc_string_list_field "duplicateLedgerWriteTargets")
  |> List.sort_uniq String.compare

let proof_output_contract_path_sensitive_ledger_write_targets output_contract =
  assoc_list "circuits" output_contract
  |> List.concat_map
       (assoc_string_list_field "pathSensitiveLedgerWriteTargets")
  |> List.sort_uniq String.compare

let proof_output_contract_selected_branch_ledger_write_targets output_contract =
  assoc_list "circuits" output_contract
  |> List.concat_map
       (assoc_string_list_field "selectedBranchLedgerWriteTargets")
  |> List.sort_uniq String.compare

let duplicate_expected_ledger_write_failures output_contract =
  proof_output_contract_duplicate_ledger_write_targets output_contract
  |> List.map (fun name ->
         proof_output_failure ~section:"ledgerWriteEvents" ~name
           "official-proof-runner-output-duplicate-expected-ledger-write")

let path_sensitive_expected_ledger_write_failures output_contract =
  proof_output_contract_path_sensitive_ledger_write_targets output_contract
  |> List.map (fun name ->
         proof_output_failure ~section:"ledgerWriteEvents" ~name
           ledger_write_path_failure_code)

let proof_output_expected_semantic_value_digest boundary =
  assoc_string "expectedSemanticValueDigest" boundary

let proof_output_expected_semantic_value_digest_algorithm boundary =
  assoc_string "expectedSemanticValueDigestAlgorithm" boundary

type proof_output_semantic_value_match_status =
  | Semantic_value_not_required
  | Semantic_value_algorithm_missing
  | Semantic_value_algorithm_unsupported
  | Semantic_value_observed_unavailable
  | Semantic_value_matched
  | Semantic_value_mismatched

let proof_output_semantic_value_match_status_json = function
  | Semantic_value_not_required -> "not-required"
  | Semantic_value_algorithm_missing -> "algorithm-missing"
  | Semantic_value_algorithm_unsupported -> "algorithm-unsupported"
  | Semantic_value_observed_unavailable -> "observed-unavailable"
  | Semantic_value_matched -> "matched"
  | Semantic_value_mismatched -> "mismatched"

let proof_output_semantic_value_failure_code = function
  | Semantic_value_not_required | Semantic_value_matched -> None
  | Semantic_value_algorithm_missing ->
      Some
        "official-proof-runner-output-semantic-value-digest-algorithm-missing"
  | Semantic_value_algorithm_unsupported ->
      Some
        "official-proof-runner-output-semantic-value-digest-algorithm-unsupported"
  | Semantic_value_observed_unavailable ->
      Some
        "official-proof-runner-output-semantic-value-digest-unavailable"
  | Semantic_value_mismatched ->
      Some "official-proof-runner-output-semantic-value-mismatch"

let proof_output_semantic_value_match_status boundary observed =
  match proof_output_expected_semantic_value_digest boundary with
  | None -> Semantic_value_not_required
  | Some expected_digest -> (
      match proof_output_expected_semantic_value_digest_algorithm boundary with
      | None -> Semantic_value_algorithm_missing
      | Some algorithm
        when not (String.equal algorithm semantic_value_digest_algorithm) ->
          Semantic_value_algorithm_unsupported
      | Some _ -> (
          match observed with
          | None -> Semantic_value_observed_unavailable
          | Some (observed_digest, _observed_algorithm)
            when String.equal expected_digest observed_digest ->
              Semantic_value_matched
          | Some _ -> Semantic_value_mismatched))

let proof_output_semantic_value_digest_failures ~section ~name boundary
    output_row =
  let expected_digest = proof_output_expected_semantic_value_digest boundary in
  match expected_digest with
  | None -> []
  | Some _ ->
      let observed =
        semantic_value_digest_result ~section ~name boundary output_row
      in
      let fail code = proof_output_failure ~section ~name code in
      let code =
        proof_output_semantic_value_match_status boundary observed
        |> proof_output_semantic_value_failure_code
      in
      Option.to_list (Option.map fail code)

let proof_output_semantic_value_digest_metadata_json
    ?(prefix = "semanticValue") ~section ~name boundary output_row =
  let observed =
    semantic_value_digest_result ~section ~name boundary output_row
  in
  let expected_digest = proof_output_expected_semantic_value_digest boundary in
  let expected_algorithm =
    proof_output_expected_semantic_value_digest_algorithm boundary
  in
  let match_status =
    proof_output_semantic_value_match_status boundary observed
    |> proof_output_semantic_value_match_status_json
  in
  let observed_fields =
    match observed with
    | None -> absent_semantic_value_digest_metadata_json ~prefix ()
    | Some (_digest, algorithm) ->
        [
          (prefix ^ "DigestPresent", `Bool true);
          (prefix ^ "Digest", `Null);
          (prefix ^ "DigestAlgorithm", `String algorithm);
          (prefix ^ "DigestRedacted", `Bool true);
        ]
  in
  let expected_prefix = "expected" ^ String.capitalize_ascii prefix in
  let expected_digest_present = Option.is_some expected_digest in
  observed_fields
  @ [
      (expected_prefix ^ "DigestPresent", `Bool expected_digest_present);
      (expected_prefix ^ "Digest", `Null);
      ( expected_prefix ^ "DigestAlgorithm",
        option_string_json expected_algorithm );
      (expected_prefix ^ "DigestRedacted", `Bool expected_digest_present);
      (prefix ^ "DigestMatchStatus", `String match_status);
    ]

let proof_output_semantic_value_digest_metadata_json_opt
    ?(prefix = "semanticValue") ~section ~name boundary payload =
  match (boundary, payload) with
  | Some boundary, Some payload ->
      proof_output_semantic_value_digest_metadata_json ~prefix ~section ~name
        boundary payload
  | None, _ | _, None ->
      absent_semantic_value_digest_metadata_json ~prefix ()
      @ [
          ( "expected" ^ String.capitalize_ascii prefix ^ "DigestPresent",
            `Bool false );
          ( "expected" ^ String.capitalize_ascii prefix ^ "Digest", `Null );
          ( "expected" ^ String.capitalize_ascii prefix ^ "DigestAlgorithm",
            `Null );
          ( "expected" ^ String.capitalize_ascii prefix ^ "DigestRedacted",
            `Bool false );
          (prefix ^ "DigestMatchStatus", `String "not-required");
        ]

let proof_output_value_failures ~section ~name boundary output_row =
  let replay_prefix = "official-proof-runner-replay-" in
  let value_failures =
    replay_value_validation_failures_named ~section ~name boundary output_row
    |> List.map (fun failure ->
           if string_has_prefix ~prefix:replay_prefix failure then
             "official-proof-runner-output-"
             ^ String.sub failure (String.length replay_prefix)
                 (String.length failure - String.length replay_prefix)
           else failure)
  in
  let semantic_failures =
    if value_failures = [] then
      proof_output_semantic_value_digest_failures ~section ~name boundary
        output_row
    else []
  in
  value_failures @ semantic_failures

let redacted_proof_output_row_json ~section boundary output_row =
  let name = replay_row_display_name boundary in
  `Assoc
    ([
      ("section", `String section);
      ("compactName", `String name);
      ("failurePhase", `String "proof-output");
      ("outputKind", field_or_null "outputKind" boundary);
      ("producedBy", field_or_null "producedBy" boundary);
      ("boundaryKind", boundary_field_or_return "boundaryKind" "returnBoundaryKind" boundary);
      ("compactType", boundary_field_or_return "compactType" "returnType" boundary);
      ("valuePresent", `Bool (replay_payload_has_value output_row));
      ("valueRefPresent", `Bool (replay_payload_has_value_ref output_row));
    ]
    @ replay_payload_shape_metadata_json output_row
    @ proof_output_semantic_value_digest_metadata_json ~section ~name boundary
        output_row
    @ [
      ("payloadRedacted", `Bool true);
    ])

let redacted_proof_output_return_value_json boundary output_row =
  `Assoc
    ([
      ("section", `String "returnValue");
      ("compactName", `String "returnValue");
      ("failurePhase", `String "proof-output");
      ("outputKind", `String "return-value");
      ("producedBy", `String "proof-circuit");
      ( "boundaryKind",
        boundary_field_or_return "boundaryKind" "returnBoundaryKind" boundary
      );
      ("compactType", boundary_field_or_return "compactType" "returnType" boundary);
      ("valuePresent", `Bool (replay_payload_has_value output_row));
      ("valueRefPresent", `Bool (replay_payload_has_value_ref output_row));
    ]
    @ replay_payload_shape_metadata_json output_row
    @ proof_output_semantic_value_digest_metadata_json ~section:"returnValue"
        ~name:"returnValue" boundary output_row
    @ [
      ("payloadRedacted", `Bool true);
    ])

type proof_output_map_event_id =
  | Missing_map_event_id
  | Invalid_map_event_id
  | Present_map_event_id of string

let proof_output_map_event_id row =
  match assoc "writeEventId" row with
  | None -> Missing_map_event_id
  | Some (`String value) when String.trim value <> "" ->
      Present_map_event_id value
  | Some _ -> Invalid_map_event_id

let proof_output_map_event_display_name row =
  match proof_output_map_event_id row with
  | Present_map_event_id value -> value
  | Missing_map_event_id | Invalid_map_event_id -> (
      match assoc_string "compactName" row with
      | Some value -> value
      | None -> (
          match assoc_string "mapName" row with
          | Some value -> value
          | None -> "<unnamed>"))

let proof_output_map_event_key row =
  match proof_output_map_event_id row with
  | Present_map_event_id value -> Some (normalized_replay_name value)
  | Missing_map_event_id | Invalid_map_event_id -> None

let proof_output_map_event_id_failures ~section row =
  match proof_output_map_event_id row with
  | Present_map_event_id _ -> []
  | Missing_map_event_id ->
      [
        proof_output_failure ~section
          ~name:(proof_output_map_event_display_name row)
          "official-proof-runner-output-row-missing-write-event-id";
      ]
  | Invalid_map_event_id ->
      [
        proof_output_failure ~section
          ~name:(proof_output_map_event_display_name row)
          "official-proof-runner-output-row-invalid-write-event-id";
      ]

let duplicate_proof_output_map_event_ids ~section rows =
  let counts = Hashtbl.create 16 in
  rows
  |> List.iter (fun row ->
         match proof_output_map_event_key row with
         | None -> ()
         | Some key ->
             let count = Option.value (Hashtbl.find_opt counts key) ~default:0 in
             Hashtbl.replace counts key (count + 1));
  Hashtbl.fold
    (fun key count acc -> if count > 1 then key :: acc else acc)
    counts []
  |> List.sort String.compare
  |> List.map (fun key ->
         proof_output_failure ~section ~name:key
           "official-proof-runner-output-duplicate-map-ledger-write")

let proof_output_map_write_boundary expected field =
  match assoc field expected with Some (`Assoc _ as boundary) -> Some boundary | _ -> None

let proof_output_map_write_payload output_row field =
  match assoc field output_row with Some `Null | None -> None | Some value -> Some value

let proof_output_map_write_payload_failures ~section expected output_row =
  let event_name = proof_output_map_event_display_name expected in
  let field_failures field missing_code =
    let name = event_name ^ "." ^ field in
    match
      ( proof_output_map_write_boundary expected field,
        proof_output_map_write_payload output_row field )
    with
    | None, _ ->
        [
          proof_output_failure ~section ~name
            ("official-proof-runner-output-map-" ^ field ^ "-boundary-missing");
        ]
    | Some _boundary, None ->
        [ proof_output_failure ~section ~name missing_code ]
    | Some boundary, Some payload ->
        proof_output_value_failures ~section ~name boundary payload
  in
  field_failures "key" "official-proof-runner-output-missing-map-key"
  @ field_failures "value" "official-proof-runner-output-missing-map-value"

let proof_output_map_write_map_name expected =
  match assoc_string "mapName" expected with
  | Some value -> value
  | None -> (
      match assoc_string "compactName" expected with
      | Some value -> value
      | None -> proof_output_map_event_display_name expected)

type proof_output_map_key_fingerprint =
  | No_proof_output_map_key_fingerprint
  | Unfingerprintable_proof_output_map_key
  | Proof_output_map_key_fingerprint of string

let proof_output_map_write_key_fingerprint ~section expected output_row =
  match
    ( proof_output_map_write_boundary expected "key",
      proof_output_map_write_payload output_row "key" )
  with
  | Some boundary, Some payload ->
      let key_name = proof_output_map_event_display_name expected ^ ".key" in
      let failures =
        proof_output_value_failures ~section ~name:key_name boundary payload
      in
      if failures <> [] then No_proof_output_map_key_fingerprint
      else
        (match replay_key_fingerprint boundary payload with
        | Some fingerprint -> Proof_output_map_key_fingerprint fingerprint
        | None -> Unfingerprintable_proof_output_map_key)
  | Some _, None | None, _ -> No_proof_output_map_key_fingerprint

let duplicate_proof_output_map_keys ~section matched_rows =
  let seen = Hashtbl.create 16 in
  let duplicate_maps = ref [] in
  let unfingerprintable_failures = ref [] in
  matched_rows
  |> List.iter (fun (expected, output_row) ->
         match proof_output_map_write_key_fingerprint ~section expected output_row with
         | No_proof_output_map_key_fingerprint -> ()
         | Unfingerprintable_proof_output_map_key ->
             unfingerprintable_failures :=
               proof_output_failure ~section
                 ~name:(proof_output_map_event_display_name expected ^ ".key")
                 map_ledger_write_unfingerprintable_key_failure_code
               :: !unfingerprintable_failures
         | Proof_output_map_key_fingerprint fingerprint ->
             let map_name = proof_output_map_write_map_name expected in
             let key = normalized_replay_name map_name ^ "\000" ^ fingerprint in
             if Hashtbl.mem seen key then
               duplicate_maps := map_name :: !duplicate_maps
             else Hashtbl.add seen key ());
  let duplicate_maps =
    !duplicate_maps |> List.sort_uniq String.compare
  in
  ( duplicate_maps
    |> List.map (fun map_name ->
           proof_output_failure ~section ~name:map_name
             map_ledger_write_duplicate_key_failure_code)
    |> List.append (List.rev !unfingerprintable_failures),
    duplicate_maps )

let redacted_proof_output_map_ledger_write_json ~section expected output_row =
  let key_payload = proof_output_map_write_payload output_row "key" in
  let value_payload = proof_output_map_write_payload output_row "value" in
  let key_boundary = proof_output_map_write_boundary expected "key" in
  let value_boundary = proof_output_map_write_boundary expected "value" in
  let event_name = proof_output_map_event_display_name expected in
  let payload_present field =
    match if String.equal field "key" then key_payload else value_payload with
    | None -> false
    | Some payload -> replay_payload_has_value payload
  in
  let payload_value_ref_present field =
    match if String.equal field "key" then key_payload else value_payload with
    | None -> false
    | Some payload -> replay_payload_has_value_ref payload
  in
  `Assoc
    ([
      ("section", `String section);
      ("writeEventId", field_or_null "writeEventId" expected);
      ("compactName", field_or_null "compactName" expected);
      ("mapName", field_or_null "mapName" expected);
      ("failurePhase", `String "proof-output");
      ("proofOutputKind", field_or_null "proofOutputKind" expected);
      ("outputKind", field_or_null "outputKind" expected);
      ("mapWriteOperation", field_or_null "mapWriteOperation" expected);
      ("mapWriteSourceOperation", field_or_null "mapWriteSourceOperation" expected);
      ("mapWriteSemantics", field_or_null "mapWriteSemantics" expected);
      ("mapReadModifyWrite", field_or_null "mapReadModifyWrite" expected);
      ("mapReadModifyOperator", field_or_null "mapReadModifyOperator" expected);
      ( "mapReadModifyEvidenceStatus",
        field_or_null "mapReadModifyEvidenceStatus" expected );
      ( "mapReadModifyOldValueStatus",
        field_or_null "mapReadModifyOldValueStatus" expected );
      ( "mapReadModifyRequiredEvidence",
        field_or_null "mapReadModifyRequiredEvidence" expected );
      ( "mapReadModifyEvidenceBindingVersion",
        field_or_null "mapReadModifyEvidenceBindingVersion" expected );
      ( "mapReadModifyLookupEvidenceStatus",
        field_or_null "mapReadModifyLookupEvidenceStatus" expected );
      ( "mapReadModifyLookupEvidenceKind",
        field_or_null "mapReadModifyLookupEvidenceKind" expected );
      ( "mapReadModifyLookupEvidenceMapName",
        field_or_null "mapReadModifyLookupEvidenceMapName" expected );
      ( "mapReadModifyLookupEvidenceSelectedKey",
        field_or_null "mapReadModifyLookupEvidenceSelectedKey" expected );
      ( "mapReadModifyOldValueBindingKind",
        field_or_null "mapReadModifyOldValueBindingKind" expected );
      ( "mapReadModifyOldValueSource",
        field_or_null "mapReadModifyOldValueSource" expected );
      ( "mapReadModifyMembershipProofBindingKind",
        field_or_null "mapReadModifyMembershipProofBindingKind" expected );
      ( "mapReadModifySelectedValueMembershipBindingKind",
        field_or_null "mapReadModifySelectedValueMembershipBindingKind" expected );
      ( "mapReadModifyPromotionBlocker",
        field_or_null "mapReadModifyPromotionBlocker" expected );
      ( "mapReadModifyIrSourceBlocker",
        field_or_null "mapReadModifyIrSourceBlocker" expected );
      ( "mapLedgerWriteDuplicateKeyPolicy",
        `String map_ledger_write_duplicate_key_policy );
      ("mapOutputSemanticsStatus", field_or_null "mapOutputSemanticsStatus" expected);
      ("keyPresent", `Bool (Option.is_some (proof_output_map_write_payload output_row "key")));
      ("valuePresent", `Bool (Option.is_some (proof_output_map_write_payload output_row "value")));
      ("keyPayloadPresent", `Bool (payload_present "key"));
      ("valuePayloadPresent", `Bool (payload_present "value"));
      ("keyValueRefPresent", `Bool (payload_value_ref_present "key"));
      ("valueValueRefPresent", `Bool (payload_value_ref_present "value"));
    ]
    @ replay_payload_shape_metadata_json_opt ~prefix:"keyPayload" key_payload
    @ replay_payload_shape_metadata_json_opt ~prefix:"valuePayload" value_payload
    @ proof_output_semantic_value_digest_metadata_json_opt
        ~prefix:"keySemanticValue" ~section ~name:(event_name ^ ".key")
        key_boundary key_payload
    @ proof_output_semantic_value_digest_metadata_json_opt
        ~prefix:"valueSemanticValue" ~section ~name:(event_name ^ ".value")
        value_boundary value_payload
    @ [
      ("payloadRedacted", `Bool true);
    ])

let proof_output_map_ledger_write_section_validation ~section ~expected_rows
    output_rows =
  let expected_events =
    expected_rows
    |> List.filter_map (fun row ->
           proof_output_map_event_key row |> Option.map (fun key -> (key, row)))
  in
  let output_events =
    output_rows
    |> List.filter_map (fun row ->
           proof_output_map_event_key row |> Option.map (fun key -> (key, row)))
  in
  let expected_keys = List.map fst expected_events in
  let output_keys = List.map fst output_events in
  let missing =
    expected_events
    |> List.filter_map (fun (key, row) ->
           if List.exists (String.equal key) output_keys then None
           else
             Some
               (proof_output_failure ~section
                  ~name:(proof_output_map_event_display_name row)
                  "official-proof-runner-output-missing-map-ledger-write"))
  in
  let extra =
    output_events
    |> List.filter_map (fun (key, row) ->
           if List.exists (String.equal key) expected_keys then None
           else
             Some
               (proof_output_failure ~section
                  ~name:(proof_output_map_event_display_name row)
                  "official-proof-runner-output-extra-map-ledger-write"))
  in
  let event_id_failures =
    output_rows |> List.concat_map (proof_output_map_event_id_failures ~section)
  in
  let duplicate = duplicate_proof_output_map_event_ids ~section output_rows in
  let matched_rows =
    expected_events
    |> List.filter_map (fun (key, expected) ->
           match List.assoc_opt key output_events with
           | None -> None
           | Some output_row -> Some (expected, output_row))
  in
  let value_failures, redacted_rows =
    matched_rows
    |> List.map (fun (expected, output_row) ->
           ( proof_output_map_write_payload_failures ~section expected output_row,
             redacted_proof_output_map_ledger_write_json ~section expected
               output_row ))
    |> List.split
  in
  let duplicate_key_failures, duplicate_key_maps =
    duplicate_proof_output_map_keys ~section matched_rows
  in
  ( event_id_failures @ missing @ extra @ duplicate
    @ List.concat value_failures @ duplicate_key_failures,
    duplicate_key_maps,
    redacted_rows )

let proof_output_section_validation ~section ~expected_rows output_rows =
  let expected_names =
    expected_rows
    |> List.filter_map (fun row ->
           replay_row_key_for_section section row
           |> Option.map (fun key -> (key, row)))
  in
  let output_names =
    output_rows
    |> List.filter_map (fun row ->
           replay_row_key_for_section section row
           |> Option.map (fun key -> (key, row)))
  in
  let output_keys = List.map fst output_names in
  let expected_keys = List.map fst expected_names in
  let missing =
    expected_names
    |> List.filter_map (fun (key, row) ->
           if List.exists (String.equal key) output_keys then None
           else
             Some
               (proof_output_failure ~section
                  ~name:(replay_row_display_name row)
                  "official-proof-runner-output-missing-ledger-write"))
  in
  let extra =
    output_names
    |> List.filter_map (fun (key, row) ->
           if List.exists (String.equal key) expected_keys then None
           else
             Some
               (proof_output_failure ~section
                  ~name:(replay_row_display_name row)
                  "official-proof-runner-output-extra-ledger-write"))
  in
  let duplicate =
    duplicate_replay_names ~section output_rows
    |> List.map (fun key ->
           proof_output_failure ~section ~name:key
             "official-proof-runner-output-duplicate-ledger-write")
  in
  let row_identity_failures =
    output_rows |> List.concat_map (proof_output_row_name_failures ~section)
  in
  let value_failures, redacted_rows =
    expected_names
    |> List.filter_map (fun (key, boundary) ->
           match List.assoc_opt key output_names with
           | None -> None
           | Some output_row -> Some (boundary, output_row))
    |> List.map (fun (boundary, output_row) ->
           let name = replay_row_display_name boundary in
           ( proof_output_value_failures ~section ~name boundary output_row,
             redacted_proof_output_row_json ~section boundary output_row ))
    |> List.split
  in
  ( row_identity_failures @ missing @ extra @ duplicate
    @ List.concat value_failures,
    redacted_rows )

let proof_output_return_value_boundary return_value =
  match field_or_null "boundary" return_value with
  | `Assoc _ as boundary -> boundary
  | _ -> return_value

let proof_output_return_value_validation ~expected_return_value proof_output_json
    =
  let return_name = "returnValue" in
  let return_failure code =
    proof_output_failure ~section:"returnValue" ~name:return_name code
  in
  let observed_return_value =
    match assoc "returnValue" proof_output_json with
    | Some `Null | None -> None
    | Some value -> Some value
  in
  match (expected_return_value, observed_return_value) with
  | None, None -> ([], 0, `Null)
  | None, Some _ ->
      ( [ return_failure "official-proof-runner-output-extra-return-value" ],
        1,
        `Null )
  | Some _boundary, None ->
      ( [ return_failure "official-proof-runner-output-missing-return-value" ],
        0,
        `Null )
  | Some return_value, Some (`Assoc _ as output_row) ->
      let boundary = proof_output_return_value_boundary return_value in
      let failures =
        proof_output_value_failures ~section:"returnValue" ~name:return_name
          boundary output_row
      in
      ( failures,
        1,
        redacted_proof_output_return_value_json boundary output_row )
  | Some _boundary, Some _ ->
      ( [ return_failure "official-proof-runner-output-return-value-not-object" ],
        1,
        `Null )

let proof_output_validation_json ~expected_circuit ~output_contract
    ~proof_output ~proof_output_file_failures =
  let circuit_contract =
    proof_output_contract_circuit output_contract expected_circuit
  in
  let expected_ledger_writes =
    match circuit_contract with
    | Some row -> assoc_list "ledgerWrites" row
    | None -> []
  in
  let expected_map_ledger_writes =
    match circuit_contract with
    | Some row -> assoc_list "mapLedgerWrites" row
    | None -> []
  in
  let expected_return_value =
    match circuit_contract with
    | Some row -> (
        match json_bool_opt "returnValuePresent" row with
        | Some true -> Some (field_or_null "returnValue" row)
        | Some false | None -> None)
    | None -> None
  in
  let expected_duplicate_ledger_write_targets =
    match circuit_contract with
    | Some row -> assoc_string_list_field "duplicateLedgerWriteTargets" row
    | None -> []
  in
  let expected_path_sensitive_ledger_write_targets =
    match circuit_contract with
    | Some row -> assoc_string_list_field "pathSensitiveLedgerWriteTargets" row
    | None -> []
  in
  let expected_selected_branch_ledger_write_targets =
    match circuit_contract with
    | Some row -> assoc_string_list_field "selectedBranchLedgerWriteTargets" row
    | None -> []
  in
  let duplicate_expected_failures =
    expected_duplicate_ledger_write_targets
    |> List.map (fun name ->
           proof_output_failure ~section:"ledgerWriteEvents" ~name
             "official-proof-runner-output-duplicate-expected-ledger-write")
  in
  let path_sensitive_expected_failures =
    expected_path_sensitive_ledger_write_targets
    |> List.map (fun name ->
           proof_output_failure ~section:"ledgerWriteEvents" ~name
             ledger_write_path_failure_code)
  in
  let expected_ledger_write_count = List.length expected_ledger_writes in
  let expected_map_ledger_write_count =
    List.length expected_map_ledger_writes
  in
  let expected_return_output_count =
    if Option.is_some expected_return_value then 1 else 0
  in
  let structured_required = expected_ledger_write_count > 0 in
  let map_structured_required = expected_map_ledger_write_count > 0 in
  let return_structured_required = expected_return_output_count > 0 in
  let base_fields ?actual_circuit ?(ledger_write_rows = [])
      ?(map_ledger_write_rows = []) ?(duplicate_map_key_maps = [])
      ?(observed_return_output_count = 0) ?(redacted_rows = [])
      ?(redacted_map_rows = []) ?(redacted_return_value = `Null) ~status
      ~failures () =
    `Assoc
      [
        ("format", `String "cabol-official-proof-runner-output-validation");
        ("version", `Int 1);
        ("target", `String "MIDNIGHT-ZKIR-V1");
        ("expectedCircuit", `String expected_circuit);
        ("actualCircuit", option_string_json actual_circuit);
        ( "structuredLedgerWriteOutputsRequired",
          `Bool structured_required );
        ( "structuredMapLedgerWriteOutputsRequired",
          `Bool map_structured_required );
        ( "structuredReturnOutputRequired",
          `Bool return_structured_required );
        ( "expectedLedgerWriteOutputCount",
          `Int expected_ledger_write_count );
        ( "expectedMapLedgerWriteOutputCount",
          `Int expected_map_ledger_write_count );
        ( "expectedReturnOutputCount",
          `Int expected_return_output_count );
        ( "mapLedgerWriteOutputPolicy",
          match circuit_contract with
          | Some row -> field_or_null "mapLedgerWriteOutputPolicy" row
          | None -> `Null );
        ( "mapLedgerWriteDuplicateKeyPolicy",
          match circuit_contract with
          | Some row -> field_or_null "mapLedgerWriteDuplicateKeyPolicy" row
          | None -> `Null );
        ( "mapLedgerWriteDuplicateKeyPolicyPhase",
          match circuit_contract with
          | Some row -> field_or_null "mapLedgerWriteDuplicateKeyPolicyPhase" row
          | None -> `Null );
        ( "mapLedgerWriteDuplicateKeyPolicyStatus",
          match circuit_contract with
          | Some row -> field_or_null "mapLedgerWriteDuplicateKeyPolicyStatus" row
          | None -> `Null );
        ( "mapLedgerWriteDuplicateKeyFailureCode",
          match circuit_contract with
          | Some row -> field_or_null "mapLedgerWriteDuplicateKeyFailureCode" row
          | None -> `Null );
        ( "mapLedgerWriteUnfingerprintableKeyFailureCode",
          match circuit_contract with
          | Some row ->
              field_or_null "mapLedgerWriteUnfingerprintableKeyFailureCode" row
          | None -> `Null );
        ( "duplicateMapLedgerWriteKeyMaps",
          string_list_json duplicate_map_key_maps );
        ( "duplicateMapLedgerWriteKeyMapCount",
          `Int (List.length duplicate_map_key_maps) );
        ( "duplicateExpectedLedgerWriteTargets",
          string_list_json expected_duplicate_ledger_write_targets );
        ( "duplicateExpectedLedgerWriteTargetCount",
          `Int (List.length expected_duplicate_ledger_write_targets) );
        ( "duplicateLedgerWritePolicy",
          match circuit_contract with
          | Some row -> field_or_null "duplicateLedgerWritePolicy" row
          | None -> `Null );
        ( "ledgerWritePathPolicy",
          match circuit_contract with
          | Some row -> field_or_null "ledgerWritePathPolicy" row
          | None -> `Null );
        ( "ledgerWritePathPolicyPhase",
          match circuit_contract with
          | Some row -> field_or_null "ledgerWritePathPolicyPhase" row
          | None -> `Null );
        ( "ledgerWritePathPolicyStatus",
          match circuit_contract with
          | Some row -> field_or_null "ledgerWritePathPolicyStatus" row
          | None -> `Null );
        ( "ledgerWritePathFailureCode",
          match circuit_contract with
          | Some row -> field_or_null "ledgerWritePathFailureCode" row
          | None -> `Null );
        ( "ledgerWritePathSelectionPolicy",
          match circuit_contract with
          | Some row -> field_or_null "ledgerWritePathSelectionPolicy" row
          | None -> `Null );
        ( "selectedBranchLedgerWriteTargets",
          string_list_json expected_selected_branch_ledger_write_targets );
        ( "selectedBranchLedgerWriteTargetCount",
          `Int (List.length expected_selected_branch_ledger_write_targets) );
        ( "pathSensitiveLedgerWriteTargets",
          string_list_json expected_path_sensitive_ledger_write_targets );
        ( "pathSensitiveLedgerWriteTargetCount",
          `Int (List.length expected_path_sensitive_ledger_write_targets) );
        ("observedLedgerWriteOutputCount", `Int (List.length ledger_write_rows));
        ( "observedMapLedgerWriteOutputCount",
          `Int (List.length map_ledger_write_rows) );
        ("observedReturnOutputCount", `Int observed_return_output_count);
        ("status", `String status);
        ("failures", string_list_json failures);
        ("ledgerWrites", `List redacted_rows);
        ("mapLedgerWrites", `List redacted_map_rows);
        ("returnValue", redacted_return_value);
        ("payloadRedacted", `Bool true);
      ]
  in
  if proof_output_file_failures <> [] then
    ( base_fields ~status:"proof-output-file-invalid"
        ~failures:proof_output_file_failures (),
      [] )
  else if duplicate_expected_failures <> [] || path_sensitive_expected_failures <> [] then
    ( base_fields ~status:"proof-output-contract-invalid"
        ~failures:(duplicate_expected_failures @ path_sensitive_expected_failures) (),
      duplicate_expected_failures @ path_sensitive_expected_failures )
  else
    (* DEF-E-14: only the JSON parse may downgrade to proof-output-invalid-json;
       an internal bug in the schema walk propagates (M53 law). *)
    (match
       (try Ok (Yojson.Safe.from_file proof_output) with
       | Yojson.Json_error msg -> Error msg
       | Sys_error msg -> Error msg)
     with
    | Error _msg ->
        let failures =
          [
            proof_output_section_failure "proofOutput"
              "official-proof-runner-proof-output-invalid-json";
          ]
        in
        (base_fields ~status:"proof-output-invalid-json" ~failures (), failures)
    | Ok proof_output_json ->
      (match proof_output_json with
      | `Assoc _ ->
          let actual_circuit = json_string_opt "circuit" proof_output_json in
          let circuit_failures =
            match actual_circuit with
            | None ->
                [
                  proof_output_section_failure "circuit"
                    "official-proof-runner-output-circuit-missing";
                ]
            | Some actual
              when String.equal (normalized_replay_name actual)
                     (normalized_replay_name expected_circuit) ->
                []
            | Some _ ->
                [
                  proof_output_section_failure "circuit"
                    "official-proof-runner-output-circuit-mismatch";
                ]
          in
          let ledger_write_failures, ledger_write_rows, redacted_rows =
            match assoc "ledgerWrites" proof_output_json with
            | Some (`List rows) ->
                let failures, redacted_rows =
                  proof_output_section_validation ~section:"ledgerWrites"
                    ~expected_rows:expected_ledger_writes rows
                in
                (failures, rows, redacted_rows)
            | None when structured_required ->
                ( [
                    proof_output_section_failure "ledgerWrites"
                      "official-proof-runner-output-ledger-writes-missing";
                  ],
                  [],
                  [] )
            | None -> ([], [], [])
            | Some _ ->
                ( [
                    proof_output_section_failure "ledgerWrites"
                      "official-proof-runner-output-ledger-writes-not-array";
                  ],
                  [],
                  [] )
          in
          let ( map_ledger_write_failures,
                map_ledger_write_rows,
                duplicate_map_key_maps,
                redacted_map_rows ) =
            match assoc "mapLedgerWrites" proof_output_json with
            | Some (`List rows) ->
                let failures, duplicate_map_key_maps, redacted_rows =
                  proof_output_map_ledger_write_section_validation
                    ~section:"mapLedgerWrites"
                    ~expected_rows:expected_map_ledger_writes rows
                in
                (failures, rows, duplicate_map_key_maps, redacted_rows)
            | None when map_structured_required ->
                ( [
                    proof_output_section_failure "mapLedgerWrites"
                      "official-proof-runner-output-map-ledger-writes-missing";
                  ],
                  [],
                  [],
                  [] )
            | None -> ([], [], [], [])
            | Some _ ->
                ( [
                    proof_output_section_failure "mapLedgerWrites"
                      "official-proof-runner-output-map-ledger-writes-not-array";
                  ],
                  [],
                  [],
                  [] )
          in
          let ( return_failures,
                observed_return_output_count,
                redacted_return_value ) =
            proof_output_return_value_validation ~expected_return_value
              proof_output_json
          in
          let failures =
            circuit_failures @ ledger_write_failures
            @ map_ledger_write_failures @ return_failures
          in
          let status =
            if failures = [] then "proof-output-valid"
            else "proof-output-schema-invalid"
          in
          ( base_fields ?actual_circuit ~ledger_write_rows
              ~map_ledger_write_rows ~duplicate_map_key_maps ~redacted_rows
              ~redacted_map_rows ~status ~observed_return_output_count
              ~redacted_return_value ~failures (),
            failures )
      | _ ->
          let failures =
            [
              proof_output_section_failure "proofOutput"
                "official-proof-runner-proof-output-not-object";
            ]
          in
          ( base_fields ~status:"proof-output-schema-invalid" ~failures (),
            failures )))

let official_proof_runner_contract_result ?proof_artifacts_file
    ?preflight_version_probe_result ~requested_official ~output_dir
    ~official_proof_runner_config ~official_proof_tool_lifecycle ~midnight_abi
    ?(ledger_v9 = ledger_v9_of_env ())
    () =
  let runner_command = official_proof_runner_config.runner_command in
  let replay_input_path =
    official_proof_runner_config.runner_replay_input_path
  in
  let version_arg =
    official_proof_runner_config.runner_version_arg
    |> Option.value ~default:official_proof_runner_default_version_arg
  in
  let runner_configured = Option.is_some runner_command in
  let runner_available =
    Option.map (fun command -> command_exists command) runner_command
  in
  let ( runner_pin_valid_shape,
        runner_pin_verified_official,
        runner_pin_validation_status,
        runner_pin_failures,
        runner_pin_validation ) =
    official_proof_runner_pin_validation_json
      ?load_error:official_proof_runner_config.runner_contract_pin_error
      official_proof_runner_config.runner_contract_pin
  in
  let runner_contract_legacy_verified =
    official_proof_runner_config.runner_contract_verified
  in
  let runner_contract_verified = runner_pin_verified_official in
  let runner_contract_verification_source =
    if runner_pin_verified_official then "official-proof-runner-pin"
    else if runner_contract_legacy_verified then "legacy-boolean-untrusted"
    else if runner_pin_validation_status = "invalid-pin" then
      "invalid-proof-runner-pin"
    else if runner_pin_validation_status = "valid-pin-shape-unverified" then
      "unverified-proof-runner-pin"
    else "none"
  in
  let runner_contract_status =
    if runner_contract_verified then "verified-official-proof-runner-contract"
    else if runner_pin_validation_status = "invalid-pin" then
      "invalid-official-proof-runner-contract-pin"
    else if runner_pin_validation_status = "valid-pin-shape-unverified" then
      "unverified-official-proof-runner-contract-pin"
    else if runner_contract_legacy_verified then
      "legacy-verified-flag-untrusted"
    else "unverified-official-proof-runner-contract"
  in
  let runner_pin_contract_name =
    Option.map
      (fun pin -> pin.proof_runner_contract_name)
      official_proof_runner_config.runner_contract_pin
  in
  let runner_pin_contract_version =
    Option.map
      (fun pin -> pin.proof_runner_contract_version)
      official_proof_runner_config.runner_contract_pin
  in
  let runner_pin_authority =
    Option.map
      (fun pin -> pin.proof_runner_authority)
      official_proof_runner_config.runner_contract_pin
  in
  let runner_contract_name =
    if runner_pin_verified_official then runner_pin_contract_name
    else official_proof_runner_config.runner_contract_name
  in
  let runner_contract_version =
    if runner_pin_verified_official then runner_pin_contract_version
    else official_proof_runner_config.runner_contract_version
  in
  let runner_contract_authority =
    if runner_pin_verified_official then runner_pin_authority
    else official_proof_runner_config.runner_contract_authority
  in
  let proof_artifacts_ready, trusted_proof_artifacts, proof_artifact_failures =
    match official_proof_tool_lifecycle with
    | Some result when result.proof_lifecycle_succeeded ->
        (true, result.proof_lifecycle_trusted_paths, [])
    | Some result ->
        (false, [], result.proof_lifecycle_failures)
    | None -> (false, [], [ "official-proof-artifacts-not-ready" ])
  in
  let required_replay_input_count, replay_input_contract =
    official_proof_runner_input_contract_json midnight_abi
  in
  let proof_required_replay_circuit_names =
    assoc_list "circuits" replay_input_contract
    |> List.filter (fun row ->
           match field_or_null "proofRequired" row with
           | `Bool value -> value
           | _ -> true)
    |> List.filter_map (assoc_string "compactName")
    |> unique_strings
  in
  let proof_runner_replay_coverage_failure =
    "official-proof-runner-replay-incomplete-proof-circuit-coverage"
  in
  let replay_coverage_status_for covered_circuit_names missing_circuit_names =
    if covered_circuit_names = [] then "not-run"
    else if missing_circuit_names = [] then "complete-proof-circuit-coverage"
    else "incomplete-proof-circuit-coverage"
  in
  let replay_circuit_name_equal left right =
    String.equal (normalized_replay_name left) (normalized_replay_name right)
  in
  let replay_coverage_for_selected_many selected_circuits =
    let covered =
      proof_required_replay_circuit_names
      |> List.filter (fun required ->
             List.exists (replay_circuit_name_equal required) selected_circuits)
    in
    let missing =
      proof_required_replay_circuit_names
      |> List.filter (fun required ->
             not (List.exists (replay_circuit_name_equal required) covered))
    in
    (covered, missing, replay_coverage_status_for covered missing)
  in
  let ( required_proof_output_count,
        required_ledger_write_output_count,
        required_map_ledger_write_output_count,
        required_return_output_count,
        proof_output_contract ) =
    official_proof_runner_output_contract_json midnight_abi
  in
  let duplicate_expected_ledger_write_targets =
    proof_output_contract_duplicate_ledger_write_targets proof_output_contract
  in
  let path_sensitive_expected_ledger_write_targets =
    proof_output_contract_path_sensitive_ledger_write_targets
      proof_output_contract
  in
  let selected_branch_ledger_write_targets =
    proof_output_contract_selected_branch_ledger_write_targets
      proof_output_contract
  in
  let proof_output_contract_duplicate_failures =
    duplicate_expected_ledger_write_failures proof_output_contract
  in
  let proof_output_contract_path_sensitive_failures =
    path_sensitive_expected_ledger_write_failures proof_output_contract
  in
  let proof_output_contract_pre_run_failures =
    proof_output_contract_duplicate_failures
    @ proof_output_contract_path_sensitive_failures
  in
  let proof_output_contract_status =
    if proof_output_contract_duplicate_failures <> [] then
      "invalid-duplicate-ledger-write-targets"
    else if proof_output_contract_path_sensitive_failures <> [] then
      "invalid-path-sensitive-ledger-writes"
    else
      "valid-for-proof-runner-output-validation"
  in
  let discovery_status =
    match runner_command, runner_available with
    | None, _ -> "not-configured"
    | Some _, Some true -> "configured-runner-available"
    | Some _, Some false -> "configured-runner-missing"
    | Some _, None -> "configured-runner-unknown"
  in
  let version_probe_command =
    match runner_command with
    | None -> `Null
    | Some command -> string_list_json [ command; version_arg ]
  in
  let not_run ?(runtime_input_value_status = "not-supplied-by-compile")
      ?(replay_input_validation_status = "not-run")
      ?(replay_input_validation = `Null)
      ?(covered_replay_circuit_names = [])
      ?(missing_replay_circuit_names = proof_required_replay_circuit_names)
      ?replay_coverage_status
      ?(proof_generation_invoked = false) ?(verification_invoked = false)
      ?(proof_runner_succeeded = false) ?(runner_invocation = `Null)
      ?(proof_output = `Null) ?(verification_output = `Null)
      ?(verifier_result = verifier_result_json ~status:"not-run" ())
      ?(proof_output_validation = `Null)
      ?(output_validation_status = "not-run") ~status ~version_probe_status
      ?(version_probe_result = None)
      ?(version_probe_reuse_status = "not-run") ?(extra_fields = [])
      ~tool_version ~version_probe ~ready_for_replay ~failures ~message () =
    let replay_coverage_status =
      match replay_coverage_status with
      | Some status -> status
      | None ->
          replay_coverage_status_for covered_replay_circuit_names
            missing_replay_circuit_names
    in
    let replay_coverage_complete =
      missing_replay_circuit_names = []
      && covered_replay_circuit_names <> []
    in
    let incomplete_replay_coverage =
      List.mem proof_runner_replay_coverage_failure failures
    in
    let fields =
      [
          ("format", `String "cabol-official-proof-runner-contract");
          ("version", `Int 1);
          ("target", `String "MIDNIGHT-ZKIR-V1");
          ( "externalContractDecision",
            official_external_contract_decision_json );
          ("implemented", `Bool true);
          ("requestedOfficial", `Bool requested_official);
          ("status", `String status);
          ("officialZkir", `Bool false);
          ("rawZkirEmitted", `Bool false);
          ("toolKind", `String "external-command-or-library-binding");
          ("toolDelegationConfigured", `Bool runner_configured);
          ("runnerContractVerified", `Bool runner_contract_verified);
          ("runnerContractStatus", `String runner_contract_status);
          ( "runnerContractName",
            option_string_json runner_contract_name );
          ( "runnerContractVersion",
            option_string_json runner_contract_version );
          ( "runnerContractAuthority",
            option_string_json runner_contract_authority );
          ("toolEnvVar", `String official_proof_runner_env_var);
          ( "toolVersionArgEnvVar",
            `String official_proof_runner_version_arg_env_var );
          ("toolCommand", option_string_json runner_command);
          ("toolName", option_string_json runner_command);
          ("toolAvailable", option_bool_json runner_available);
          ("toolDiscoveryStatus", `String discovery_status);
          ("versionProbeArgument", `String version_arg);
          ("versionProbeCommand", version_probe_command);
          ( "versionProbePolicy",
            `String
              "probe-after-current-official-proof-artifacts-before-replay" );
          ("versionProbeStatus", `String version_probe_status);
          ("versionProbeReuseStatus", `String version_probe_reuse_status);
          ( "versionProbeReused",
            `Bool
              (String.equal version_probe_reuse_status
                 "reused-preflight-version-probe") );
          ("versionProbe", version_probe);
          ("toolVersion", option_string_json tool_version);
          ( "replayInputEnvVar",
            `String official_proof_runner_replay_input_env_var );
          ( "runnerContractPinEnvVar",
            `String official_proof_runner_contract_pin_env_var );
          ( "runnerContractVerifiedEnvVar",
            `String official_proof_runner_contract_verified_env_var );
          ( "runnerContractNameEnvVar",
            `String official_proof_runner_contract_name_env_var );
          ( "runnerContractVersionEnvVar",
            `String official_proof_runner_contract_version_env_var );
          ( "runnerContractAuthorityEnvVar",
            `String official_proof_runner_contract_authority_env_var );
          ( "runnerContractLegacyVerified",
            `Bool runner_contract_legacy_verified );
          ( "runnerContractVerificationSource",
            `String runner_contract_verification_source );
          ( "runnerContractPinSource",
            option_string_json
              official_proof_runner_config.runner_contract_pin_source );
          ( "runnerContractPinValidation",
            runner_pin_validation );
          ( "runnerContractPinProvided",
            `Bool
              (Option.is_some official_proof_runner_config.runner_contract_pin
             || Option.is_some
                  official_proof_runner_config.runner_contract_pin_error) );
          ( "runnerContractPinValidationStatus",
            `String runner_pin_validation_status );
          ( "runnerContractPinValidShape",
            `Bool runner_pin_valid_shape );
          ( "runnerContractPinVerifiedOfficial",
            `Bool runner_pin_verified_official );
          ( "runnerContractPinValidationFailures",
            string_list_json runner_pin_failures );
          ( "providedProofRunnerPinContract",
            option_string_json runner_pin_contract_name );
          ( "providedProofRunnerPinContractVersion",
            option_string_json runner_pin_contract_version );
          ( "providedProofRunnerPinAuthority",
            option_string_json runner_pin_authority );
          ( "pinnedOfficialProofRunnerContract",
            if runner_pin_verified_official then option_string_json runner_pin_contract_name
            else `Null );
          ( "pinnedOfficialProofRunnerContractVersion",
            if runner_pin_verified_official then
              option_string_json runner_pin_contract_version
            else `Null );
          ( "pinnedOfficialProofRunnerAuthority",
            if runner_pin_verified_official then option_string_json runner_pin_authority
            else `Null );
          ("replayInputConfigured", `Bool (Option.is_some replay_input_path));
          ("replayInputPath", option_string_json replay_input_path);
          ( "replayInputValidationStatus",
            `String replay_input_validation_status );
          ("replayInputValidation", replay_input_validation);
          ("proofArtifactsReady", `Bool proof_artifacts_ready);
          ( "trustedOfficialProofArtifacts",
            string_list_json trusted_proof_artifacts );
          ( "proofRunnerInputContract",
            replay_input_contract );
          ( "requiredReplayInputCount",
            `Int required_replay_input_count );
          ( "replayCoveragePolicy",
            `String "all-proof-circuits-require-verified-replay-v1" );
          ( "requiredReplayCircuitNames",
            string_list_json proof_required_replay_circuit_names );
          ( "requiredReplayCircuitCount",
            `Int (List.length proof_required_replay_circuit_names) );
          ( "coveredReplayCircuitNames",
            string_list_json covered_replay_circuit_names );
          ( "coveredReplayCircuitCount",
            `Int (List.length covered_replay_circuit_names) );
          ( "missingReplayCircuitNames",
            string_list_json missing_replay_circuit_names );
          ( "missingReplayCircuitCount",
            `Int (List.length missing_replay_circuit_names) );
          ( "proofRunnerReplayCoverageStatus",
            `String replay_coverage_status );
          ( "proofRunnerReplayCoverageComplete",
            `Bool replay_coverage_complete );
          ( "proofRunnerOutputContract",
            proof_output_contract );
          ( "proofRunnerOutputContractStatus",
            `String proof_output_contract_status );
          ( "duplicateLedgerWritePolicy",
            `String "reject-repeated-targets-v1" );
          ( "duplicateExpectedLedgerWriteTargets",
            string_list_json duplicate_expected_ledger_write_targets );
          ( "duplicateExpectedLedgerWriteTargetCount",
            `Int (List.length duplicate_expected_ledger_write_targets) );
          ( "duplicateExpectedLedgerWriteFailures",
            string_list_json proof_output_contract_duplicate_failures );
          ("ledgerWritePathPolicy", `String ledger_write_path_policy);
          ( "ledgerWritePathPolicyPhase",
            `String ledger_write_path_policy_phase );
          ( "ledgerWritePathPolicyStatus",
            `String ledger_write_path_policy_status );
          ( "ledgerWritePathFailureCode",
            `String ledger_write_path_failure_code );
          ( "ledgerWritePathSelectionPolicy",
            `String ledger_write_path_selection_policy );
          ( "selectedBranchLedgerWriteTargets",
            string_list_json selected_branch_ledger_write_targets );
          ( "selectedBranchLedgerWriteTargetCount",
            `Int (List.length selected_branch_ledger_write_targets) );
          ( "pathSensitiveLedgerWriteTargets",
            string_list_json path_sensitive_expected_ledger_write_targets );
          ( "pathSensitiveLedgerWriteTargetCount",
            `Int (List.length path_sensitive_expected_ledger_write_targets) );
          ( "pathSensitiveLedgerWriteFailures",
            string_list_json proof_output_contract_path_sensitive_failures );
          ( "requiredProofOutputCount",
            `Int required_proof_output_count );
          ( "requiredLedgerWriteOutputCount",
            `Int required_ledger_write_output_count );
          ( "requiredMapLedgerWriteOutputCount",
            `Int required_map_ledger_write_output_count );
          ( "requiredReturnOutputCount",
            `Int required_return_output_count );
          ( "runtimeInputValueStatus",
            `String runtime_input_value_status );
          ("readyForReplay", `Bool ready_for_replay);
          ("proofGenerationInvoked", `Bool proof_generation_invoked);
          ("verificationInvoked", `Bool verification_invoked);
          ("proofRunnerInvocation", runner_invocation);
          ("proofOutput", proof_output);
          ("verificationOutput", verification_output);
          ("verifierResult", verifier_result);
          ("proofRunnerOutputValidation", proof_output_validation);
          ("proofRunnerOutputValidationStatus", `String output_validation_status);
          ("proofRunnerSucceeded", `Bool proof_runner_succeeded);
          ( "proofRunnerSuccessTrusted",
            `Bool (proof_runner_succeeded && runner_contract_verified) );
          ( "officialSuccessGateStatus",
            `String
              (if incomplete_replay_coverage then
                 "blocked-incomplete-proof-circuit-replay-coverage"
               else if proof_runner_succeeded && runner_contract_verified then
                 "proof-runner-success-trusted"
               else if proof_runner_succeeded then
                 "blocked-unverified-proof-runner-contract"
               else "proof-runner-not-successful") );
          ( "plannedInvocationContract",
            `Assoc
              [
                ("subcommand", `String "prove-and-verify");
                ( "argv",
                  string_list_json
                    [
                      "<runner>";
                      "prove-and-verify";
                      "<contract.midnight-abi.json>";
                      "<contract.proof-artifacts.json>";
                      "<replay-input.json>";
                      "<proof-output.json>";
                      "<verification-output.json>";
                    ] );
              ] );
          ( "failurePhases",
            `Assoc
              [
                ("publicInputs", `String "input-adapter");
                ("ledgerSnapshots", `String "input-adapter");
                ("witnessReturns", `String "proof-setup");
                ("contractReject", `String "contract-reject");
                ("proofGeneration", `String "proof-generation");
                ("verification", `String "verifier-reject");
              ] );
          ("blockers", string_list_json failures);
          ("failures", string_list_json failures);
        ("message", `String message);
      ]
      @ extra_fields
    in
    let json = `Assoc fields
    in
    {
      proof_runner_status = status;
      proof_runner_version_probe_status = version_probe_status;
      proof_runner_version_probe_result = version_probe_result;
      proof_runner_tool_version = tool_version;
      proof_runner_ready_for_replay = ready_for_replay;
      proof_runner_invoked = proof_generation_invoked;
      proof_runner_succeeded;
      proof_runner_failures = failures;
      proof_runner_json = json;
    }
  in
  if not requested_official then
    not_run ~status:"not-requested"
      ~version_probe_status:"not-run-not-requested"
      ~tool_version:None ~version_probe:`Null ~ready_for_replay:false
      ~failures:[]
      ~message:
        "Official proof-runner replay was not requested for this backend mode."
      ()
  else if proof_output_contract_pre_run_failures <> [] then
    not_run ~status:"proof-runner-output-contract-invalid"
      ~version_probe_status:"not-run-output-contract-invalid"
      ~tool_version:None ~version_probe:`Null ~ready_for_replay:false
      ~failures:proof_output_contract_pre_run_failures
      ~message:
        (if proof_output_contract_duplicate_failures <> [] then
           "Official proof-runner replay is blocked because the expected proof output contract contains repeated ledger-write targets. CABOL currently rejects repeated disclosed writes to the same ledger field under reject-repeated-targets-v1."
         else
           "Official proof-runner replay is blocked because the expected proof output contract contains path-sensitive ledger writes. CABOL currently blocks disclosed ledger writes inside branch paths under block-path-sensitive-ledger-writes-v1 until branch/path runtime write semantics are lowered.")
      ()
  else if not proof_artifacts_ready then
    not_run ~status:"blocked-before-proof-artifacts"
      ~version_probe_status:"not-run-proof-artifacts-not-ready"
      ~tool_version:None ~version_probe:`Null ~ready_for_replay:false
      ~failures:
        (unique_strings
           ("official-proof-runner-proof-artifacts-not-ready"
           :: proof_artifact_failures))
      ~message:
        "Official proof-runner replay is blocked until current official text, binary ZKIR, prover-key, and verifier-key artifacts are trusted."
      ()
  else if String.equal runner_pin_validation_status "invalid-pin" then
    not_run ~status:"proof-runner-contract-pin-invalid"
      ~version_probe_status:"not-run-invalid-proof-runner-pin"
      ~tool_version:None ~version_probe:`Null ~ready_for_replay:false
      ~failures:
        (unique_strings
           ("official-proof-runner-contract-pin-invalid" :: runner_pin_failures))
      ~message:
        "Current official proof artifacts are available, but the configured proof-runner contract pin is invalid; CABOL did not probe or invoke the proof runner."
      ()
  else
    match runner_command, runner_available with
    | None, _ ->
        not_run ~status:"proof-runner-tool-not-configured"
          ~version_probe_status:"not-run-tool-not-configured"
          ~tool_version:None ~version_probe:`Null ~ready_for_replay:false
          ~failures:[ "official-proof-runner-not-configured" ]
          ~message:
            "Current official proof artifacts are available, but no official proof-runner command is configured."
          ()
    | Some _, Some false ->
        not_run ~status:"proof-runner-tool-missing"
          ~version_probe_status:"not-run-tool-missing"
          ~tool_version:None ~version_probe:`Null ~ready_for_replay:false
          ~failures:[ "official-proof-runner-unavailable" ]
          ~message:
            "Current official proof artifacts are available, but the configured proof-runner command is missing."
          ()
    | Some command, _ ->
        let version_command =
          Printf.sprintf "%s %s" (Filename.quote command)
            (Filename.quote version_arg)
        in
        let version_probe, version_probe_reuse_status =
          match preflight_version_probe_result with
          | Some result
            when String.equal result.captured_command version_command ->
              (result, "reused-preflight-version-probe")
          | _ -> (run_captured_shell_command version_command, "fresh-version-probe")
        in
        let not_run =
          not_run ~version_probe_result:(Some version_probe)
            ~version_probe_reuse_status
        in
        let version_stdout = String.trim version_probe.captured_stdout in
        if version_probe.captured_exit_code <> 0 || version_stdout = "" then
          not_run ~status:"proof-runner-version-probe-failed"
            ~version_probe_status:"version-probe-failed"
            ~tool_version:None
            ~version_probe:(captured_command_json version_probe)
            ~ready_for_replay:false
            ~failures:[ "official-proof-runner-version-probe-failed" ]
            ~message:
              "The configured official proof runner failed its version probe; CABOL did not attempt proof generation."
            ()
        else
          match (replay_input_path, proof_artifacts_file) with
          | None, _ ->
              not_run
                ~status:"proof-runner-contract-ready-runtime-inputs-required"
                ~version_probe_status:"version-probe-succeeded"
                ~tool_version:(Some version_stdout)
                ~version_probe:(captured_command_json version_probe)
                ~ready_for_replay:true
                ~failures:
                  [ "official-proof-runner-replay-inputs-not-supplied" ]
                ~message:
                  "Current official proof artifacts and a version-probed proof runner are available. CABOL still needs explicit replay input values before it can invoke local proof generation and verification."
                ()
          | Some _, None ->
              not_run
                ~status:"proof-runner-contract-ready-proof-index-required"
                ~version_probe_status:"version-probe-succeeded"
                ~tool_version:(Some version_stdout)
                ~version_probe:(captured_command_json version_probe)
                ~ready_for_replay:false
                ~failures:
                  [ "official-proof-runner-proof-artifact-index-not-written" ]
                ~message:
                  "A replay input was supplied, but CABOL has not written the proof artifact index needed by the proof runner yet."
                ()
	          | Some replay_input, Some proof_artifacts ->
	              let expansion =
	                official_replay_input_expansion ~output_dir replay_input
	              in
	              let expansion_fields =
	                [
	                  ( "replayInputExpansion",
	                    expansion.replay_input_expansion_json );
	                ]
	              in
	              if expansion.replay_input_expansion_failures <> [] then
	                not_run
	                  ~status:"proof-runner-replay-input-validation-failed"
	                  ~version_probe_status:"version-probe-succeeded"
	                  ~tool_version:(Some version_stdout)
	                  ~version_probe:(captured_command_json version_probe)
	                  ~runtime_input_value_status:"invalid"
	                  ~replay_input_validation_status:
	                    expansion.replay_input_expansion_status
	                  ~replay_input_validation:
	                    expansion.replay_input_expansion_json
	                  ~ready_for_replay:false
	                  ~failures:expansion.replay_input_expansion_failures
	                  ~extra_fields:expansion_fields
	                  ~message:
	                    "The configured replay input bundle failed wrapper validation; CABOL did not invoke proof generation."
	                  ()
	              else
	                let run_replay_input replay_input =
	                  let validation =
	                    official_replay_input_validation_json ~requested_official
	                      ~output_dir ~midnight_abi
	                      ~proof_artifacts_file:proof_artifacts
	                      ~replay_input_path:(Some replay_input)
	                      ~ledger_v9 ()
	                  in
	                  if not validation.replay_input_valid then
	                    let runtime_status =
	                      match validation.replay_input_status with
	                      | "missing-file" | "empty-file" | "invalid-json" ->
	                          "missing"
	                      | _ -> "invalid"
	                    in
	                    Error
	                      (not_run
	                         ~status:
	                           "proof-runner-replay-input-validation-failed"
	                         ~version_probe_status:"version-probe-succeeded"
	                         ~tool_version:(Some version_stdout)
	                         ~version_probe:(captured_command_json version_probe)
	                         ~runtime_input_value_status:runtime_status
	                         ~replay_input_validation_status:
	                           validation.replay_input_status
	                         ~replay_input_validation:validation.replay_input_json
	                         ~ready_for_replay:false
	                         ~failures:validation.replay_input_failures
	                         ~extra_fields:expansion_fields
	                         ~message:
	                           "The configured replay input failed ABI input-adapter or proof-setup validation; CABOL did not invoke proof generation."
	                         ())
	                  else
	                    let circuit =
	                      Option.value validation.replay_input_circuit
	                        ~default:"unknown"
	                    in
	                    let rel_proof_output =
	                      official_direct_artifact_path circuit "proof.json"
	                    in
	                    let rel_verification_output =
	                      official_direct_artifact_path circuit "verification.json"
	                    in
	                    let proof_output =
	                      Filename.concat output_dir rel_proof_output
	                    in
	                    let verification_output =
	                      Filename.concat output_dir rel_verification_output
	                    in
	                    let stale_outputs =
	                      [
	                        (rel_proof_output, proof_output);
	                        (rel_verification_output, verification_output);
	                      ]
	                      |> List.filter_map (fun (rel, full) ->
	                             if Sys.file_exists full then
	                               Some
	                                 ("official-proof-runner-stale-output:" ^ rel)
	                             else None)
	                    in
	                    if stale_outputs <> [] then
	                      Error
	                        (not_run ~status:"proof-runner-output-stale"
	                           ~version_probe_status:"version-probe-succeeded"
	                           ~tool_version:(Some version_stdout)
	                           ~version_probe:(captured_command_json version_probe)
	                           ~runtime_input_value_status:"validated"
	                           ~replay_input_validation_status:
	                             validation.replay_input_status
	                           ~replay_input_validation:validation.replay_input_json
	                           ~ready_for_replay:false ~failures:stale_outputs
	                           ~extra_fields:expansion_fields
	                           ~message:
	                             "Existing proof-runner output files are present; CABOL will not overwrite them during the current compile."
	                           ())
	                    else
	                      let midnight_abi_path =
	                        Filename.concat output_dir midnight_abi_artifact_name
	                      in
		                      let command_text =
		                        official_proof_runner_command
		                          ~prove_and_verify_template:
		                            (Option.bind
		                               official_proof_runner_config.runner_contract_pin
		                               (fun pin ->
		                                 pin.proof_runner_prove_and_verify_command))
		                          ~runner_command:command
		                          ~midnight_abi:midnight_abi_path
		                          ~proof_artifacts ~replay_input
		                          ~proof_output ~verification_output
		                      in
	                      let invocation =
	                        run_captured_shell_command command_text
	                      in
	                      let invocation_json =
	                        captured_command_json invocation
	                      in
	                      if invocation.captured_exit_code <> 0 then
	                        Error
	                          (not_run
	                             ~status:"proof-runner-invocation-failed"
	                             ~version_probe_status:"version-probe-succeeded"
	                             ~tool_version:(Some version_stdout)
	                             ~version_probe:
	                               (captured_command_json version_probe)
	                             ~runtime_input_value_status:"validated"
	                             ~replay_input_validation_status:
	                               validation.replay_input_status
	                             ~replay_input_validation:
	                               validation.replay_input_json
	                             ~proof_generation_invoked:true
	                             ~verification_invoked:false
	                             ~runner_invocation:invocation_json
	                             ~output_validation_status:
	                               "not-run-invocation-not-successful"
	                             ~ready_for_replay:false
	                             ~failures:
	                               [
	                                 "official-proof-runner-invocation-failed";
	                               ]
	                             ~extra_fields:expansion_fields
	                             ~message:
	                               "The configured proof runner was invoked, but prove-and-verify failed."
	                             ())
	                      else
	                        let proof_output_json =
	                          absolute_file_sha256_status_json proof_output
	                        in
	                        let verification_output_json =
	                          absolute_file_sha256_status_json verification_output
	                        in
	                        let proof_output_failures =
	                          if absolute_file_size proof_output = None then
	                            [
	                              "official-proof-runner-missing-proof-output:"
	                              ^ rel_proof_output;
	                            ]
	                          else if absolute_file_size proof_output = Some 0 then
	                            [
	                              "official-proof-runner-empty-proof-output:"
	                              ^ rel_proof_output;
	                            ]
	                          else []
	                        in
	                        let verification_output_file_failures =
	                          if absolute_file_size verification_output = None then
	                            [
	                              "official-proof-runner-missing-verification-output:"
	                              ^ rel_verification_output;
	                            ]
	                          else if
	                            absolute_file_size verification_output = Some 0
	                          then
	                            [
	                              "official-proof-runner-empty-verification-output:"
	                              ^ rel_verification_output;
	                            ]
	                          else []
	                        in
	                        let ( proof_output_validation,
	                              proof_output_schema_failures ) =
	                          proof_output_validation_json
	                            ~expected_circuit:circuit
	                            ~output_contract:proof_output_contract
	                            ~proof_output
	                            ~proof_output_file_failures:
	                              proof_output_failures
	                        in
	                        let verifier_result, verification_failures =
	                          verifier_result_from_output
	                            ~expected_circuit:circuit ~verification_output
	                            ~verification_output_file_failures
	                        in
	                        let output_failures =
	                          proof_output_failures
	                          @ proof_output_schema_failures
	                          @ verification_output_file_failures
	                        in
	                        let failures =
	                          output_failures @ verification_failures
	                        in
	                        if failures <> [] then
	                          let status =
	                            if
	                              failures
	                              = [
	                                  "official-proof-runner-verifier-rejected";
	                                ]
	                            then "proof-runner-verifier-rejected"
	                            else if List.for_all is_contract_reject_failure failures
	                            then "proof-runner-contract-rejected"
	                            else "proof-runner-output-validation-failed"
	                          in
	                          Error
	                            (not_run ~status
	                               ~version_probe_status:
	                                 "version-probe-succeeded"
	                               ~tool_version:(Some version_stdout)
	                               ~version_probe:
	                                 (captured_command_json version_probe)
	                               ~runtime_input_value_status:"validated"
	                               ~replay_input_validation_status:
	                                 validation.replay_input_status
	                               ~replay_input_validation:
	                                 validation.replay_input_json
	                               ~proof_generation_invoked:true
	                               ~verification_invoked:true
	                               ~runner_invocation:invocation_json
	                               ~proof_output:proof_output_json
	                               ~verification_output:verification_output_json
	                               ~verifier_result
	                               ~proof_output_validation
	                               ~output_validation_status:
	                                 "proof-runner-output-validation-failed"
	                               ~ready_for_replay:false ~failures
	                               ~extra_fields:expansion_fields
	                               ~message:
	                                 "The proof runner exited successfully, but proof or verification outputs failed validation."
	                               ())
	                        else
	                          Ok
	                            {
	                              verified_replay_circuit = circuit;
	                              verified_replay_input_path = replay_input;
	                              verified_replay_input_validation =
	                                validation.replay_input_json;
	                              verified_replay_invocation = invocation_json;
	                              verified_replay_proof_output =
	                                proof_output_json;
	                              verified_replay_verification_output =
	                                verification_output_json;
	                              verified_replay_verifier_result =
	                                verifier_result;
	                              verified_replay_output_validation =
	                                proof_output_validation;
	                            }
	                in
	                let rec run_all acc = function
	                  | [] -> Ok (List.rev acc)
	                  | replay_input :: rest -> (
	                      match run_replay_input replay_input with
	                      | Error result -> Error result
	                      | Ok run -> run_all (run :: acc) rest)
	                in
	                match run_all [] expansion.expanded_replay_input_paths with
	                | Error result -> result
	                | Ok runs ->
	                    let replay_circuits =
	                      List.map
	                        (fun run -> run.verified_replay_circuit)
	                        runs
	                    in
	                    let covered_replay_circuit_names,
	                        missing_replay_circuit_names,
	                        replay_coverage_status =
	                      replay_coverage_for_selected_many replay_circuits
	                    in
	                    let duplicate_replay_circuit_failures =
	                      let rec loop seen duplicates = function
	                        | [] -> List.rev duplicates
	                        | circuit :: rest ->
	                            let normalized =
	                              normalized_replay_name circuit
	                            in
	                            if List.mem normalized seen then
	                              loop seen
	                                (("official-proof-runner-replay-duplicate-covered-circuit:"
	                                  ^ circuit)
	                                :: duplicates)
	                                rest
	                            else loop (normalized :: seen) duplicates rest
	                      in
	                      loop [] [] replay_circuits
	                    in
	                    let replay_coverage_failures =
	                      if
	                        missing_replay_circuit_names = []
	                        && duplicate_replay_circuit_failures = []
	                      then []
	                      else
	                        proof_runner_replay_coverage_failure
	                        :: duplicate_replay_circuit_failures
	                    in
	                    let untrusted_runner_failures =
	                      unique_strings
	                        ([
	                           "official-success-disabled-unverified-proof-runner-contract";
	                         ]
	                        @
	                        match runner_pin_validation_status with
	                        | "no-pin-provided" ->
	                            [
	                              "official-proof-runner-contract-pin-not-provided";
	                            ]
	                            @
	                            if runner_contract_legacy_verified then
	                              [
	                                "official-proof-runner-legacy-verified-flag-untrusted";
	                              ]
	                            else []
	                        | "valid-pin-shape-unverified" ->
	                            [
	                              "official-proof-runner-contract-pin-unverified";
	                            ]
	                        | _ -> [])
	                    in
	                    let proof_runner_failures =
	                      if runner_contract_verified then
	                        replay_coverage_failures
	                      else untrusted_runner_failures
	                    in
	                    let status =
	                      if not runner_contract_verified then
	                        "proof-runner-prove-and-verify-succeeded-untrusted"
	                      else if replay_coverage_failures = [] then
	                        "proof-runner-prove-and-verify-succeeded-verified"
	                      else
	                        "proof-runner-prove-and-verify-succeeded-incomplete-replay-coverage"
	                    in
	                    let primary_or_list field =
	                      match runs with
	                      | [ run ] -> field run
	                      | _ -> `List (List.map field runs)
	                    in
	                    let replay_input_validation =
	                      match runs with
	                      | [ run ] -> run.verified_replay_input_validation
	                      | _ ->
	                          `Assoc
	                            [
	                              ( "format",
	                                `String
	                                  "cabol-official-proof-runner-replay-bundle-validation" );
	                              ("version", `Int 1);
	                              ( "status",
	                                `String "replay-bundle-inputs-valid" );
	                              ( "replayInputExpansion",
	                                expansion.replay_input_expansion_json );
	                              ( "replayInputValidations",
	                                `List
	                                  (List.map
	                                     (fun run ->
	                                       run.verified_replay_input_validation)
	                                     runs) );
	                              ("payloadRedacted", `Bool true);
	                            ]
	                    in
	                    let replay_input_validation_status =
	                      match runs with
	                      | [ _ ] -> "replay-input-valid"
	                      | _ -> "replay-bundle-inputs-valid"
	                    in
	                    let aggregate_fields =
	                      expansion_fields
	                      @ [
	                          ( "proofRunnerReplayRunCount",
	                            `Int (List.length runs) );
	                          ( "proofRunnerReplayRuns",
	                            `List
	                              (List.map
	                                 official_verified_replay_run_summary_json
	                                 runs) );
	                          ( "proofRunnerReplayBundleInput",
	                            `Bool expansion.replay_input_expansion_is_bundle
	                          );
	                          ( "proofRunnerInvocations",
	                            `List
	                              (List.map
	                                 (fun run ->
	                                   run.verified_replay_invocation)
	                                 runs) );
	                          ( "proofOutputs",
	                            `List
	                              (List.map
	                                 (fun run ->
	                                   run.verified_replay_proof_output)
	                                 runs) );
	                          ( "verificationOutputs",
	                            `List
	                              (List.map
	                                 (fun run ->
	                                   run.verified_replay_verification_output)
	                                 runs) );
	                          ( "verifierResults",
	                            `List
	                              (List.map
	                                 (fun run ->
	                                   run.verified_replay_verifier_result)
	                                 runs) );
	                          ( "proofRunnerOutputValidations",
	                            `List
	                              (List.map
	                                 (fun run ->
	                                   run
	                                     .verified_replay_output_validation)
	                                 runs) );
	                        ]
	                    in
	                    not_run ~status
	                      ~version_probe_status:"version-probe-succeeded"
	                      ~tool_version:(Some version_stdout)
	                      ~version_probe:(captured_command_json version_probe)
	                      ~runtime_input_value_status:"validated"
	                      ~replay_input_validation_status
	                      ~replay_input_validation
	                      ~proof_generation_invoked:true
	                      ~verification_invoked:true ~proof_runner_succeeded:true
	                      ~runner_invocation:
	                        (primary_or_list (fun run ->
	                             run.verified_replay_invocation))
	                      ~proof_output:
	                        (primary_or_list (fun run ->
	                             run.verified_replay_proof_output))
	                      ~verification_output:
	                        (primary_or_list (fun run ->
	                             run.verified_replay_verification_output))
	                      ~verifier_result:
	                        (primary_or_list (fun run ->
	                             run.verified_replay_verifier_result))
	                      ~proof_output_validation:
	                        (primary_or_list (fun run ->
	                             run.verified_replay_output_validation))
	                      ~output_validation_status:
	                        "proof-runner-outputs-present-verified"
	                      ~ready_for_replay:true
	                      ~covered_replay_circuit_names
	                      ~missing_replay_circuit_names
	                      ~replay_coverage_status
	                      ~failures:proof_runner_failures
	                      ~extra_fields:aggregate_fields
	                      ~message:
	                        (if not runner_contract_verified then
	                           "The configured proof runner produced non-empty proof and verifier-success outputs. CABOL still keeps official success disabled until a valid official proof-runner contract pin verifies the runner/tool contract."
	                         else if replay_coverage_failures = [] then
	                           "The configured proof runner produced trusted proof and verifier-success outputs for every proof-required circuit under an explicitly verified runner contract."
	                         else
	                           "The configured proof runner produced trusted proof and verifier-success outputs, but proof-circuit replay coverage is incomplete; CABOL keeps official-direct success blocked until every proof circuit is covered.")
	                      ()

let json_string_byte_length name json =
  match json_string_opt name json with
  | Some value -> `Int (String.length value)
  | None -> `Null

let json_string_digest name json =
  match json_string_opt name json with
  | Some value -> `String (Digest.string value |> Digest.to_hex)
  | None -> `Null

let json_string_digest_algorithm name json =
  match json_string_opt name json with
  | Some _ -> `String "md5"
  | None -> `Null

let json_string_present name json =
  match json_string_opt name json with Some _ -> `Bool true | None -> `Bool false

let json_value_present = function `Null -> false | _ -> true

let json_value_digest json =
  if json_value_present json then
    `String (Digest.string (Yojson.Safe.to_string json) |> Digest.to_hex)
  else `Null

let json_value_digest_algorithm json =
  if json_value_present json then `String "md5" else `Null

let command_summary_json ~kind ?(plan = `Null) json =
  let plan_present = json_value_present plan in
  let absent =
    `Assoc
      [
        ( "format",
          `String Official_external_contract.command_summary_schema_format );
        ( "version",
          `Int Official_external_contract.command_summary_schema_version );
        ("kind", `String kind);
        ("present", `Bool plan_present);
        ("planPresent", `Bool plan_present);
        ("plan", plan);
        ("planDigest", json_value_digest plan);
        ("planDigestAlgorithm", json_value_digest_algorithm plan);
        ("executionResultPresent", `Bool false);
        ("executed", `Bool false);
        ("command", `Null);
        ("commandPresent", `Bool false);
        ("commandByteLength", `Null);
        ("commandDigest", `Null);
        ("commandDigestAlgorithm", `Null);
        ("status", `String "not-run");
        ("exitCode", `Null);
        ("stdoutPresent", `Bool false);
        ("stdoutByteLength", `Null);
        ("stdoutDigest", `Null);
        ("stdoutDigestAlgorithm", `Null);
        ("stderrPresent", `Bool false);
        ("stderrByteLength", `Null);
        ("stderrDigest", `Null);
        ("stderrDigestAlgorithm", `Null);
        ( "summaryRedaction",
          `String "stdout-stderr-length-and-digest-only-v1" );
      ]
  in
  match json with
  | `Assoc _ ->
      `Assoc
        [
          ( "format",
            `String Official_external_contract.command_summary_schema_format
          );
          ( "version",
            `Int Official_external_contract.command_summary_schema_version );
          ("kind", `String kind);
          ("present", `Bool true);
          ("planPresent", `Bool plan_present);
          ("plan", plan);
          ("planDigest", json_value_digest plan);
          ("planDigestAlgorithm", json_value_digest_algorithm plan);
          ("executionResultPresent", `Bool true);
          ("executed", `Bool true);
          ("command", field_or_null "command" json);
          ("commandPresent", json_string_present "command" json);
          ("commandByteLength", json_string_byte_length "command" json);
          ("commandDigest", json_string_digest "command" json);
          ( "commandDigestAlgorithm",
            json_string_digest_algorithm "command" json );
          ("status", field_or_null "status" json);
          ("exitCode", field_or_null "exitCode" json);
          ("stdoutPresent", json_string_present "stdout" json);
          ("stdoutByteLength", json_string_byte_length "stdout" json);
          ("stdoutDigest", json_string_digest "stdout" json);
          ( "stdoutDigestAlgorithm",
            json_string_digest_algorithm "stdout" json );
          ("stderrPresent", json_string_present "stderr" json);
          ("stderrByteLength", json_string_byte_length "stderr" json);
          ("stderrDigest", json_string_digest "stderr" json);
          ( "stderrDigestAlgorithm",
            json_string_digest_algorithm "stderr" json );
          ( "summaryRedaction",
            `String "stdout-stderr-length-and-digest-only-v1" );
        ]
  | _ -> absent

let absolute_file_status_from_json_path name json =
  match json_string_opt name json with
  | Some path -> absolute_file_status_json path
  | None -> `Null

let absolute_file_sha256_status_from_json_path name json =
  match json_string_opt name json with
  | Some path -> absolute_file_sha256_status_json path
  | None -> `Null

let proof_runner_phase_from_failure failure =
  match String.split_on_char ':' failure with
  | _code :: ("input-adapter" as phase) :: _ -> Some phase
  | _code :: ("proof-setup" as phase) :: _ -> Some phase
  | _code :: ("contract-reject" as phase) :: _ -> Some phase
  | _code :: ("proof-output" as phase) :: _ -> Some phase
  | _code :: ("verification" as phase) :: _ -> Some phase
  | _ ->
      if
        String.equal failure
          "official-proof-runner-replay-incomplete-proof-circuit-coverage"
      then Some "replay-coverage"
      else None

let verifier_output_failure_phase failure =
  let verification_file_failure =
    string_has_prefix
      ~prefix:"official-proof-runner-missing-verification-output:" failure
    || string_has_prefix
         ~prefix:"official-proof-runner-empty-verification-output:" failure
  in
  if verification_file_failure then Some "verification"
  else
    match failure with
    | "official-proof-runner-verification-output-invalid-json"
    | "official-proof-runner-verification-output-not-object"
    | "official-proof-runner-verification-circuit-missing"
    | "official-proof-runner-verification-circuit-mismatch"
    | "official-proof-runner-verification-success-flag-not-boolean"
    | "official-proof-runner-verification-success-flag-conflict"
    | "official-proof-runner-verification-success-flag-missing" ->
        Some "verification"
    | _ -> None

let proof_runner_prefixed_failure_kinds =
  [
    ( "official-proof-runner-missing-proof-output",
      "proof-output",
      "proofOutput" );
    ("official-proof-runner-empty-proof-output", "proof-output", "proofOutput");
    ( "official-proof-runner-missing-verification-output",
      "verification",
      "verificationOutput" );
    ( "official-proof-runner-empty-verification-output",
      "verification",
      "verificationOutput" );
    ("official-proof-runner-stale-output", "artifact", "artifact");
    ( "official-proof-runner-replay-duplicate-covered-circuit",
      "replay-coverage",
      "coveredCircuit" );
    ("official-proof-tool-missing-input", "artifact", "proofArtifactInput");
    ("official-proof-tool-empty-input", "artifact", "proofArtifactInput");
    ( "official-proof-tool-missing-or-empty-input",
      "artifact",
      "proofArtifactInput" );
    ("official-proof-tool-missing-output", "artifact", "proofArtifactOutput");
    ("official-proof-tool-empty-output", "artifact", "proofArtifactOutput");
    ( "fake-official-proof-tool-missing-output",
      "artifact",
      "proofArtifactOutput" );
    ("fake-official-proof-tool-empty-output", "artifact", "proofArtifactOutput");
    ("fake-official-proof-tool-stale-output", "artifact", "proofArtifactOutput");
  ]

let proof_runner_prefixed_failure_parts failure =
  proof_runner_prefixed_failure_kinds
  |> List.find_map (fun (code, phase, section) ->
         let prefix = code ^ ":" in
         if string_has_prefix ~prefix failure then
           let prefix_len = String.length prefix in
           let name =
             String.sub failure prefix_len
               (String.length failure - prefix_len)
           in
           Some (code, phase, Some section, Some name)
         else None)

let proof_runner_stable_failure_code failure =
  match String.split_on_char ':' failure with
  | code :: "contract-reject" :: _ -> code
  | _ -> (
      match proof_runner_prefixed_failure_parts failure with
      | Some (code, _, _, _) -> code
      | None -> failure)

let official_proof_runner_machine_phase ~status ~failures =
  match failures |> List.find_map proof_runner_phase_from_failure with
  | Some phase -> phase
  | None -> (
      match failures |> List.find_map verifier_output_failure_phase with
      | Some phase -> phase
      | None -> (
          match status with
          | "not-requested" -> "configuration"
          | "blocked-before-proof-artifacts"
          | "proof-runner-output-stale"
          | "proof-runner-contract-ready-proof-index-required" ->
              "artifact"
          | "proof-runner-tool-not-configured" | "proof-runner-tool-missing" ->
              "tool-discovery"
          | "proof-runner-version-probe-failed" -> "tool-version"
          | "proof-runner-contract-ready-runtime-inputs-required"
          | "proof-runner-replay-input-validation-failed" ->
              "input-adapter"
          | "proof-runner-contract-rejected" -> "contract-reject"
          | "proof-runner-invocation-failed" -> "proof-generation"
          | "proof-runner-output-contract-invalid" -> "proof-output"
          | "proof-runner-output-validation-failed" -> "proof-output"
          | "proof-runner-verifier-rejected" -> "verifier-reject"
          | "proof-runner-prove-and-verify-succeeded-incomplete-replay-coverage"
            ->
              "replay-coverage"
          | "proof-runner-prove-and-verify-succeeded-untrusted"
          | "proof-runner-prove-and-verify-succeeded-verified" ->
              "verification"
          | _ -> "proof-runner"))

let official_proof_runner_machine_code ~status ~succeeded ~failures =
  if succeeded then status
  else
    match failures with
    | first :: _ -> proof_runner_stable_failure_code first
    | [] -> status

let official_proof_runner_replay_outcome ~status ~invoked ~succeeded =
  if String.equal status "not-requested" then "not-requested"
  else if String.equal status "proof-runner-prove-and-verify-succeeded-verified"
  then "success-verified"
  else if
    String.equal status
      "proof-runner-prove-and-verify-succeeded-incomplete-replay-coverage"
  then "success-trusted-incomplete-replay-coverage"
  else if succeeded then "success-untrusted"
  else if invoked then "runner-failed"
  else "blocked-before-runner-invocation"

let proof_runner_failure_parts ~status failure =
  match String.split_on_char ':' failure with
  | code :: ("input-adapter" as phase) :: section :: name_parts
  | code :: ("proof-setup" as phase) :: section :: name_parts
  | code :: ("contract-reject" as phase) :: section :: name_parts
  | code :: ("proof-output" as phase) :: section :: name_parts
  | code :: ("verification" as phase) :: section :: name_parts ->
      let name =
        match name_parts with [] -> None | _ -> Some (String.concat ":" name_parts)
      in
      (code, phase, Some section, name)
  | code :: ("input-adapter" as phase) :: []
  | code :: ("proof-setup" as phase) :: []
  | code :: ("contract-reject" as phase) :: []
  | code :: ("proof-output" as phase) :: []
  | code :: ("verification" as phase) :: [] ->
      (code, phase, None, None)
  | _ ->
      (match proof_runner_prefixed_failure_parts failure with
      | Some parts -> parts
      | None ->
          let phase =
            official_proof_runner_machine_phase ~status ~failures:[ failure ]
          in
          (failure, phase, None, None))

let official_proof_runner_machine_message phase =
  match phase with
  | "input-adapter" ->
      "Proof-runner replay input validation failed before proof generation."
  | "proof-setup" ->
      "Proof-runner witness replay validation failed before proof generation."
  | "proof-generation" ->
      "The proof runner was invoked, but proof generation failed."
  | "contract-reject" ->
      "The proof runner observed a contract-level rejection."
  | "proof-output" ->
      "The proof runner produced output that failed local proof-output validation."
  | "verification" ->
      "The verifier output failed local schema or consistency validation."
  | "verifier-reject" ->
      "The verifier rejected the generated proof or public inputs."
  | "replay-coverage" ->
      "Trusted replay did not cover every proof-required circuit."
  | "artifact" ->
      "Proof-runner artifact lifecycle state blocked proof generation."
  | "tool-discovery" ->
      "Proof-runner tool discovery failed before proof generation."
  | "tool-version" ->
      "Proof-runner version probing failed before proof generation."
  | "configuration" ->
      "Proof-runner replay was not requested for this compile."
  | _ -> "Proof-runner replay failed before official-direct promotion."

let official_proof_runner_machine_diagnostics ~contract_name ~backend_mode
    ~status ~outcome ~runner_json failures =
  let replay_input_path = json_string_opt "replayInputPath" runner_json in
  let proof_output = field_or_null "proofOutput" runner_json in
  let verification_output = field_or_null "verificationOutput" runner_json in
  failures
  |> List.map (fun failure ->
         let code, phase, section, name =
           proof_runner_failure_parts ~status failure
         in
         let contract_reject_fields =
           if String.equal phase "contract-reject" then
             [
               ("failurePhase", `String "contract-reject");
               ("diagnosticKind", `String "observed-contract-reject");
               ("observedFailure", `Bool true);
               ("contractRejectCode", option_string_json name);
             ]
           else []
         in
         `Assoc
           ([
              ("target", `String "MIDNIGHT-ZKIR-V1");
              ("backendMode", `String (backend_mode_name backend_mode));
              ("phase", `String phase);
              ("layer", `String "official-proof-runner-replay");
              ("code", `String code);
            ]
           @ contract_reject_fields
           @ [
               ("locationKind", `String "official-proof-runner-replay-artifact");
               ( "location",
                 `Assoc
                   [
                     ( "kind",
                       `String "official-proof-runner-replay-artifact" );
                     ( "artifact",
                       `String official_proof_runner_replay_artifact_name );
                     ("contract", `String contract_name);
                     ("status", `String status);
                     ("outcome", `String outcome);
                     ("failure", `String failure);
                     ("section", option_string_json section);
                     ("name", option_string_json name);
                     ("replayInputPath", option_string_json replay_input_path);
                     ("proofOutput", proof_output);
                     ("verificationOutput", verification_output);
                   ] );
               ( "redactionStatus",
                 `String
                   "replay-input-payloads-and-runner-stdout-stderr-redacted" );
               ( "humanMessage",
                 `String (official_proof_runner_machine_message phase) );
             ]))

let official_proof_runner_machine_summary_json ~contract_name ~backend_mode
    official_proof_runner_contract =
  let status = official_proof_runner_contract.proof_runner_status in
  let failures = official_proof_runner_contract.proof_runner_failures in
  let runner_json = official_proof_runner_contract.proof_runner_json in
  let invoked = official_proof_runner_contract.proof_runner_invoked in
  let succeeded = official_proof_runner_contract.proof_runner_succeeded in
  let phase = official_proof_runner_machine_phase ~status ~failures in
  let code =
    official_proof_runner_machine_code ~status ~succeeded ~failures
  in
  let outcome =
    official_proof_runner_replay_outcome ~status ~invoked ~succeeded
  in
  let machine_diagnostics =
    official_proof_runner_machine_diagnostics ~contract_name ~backend_mode
      ~status ~outcome ~runner_json failures
  in
  `Assoc
    [
      ("format", `String "cabol-official-proof-runner-machine-summary");
      ("version", `Int 1);
      ("target", `String "MIDNIGHT-ZKIR-V1");
      ("backendMode", `String (backend_mode_name backend_mode));
      ("artifact", `String official_proof_runner_replay_artifact_name);
      ( "machineStatus",
        `Assoc
          [
            ("phase", `String phase);
            ("code", `String code);
            ("status", `String status);
            ("outcome", `String outcome);
            ( "readyForReplay",
              `Bool
                official_proof_runner_contract.proof_runner_ready_for_replay );
            ("proofGenerationInvoked", `Bool invoked);
            ( "verificationInvoked",
              field_or_null "verificationInvoked" runner_json );
            ("proofRunnerSucceeded", `Bool succeeded);
          ] );
      ("machineDiagnostics", `List machine_diagnostics);
      ("machineDiagnosticCount", `Int (List.length machine_diagnostics));
      ( "redactionStatus",
        `String "replay-input-payloads-and-runner-stdout-stderr-redacted" );
    ]

type official_proof_runner_digest_binding = {
  proof_runner_digest_replay_input : string option;
  proof_runner_digest_proof_artifact_index : string option;
  proof_runner_digest_trusted_artifacts : string list;
  proof_runner_digest_trusted_artifact_statuses : Yojson.Safe.t list;
  proof_runner_digest_trusted_artifact_digest_count : int;
  proof_runner_digest_status : string;
  proof_runner_digest_proof_output : Yojson.Safe.t;
  proof_runner_digest_verification_output : Yojson.Safe.t;
  proof_runner_digest_missing_fields : string list;
  proof_runner_digest_complete : bool;
}

(* MZK-J-01 digest-binding hook for R-final: byte-level verification of
   .bzkir/key/proof bytes against the real runner format lives here once
   that format is pinned. Until then the binding records digests without
   claiming runner-format verification (do not invent the format). *)
type runner_format_binding_status = Runner_format_unpinned

let runner_format_binding_status = Runner_format_unpinned

let runner_format_binding_json () =
  match runner_format_binding_status with
  | Runner_format_unpinned ->
      `Assoc
        [
          ("status", `String "runner-format-unpinned");
          ("verified", `Bool false);
          ( "policy",
            `String "record-digests-without-runner-format-verification" );
        ]

let official_proof_runner_digest_value_from_status = function
  | `Assoc _ as status -> field_or_null "contentDigest" status
  | `List statuses ->
      `List
        (List.map
           (fun status -> field_or_null "contentDigest" status)
           statuses)
  | _ -> `Null

let rec official_proof_runner_digest_json_present = function
  | `String value -> String.trim value <> ""
  | `List values ->
      values <> [] && List.for_all official_proof_runner_digest_json_present values
  | _ -> false

let official_proof_runner_digest_binding ~output_dir runner_json =
  let proof_output = field_or_null "proofOutput" runner_json in
  let verification_output = field_or_null "verificationOutput" runner_json in
  let proof_outputs =
    match field_or_null "proofOutputs" runner_json with
    | `Null -> (
        match proof_output with `List _ -> proof_output | _ -> `Null)
    | value -> value
  in
  let verification_outputs =
    match field_or_null "verificationOutputs" runner_json with
    | `Null -> (
        match verification_output with
        | `List _ -> verification_output
        | _ -> `Null)
    | value -> value
  in
  let replay_input_digest =
    Option.bind (json_string_opt "replayInputPath" runner_json)
      absolute_file_sha256_digest
  in
  (* MZK-J-01: bind the provisional proof-artifact index digest — the same
     file the replay-input digest check validates against, read with the
     same timing as artifactDigests.preReplayProofArtifactIndex (absent
     when the replay flow never wrote it; staleness across reused output
     dirs stays with artifactStalenessSummary, as for that field). *)
  let proof_artifact_index_digest =
    artifact_sha256_digest ~output_dir "contract.proof-artifacts.json"
  in
  let trusted_artifacts =
    string_list_field "trustedOfficialProofArtifacts" runner_json
  in
  let trusted_artifact_statuses =
    trusted_artifacts |> List.map (artifact_sha256_status_json ~output_dir)
  in
  let trusted_artifact_digest_count =
    trusted_artifact_statuses
    |> List.fold_left
         (fun count status ->
           match field_or_null "contentDigest" status with
           | `String _ -> count + 1
           | _ -> count)
         0
  in
  let digest_status =
    if trusted_artifacts = [] then "blocked-before-trusted-proof-artifacts"
    else if trusted_artifact_digest_count = List.length trusted_artifacts then
      "trusted-proof-artifact-digests-recorded"
    else "trusted-proof-artifact-digests-incomplete"
  in
  let proof_output_artifact =
    match proof_output with `Null -> proof_outputs | _ -> proof_output
  in
  let verification_output_artifact =
    match verification_output with
    | `Null -> verification_outputs
    | _ -> verification_output
  in
  let proof_output_digest =
    official_proof_runner_digest_value_from_status proof_output_artifact
  in
  let verification_output_digest =
    official_proof_runner_digest_value_from_status
      verification_output_artifact
  in
  let missing_fields =
    let missing = ref [] in
    let add field = missing := field :: !missing in
    if Option.is_none replay_input_digest then add "replayInputDigest";
    (if Option.is_none proof_artifact_index_digest then
       add "proofArtifactIndexDigest");
    if trusted_artifacts = [] then add "trustedOfficialProofArtifacts"
    else if trusted_artifact_digest_count <> List.length trusted_artifacts then
      add "trustedOfficialProofArtifacts.contentDigest";
    if
      not
        (official_proof_runner_digest_json_present proof_output_digest)
    then add "proofOutputDigest";
    if
      not
        (official_proof_runner_digest_json_present verification_output_digest)
    then add "verificationOutputDigest";
    List.rev !missing
  in
  {
    proof_runner_digest_replay_input = replay_input_digest;
    proof_runner_digest_proof_artifact_index = proof_artifact_index_digest;
    proof_runner_digest_trusted_artifacts = trusted_artifacts;
    proof_runner_digest_trusted_artifact_statuses = trusted_artifact_statuses;
    proof_runner_digest_trusted_artifact_digest_count =
      trusted_artifact_digest_count;
    proof_runner_digest_status = digest_status;
    proof_runner_digest_proof_output = proof_output_digest;
    proof_runner_digest_verification_output = verification_output_digest;
    proof_runner_digest_missing_fields = missing_fields;
    proof_runner_digest_complete = missing_fields = [];
  }

let official_proof_runner_replay_artifact_json ~contract_name ~backend_mode
    ~output_dir ?(official_direct_success = false)
    official_proof_runner_contract =
  let runner_json = official_proof_runner_contract.proof_runner_json in
  let redacted_runner_json = redact_command_output_fields_json runner_json in
  let status = official_proof_runner_contract.proof_runner_status in
  let failures = official_proof_runner_contract.proof_runner_failures in
  let invoked = official_proof_runner_contract.proof_runner_invoked in
  let succeeded = official_proof_runner_contract.proof_runner_succeeded in
  let phase = official_proof_runner_machine_phase ~status ~failures in
  let code = official_proof_runner_machine_code ~status ~succeeded ~failures in
  let version_probe = field_or_null "versionProbe" runner_json in
  let invocation = field_or_null "proofRunnerInvocation" runner_json in
  let proof_output = field_or_null "proofOutput" runner_json in
  let verification_output = field_or_null "verificationOutput" runner_json in
  let proof_outputs =
    match field_or_null "proofOutputs" runner_json with
    | `Null -> (
        match proof_output with `List _ -> proof_output | _ -> `Null)
    | value -> value
  in
  let verification_outputs =
    match field_or_null "verificationOutputs" runner_json with
    | `Null -> (
        match verification_output with `List _ -> verification_output | _ -> `Null)
    | value -> value
  in
  let verifier_result = field_or_null "verifierResult" runner_json in
  let version_probe_plan = field_or_null "versionProbeCommand" runner_json in
  let invocation_plan =
    field_or_null "plannedInvocationContract" runner_json
  in
  let proof_output_validation =
    field_or_null "proofRunnerOutputValidation" runner_json
  in
  let replay_input_validation =
    field_or_null "replayInputValidation" runner_json
  in
  let replay_input_top_level_shape_status =
    field_or_null "topLevelShapeStatus" replay_input_validation
  in
  let replay_input_section_shape_status =
    field_or_null "sectionShapeStatus" replay_input_validation
  in
  let replay_input_section_shapes =
    field_or_null "sectionShapes" replay_input_validation
  in
  let digest_binding =
    official_proof_runner_digest_binding ~output_dir runner_json
  in
  let replay_input_digest =
    digest_binding.proof_runner_digest_replay_input
  in
  let proof_artifact_index_digest =
    digest_binding.proof_runner_digest_proof_artifact_index
  in
  let trusted_official_proof_artifacts =
    digest_binding.proof_runner_digest_trusted_artifacts
  in
  let trusted_official_proof_artifact_statuses =
    digest_binding.proof_runner_digest_trusted_artifact_statuses
  in
  let trusted_official_proof_artifact_digest_count =
    digest_binding.proof_runner_digest_trusted_artifact_digest_count
  in
  let trusted_official_proof_artifact_digest_status =
    digest_binding.proof_runner_digest_status
  in
  let proof_output_digest =
    digest_binding.proof_runner_digest_proof_output
  in
  let verification_output_digest =
    digest_binding.proof_runner_digest_verification_output
  in
  let missing_digest_fields =
    digest_binding.proof_runner_digest_missing_fields
  in
  let digest_binding_complete =
    digest_binding.proof_runner_digest_complete
  in
  let proof_runner_success_trusted =
    match json_bool_opt "proofRunnerSuccessTrusted" runner_json with
    | Some value -> value
    | None -> false
  in
  let official_success_gate_status =
    match json_string_opt "officialSuccessGateStatus" runner_json with
    | Some value -> value
    | None -> "proof-runner-not-successful"
  in
  let official_success_promotion_status =
    if official_direct_success then "promoted-official-direct-zkir"
    else if proof_runner_success_trusted && not digest_binding_complete then
      "blocked-incomplete-digest-binding"
    else if
      proof_runner_success_trusted
      && String.equal official_success_gate_status "proof-runner-success-trusted"
    then
      "blocked-before-official-backend-promotion"
    else if proof_runner_success_trusted then official_success_gate_status
    else official_success_gate_status
  in
  let outcome =
    official_proof_runner_replay_outcome ~status ~invoked ~succeeded
  in
  let machine_diagnostics =
    official_proof_runner_machine_diagnostics ~contract_name ~backend_mode
      ~status ~outcome ~runner_json failures
  in
  `Assoc
    [
      ( "format",
        `String
          Official_external_contract.proof_runner_replay_artifact_schema_format
      );
      ( "version",
        `Int
          Official_external_contract.proof_runner_replay_artifact_schema_version
      );
      ("target", `String "MIDNIGHT-ZKIR-V1");
      ( "schemaContract",
        `Assoc
          [
            ( "schemaName",
              `String
                Official_external_contract
                .proof_runner_replay_artifact_schema_format );
            ( "schemaVersion",
              `Int
                Official_external_contract
                .proof_runner_replay_artifact_schema_version );
            ("stability", `String "stable-for-property-replay-v1");
            ( "digestAlgorithm",
              `String Official_external_contract.digest_binding_algorithm );
            ( "requiredTopLevelFields",
              string_list_json
                [
                  "format";
                  "version";
                  "target";
                  "contract";
                  "backendMode";
                  "machineStatus";
                  "machineDiagnostics";
                  "machineDiagnosticCount";
                  "replayInputTopLevelShapeStatus";
                  "replayInputSectionShapeStatus";
                  "verifierResult";
                  "artifactDigests";
                  "digestBinding";
                  "commandSummaries";
                  "redactionPolicy";
                  "deterministicReplayInputs";
                  "externalContractDecision";
                  "officialDirectProofRunner";
                ] );
          ] );
      ("contract", `String contract_name);
      ("backendMode", `String (backend_mode_name backend_mode));
      ( "backendModeStatus",
        `String
          (backend_mode_status_for_compile ~official_direct_success
             backend_mode) );
      ( "effectiveBackendMode",
        backend_mode_opt_json
          (effective_backend_mode_for_compile ~official_direct_success
             backend_mode) );
      ("officialZkir", `Bool official_direct_success);
      ("rawZkirEmitted", `Bool official_direct_success);
      ( "externalContractDecision",
        official_external_contract_decision_json );
      ( "artifactName",
        `String official_proof_runner_replay_artifact_name );
      ( "sourceArtifacts",
        `Assoc
          [
            ("midnightAbi", `String midnight_abi_artifact_name);
            ("proofArtifactIndex", `String "contract.proof-artifacts.json");
            ("manifest", `String "contract.midnight-artifacts.json");
          ] );
      ("status", `String status);
      ( "machineStatus",
        `Assoc
          [
            ("phase", `String phase);
            ("code", `String code);
            ("status", `String status);
            ("outcome", `String outcome);
            ( "readyForReplay",
              `Bool
                official_proof_runner_contract.proof_runner_ready_for_replay );
            ("proofGenerationInvoked", `Bool invoked);
            ( "verificationInvoked",
              field_or_null "verificationInvoked" runner_json );
            ("proofRunnerSucceeded", `Bool succeeded);
            ("proofRunnerSuccessTrusted", `Bool proof_runner_success_trusted);
            ("officialSuccessGateStatus", `String official_success_gate_status);
            ( "officialSuccessPromotionStatus",
              `String official_success_promotion_status );
            ("officialSuccessAllowed", `Bool official_direct_success);
          ] );
      ("machineDiagnostics", `List machine_diagnostics);
      ("machineDiagnosticCount", `Int (List.length machine_diagnostics));
      ( "versionProbeStatus",
        `String
          official_proof_runner_contract.proof_runner_version_probe_status );
      ( "toolVersion",
        option_string_json
          official_proof_runner_contract.proof_runner_tool_version );
      ( "readyForReplay",
        `Bool official_proof_runner_contract.proof_runner_ready_for_replay );
      ( "proofGenerationInvoked",
        `Bool official_proof_runner_contract.proof_runner_invoked );
      ( "verificationInvoked",
        field_or_null "verificationInvoked" runner_json );
      ( "proofRunnerSucceeded",
        `Bool succeeded );
      ("proofRunnerSuccessTrusted", `Bool proof_runner_success_trusted);
      ("officialSuccessGateStatus", `String official_success_gate_status);
      ( "officialSuccessPromotionStatus",
        `String official_success_promotion_status );
      ( "replayInputPath",
        field_or_null "replayInputPath" runner_json );
      ( "replayInputFile",
        absolute_file_sha256_status_from_json_path "replayInputPath" runner_json );
      ( "replayInputValidationStatus",
        field_or_null "replayInputValidationStatus" runner_json );
      ( "replayInputTopLevelShapeStatus",
        replay_input_top_level_shape_status );
      ( "replayInputSectionShapeStatus",
        replay_input_section_shape_status );
      ( "replayInputSectionShapes",
        replay_input_section_shapes );
      ( "runtimeInputValueStatus",
        field_or_null "runtimeInputValueStatus" runner_json );
      ( "proofRunnerOutputValidationStatus",
        field_or_null "proofRunnerOutputValidationStatus" runner_json );
      ("proofRunnerOutputValidation", proof_output_validation);
      ("proofOutput", proof_output);
      ("verificationOutput", verification_output);
      ("proofOutputs", proof_outputs);
      ("verificationOutputs", verification_outputs);
      ("verifierResult", verifier_result);
      ( "sourceArtifactStatuses",
        `Assoc
          [
            ( "midnightAbi",
              artifact_sha256_status_json ~output_dir midnight_abi_artifact_name
            );
            ( "preReplayProofArtifactIndex",
              artifact_sha256_status_json ~output_dir "contract.proof-artifacts.json"
            );
            ( "trustedOfficialProofArtifacts",
              `List trusted_official_proof_artifact_statuses );
            ( "manifestFinalizedAfterReplayArtifact",
              `String "contract.midnight-artifacts.json" );
          ] );
      ( "artifactDigests",
        `Assoc
          [
            ( "midnightAbi",
              option_string_json
                (artifact_sha256_digest ~output_dir midnight_abi_artifact_name)
            );
            ( "preReplayProofArtifactIndex",
              option_string_json
                (artifact_sha256_digest ~output_dir "contract.proof-artifacts.json")
            );
            ("replayInput", option_string_json replay_input_digest);
            ( "trustedOfficialProofArtifacts",
              `List trusted_official_proof_artifact_statuses );
            ("proofOutput", proof_output_digest);
            ( "verificationOutput",
              verification_output_digest );
          ] );
      ( "digestBinding",
        `Assoc
          [
            ( "status",
              `String trusted_official_proof_artifact_digest_status );
            ("complete", `Bool digest_binding_complete);
            ( "missingDigestFields",
              string_list_json missing_digest_fields );
            ( "trustedOfficialProofArtifactCount",
              `Int (List.length trusted_official_proof_artifacts) );
            ( "trustedOfficialProofArtifactDigestCount",
              `Int trusted_official_proof_artifact_digest_count );
            ( "replayInputDigest",
              option_string_json replay_input_digest );
            ( "proofArtifactIndexDigest",
              option_string_json proof_artifact_index_digest );
            ("proofOutputDigest", proof_output_digest);
            ( "verificationOutputDigest",
              verification_output_digest );
            ( "trustedOfficialProofArtifacts",
              `List trusted_official_proof_artifact_statuses );
            ( "digestAlgorithm",
              `String Official_external_contract.digest_binding_algorithm );
            ( "runnerFormatBinding",
              runner_format_binding_json () );
            ( "bindingScope",
              `String
                "replay-input-proof-artifact-index-current-official-proof-artifacts-proof-output-verification-output" );
          ] );
      ( "commandSummaries",
        `Assoc
          [
            ( "versionProbe",
              command_summary_json ~kind:"version-probe"
                ~plan:version_probe_plan version_probe );
            ( "proofRunnerInvocation",
              command_summary_json ~kind:"proof-runner-invocation"
                ~plan:invocation_plan invocation );
          ] );
      ( "redactionPolicy",
        `Assoc
          [
            ("privateWitnessPayloads", `String "redacted");
            ("replayInputPayloads", `String "redacted");
            ( "stdoutStderr",
              `String "embedded-runner-json-length-and-digest-only-v1" );
          ] );
      ( "propertyReplay",
        `Assoc
          [
            ("requiresRandomGenerator", `Bool false);
            ("assertPhase", `String phase);
            ("assertCode", `String code);
            ("assertStatus", `String status);
            ("assertOutcome", `String outcome);
            ("privatePayloadsRedacted", `Bool true);
            ( "stableFields",
              string_list_json
                [
                  "target";
                  "contract";
                  "backendMode";
                  "externalContractDecision.decisionStatus";
                  "externalContractDecision.selectedLedger";
                  "externalContractDecision.selectedLedgerPackageVersion";
                  "externalContractDecision.selectedZkirCrateVersion";
                  "externalContractDecision.selectedProofToolContract";
                  "externalContractDecision.selectedProofRunnerContract";
                  "externalContractDecision.selectedContractEvidenceStatus";
                  "externalContractDecision.selectedContractEvidence.selectionStatus";
                  "externalContractDecision.selectedContractEvidence.channel";
                  "externalContractDecision.selectedContractEvidence.ledger";
                  "externalContractDecision.selectedContractEvidence.authority";
                  "externalContractDecision.selectedContractEvidence.sourceRepository";
                  "externalContractDecision.selectedContractEvidence.sourceUri";
                  "externalContractDecision.selectedContractEvidence.sourceRepositoryRef";
                  "externalContractDecision.selectedContractEvidence.contentDigest";
                  "externalContractDecision.selectedContractEvidence.publicExecutionEvidenceStatus";
                  "externalContractDecision.selectedContractEvidence.contractKind";
                  "externalContractDecision.selectedContractEvidence.evidenceKind";
                  "externalContractDecision.selectedContractEvidence.evidenceSourceStatus";
                  "externalContractDecision.selectedContractEvidence.contractName";
                  "externalContractDecision.selectedContractEvidence.contractVersion";
                  "externalContractDecision.selectedContractEvidence.binaryToolName";
                  "externalContractDecision.selectedContractEvidence.trustBoundary";
                  "externalContractDecision.selectedContractEvidence.releaseEligibility";
                  "externalContractDecision.selectedContractEvidence.currentHarnessStatus";
                  "externalContractDecision.observedNotSelectedEvidence.selectionStatus";
                  "machineStatus.phase";
                  "machineStatus.code";
                  "machineStatus.outcome";
                  "machineDiagnosticCount";
                  "machineDiagnostics.phase";
                  "machineDiagnostics.code";
                  "machineDiagnostics.redactionStatus";
                  "artifactDigests.midnightAbi";
                  "artifactDigests.preReplayProofArtifactIndex";
                  "artifactDigests.replayInput";
                  "artifactDigests.trustedOfficialProofArtifacts";
                  "replayInputTopLevelShapeStatus";
                  "replayInputSectionShapeStatus";
                  "verifierResult.status";
                  "verifierResult.successField";
                  "verifierResult.success";
                  "proofRunnerOutputContractStatus";
                  "duplicateExpectedLedgerWriteTargetCount";
                  "duplicateExpectedLedgerWriteTargets";
                  "proofRunnerOutputValidation.status";
                  "digestBinding.status";
                  "digestBinding.complete";
                  "digestBinding.missingDigestFields";
                  "digestBinding.digestAlgorithm";
                  "commandSummaries.versionProbe.kind";
                  "commandSummaries.versionProbe.present";
                  "commandSummaries.versionProbe.planPresent";
                  "commandSummaries.versionProbe.executionResultPresent";
                  "commandSummaries.versionProbe.executed";
                  "commandSummaries.versionProbe.status";
                  "commandSummaries.versionProbe.exitCode";
                  "commandSummaries.proofRunnerInvocation.kind";
                  "commandSummaries.proofRunnerInvocation.present";
                  "commandSummaries.proofRunnerInvocation.planPresent";
                  "commandSummaries.proofRunnerInvocation.executionResultPresent";
                  "commandSummaries.proofRunnerInvocation.executed";
                  "commandSummaries.proofRunnerInvocation.status";
                  "commandSummaries.proofRunnerInvocation.exitCode";
                ] );
          ] );
      ( "deterministicReplayInputs",
        `Assoc
          [
            ("runnerCommand", field_or_null "toolCommand" runner_json);
            ( "versionProbeCommand",
              field_or_null "versionProbeCommand" runner_json );
            ( "plannedInvocationContract",
              field_or_null "plannedInvocationContract" runner_json );
            ( "proofRunnerInputContract",
              field_or_null "proofRunnerInputContract" runner_json );
            ( "proofRunnerOutputContract",
              field_or_null "proofRunnerOutputContract" runner_json );
            ( "proofRunnerOutputContractStatus",
              field_or_null "proofRunnerOutputContractStatus" runner_json );
            ( "duplicateLedgerWritePolicy",
              field_or_null "duplicateLedgerWritePolicy" runner_json );
            ( "duplicateExpectedLedgerWriteTargets",
              field_or_null "duplicateExpectedLedgerWriteTargets" runner_json );
            ( "duplicateExpectedLedgerWriteTargetCount",
              field_or_null "duplicateExpectedLedgerWriteTargetCount"
                runner_json );
          ] );
      ( "officialDirectProofRunner",
        redacted_runner_json );
      ( "failures",
        string_list_json official_proof_runner_contract.proof_runner_failures );
    ]

let official_proof_runner_replay_artifact ~contract_name ~backend_mode
    ~output_dir ?(official_direct_success = false)
    official_proof_runner_contract =
  official_proof_runner_replay_artifact_json ~contract_name ~backend_mode
    ~output_dir ~official_direct_success official_proof_runner_contract
  |> Midnight_ir.pp_json

let contract_info_metadata_mismatches ~output_dir ~expected_names artifacts =
  if not (has_artifact artifacts.compiler_files "compiler/contract-info.json")
  then []
  else
    let path = Filename.concat output_dir "compiler/contract-info.json" in
    try
      let json = Yojson.Safe.from_file path in
      let tokens = metadata_tokens_of_json json in
      expected_names
      |> List.filter_map (fun name ->
             let normalized = normalize_metadata_name name in
             if List.exists (String.equal normalized) tokens then None
             else Some (Printf.sprintf "compiler/contract-info.json:%s" name))
    with _ -> [ "compiler/contract-info.json(valid-json)" ]

let identifiers_in_compact compact =
  let len = String.length compact in
  let is_ident_start = function
    | 'A' .. 'Z' | 'a' .. 'z' | '_' | '$' -> true
    | _ -> false
  in
  let is_ident_char = function
    | 'A' .. 'Z' | 'a' .. 'z' | '0' .. '9' | '_' | '$' -> true
    | _ -> false
  in
  let rec skip_string i =
    if i >= len then i
    else
      let ch = compact.[i] in
      if ch = '\\' && i + 1 < len then skip_string (i + 2)
      else if ch = '"' then i + 1
      else skip_string (i + 1)
  in
  let rec loop acc i =
    if i >= len then List.rev acc
    else
      let ch = compact.[i] in
      if ch = '"' then loop acc (skip_string (i + 1))
      else if is_ident_start ch then
        let j = ref (i + 1) in
        while !j < len && is_ident_char compact.[!j] do
          incr j
        done;
        loop (String.sub compact i (!j - i) :: acc) !j
      else loop acc (i + 1)
  in
  loop [] 0

let expression_references_ledger ledger_names expr =
  identifiers_in_compact expr.Midnight_ir.compact
  |> List.exists (fun name -> Hashtbl.mem ledger_names name)

let ledger_references_in_expression ledger_names expr =
  identifiers_in_compact expr.Midnight_ir.compact
  |> List.filter (fun name -> Hashtbl.mem ledger_names name)
  |> unique_strings

let rec statement_references_ledger ledger_names = function
  | Midnight_ir.Assign { target; source; _ } ->
      expression_references_ledger ledger_names target
      || expression_references_ledger ledger_names source
  | Midnight_ir.MapInsert { map_name; key; value; _ } ->
      Hashtbl.mem ledger_names map_name
      || expression_references_ledger ledger_names key
      || expression_references_ledger ledger_names value
  | Midnight_ir.If { condition; then_body; else_body; _ } ->
      expression_references_ledger ledger_names condition
      || List.exists (statement_references_ledger ledger_names) then_body
      || List.exists (statement_references_ledger ledger_names) else_body
  | Midnight_ir.HostCall { args; returning; _ } ->
      List.exists (expression_references_ledger ledger_names) args
      || Option.value
           (Option.map
              (expression_references_ledger ledger_names)
              returning)
           ~default:false
  | Midnight_ir.Display { message; _ } ->
      expression_references_ledger ledger_names message
  | Midnight_ir.Return { value; _ } ->
      expression_references_ledger ledger_names value
  | Midnight_ir.Reject _ | Midnight_ir.ExitCircuit _ -> false

let names_for_storage storage (ir : Midnight_ir.t) =
  let names = Hashtbl.create 16 in
  ir.declarations
  |> List.iter (fun (decl : Midnight_ir.declaration) ->
         if decl.storage = storage then
           Hashtbl.replace names decl.compact_name ());
  names

let proof_circuits (ir : Midnight_ir.t) =
  let ledger_names = names_for_storage Midnight_ir.Ledger ir in
  if Hashtbl.length ledger_names = 0 then []
  else
    ir.circuits
    |> List.filter_map (fun (circuit : Midnight_ir.circuit) ->
           if
             List.exists (statement_references_ledger ledger_names)
               circuit.body
           then Some circuit.compact_name
           else None)

let requires_proof_artifacts ir = proof_circuits ir <> []

type proof_io = {
  ledger_reads : string list;
  ledger_writes : string list;
  witness_callbacks : string list;
}

let empty_proof_io =
  { ledger_reads = []; ledger_writes = []; witness_callbacks = [] }

let merge_proof_io left right =
  {
    ledger_reads = unique_strings (left.ledger_reads @ right.ledger_reads);
    ledger_writes = unique_strings (left.ledger_writes @ right.ledger_writes);
    witness_callbacks =
      unique_strings (left.witness_callbacks @ right.witness_callbacks);
  }

let ledger_write_for_expr ledger_names expr =
  if Hashtbl.mem ledger_names expr.Midnight_ir.compact then
    [ expr.Midnight_ir.compact ]
  else []

let proof_io_of_expr ledger_names expr =
  { empty_proof_io with ledger_reads = ledger_references_in_expression ledger_names expr }

let rec proof_io_of_statement ledger_names = function
  | Midnight_ir.Assign { target; source; _ } ->
      merge_proof_io
        { empty_proof_io with ledger_writes = ledger_write_for_expr ledger_names target }
        (proof_io_of_expr ledger_names source)
  | Midnight_ir.MapInsert { map_name; key; value; _ } ->
      let writes = if Hashtbl.mem ledger_names map_name then [ map_name ] else [] in
      [ proof_io_of_expr ledger_names key; proof_io_of_expr ledger_names value ]
      |> List.fold_left merge_proof_io
           { empty_proof_io with ledger_writes = writes }
  | Midnight_ir.If { condition; then_body; else_body; _ } ->
      List.concat [ [ proof_io_of_expr ledger_names condition ];
                    List.map (proof_io_of_statement ledger_names) then_body;
                    List.map (proof_io_of_statement ledger_names) else_body ]
      |> List.fold_left merge_proof_io empty_proof_io
  | Midnight_ir.HostCall { compact_target; args; returning; _ } ->
      let arg_io =
        args |> List.map (proof_io_of_expr ledger_names)
        |> List.fold_left merge_proof_io empty_proof_io
      in
      let returning_writes =
        match returning with
        | None -> []
        | Some expr -> ledger_write_for_expr ledger_names expr
      in
      merge_proof_io arg_io
        {
          empty_proof_io with
          ledger_writes = returning_writes;
          witness_callbacks = [ compact_target ];
        }
  | Midnight_ir.Display { message; _ } | Midnight_ir.Return { value = message; _ } ->
      proof_io_of_expr ledger_names message
  | Midnight_ir.Reject _ | Midnight_ir.ExitCircuit _ -> empty_proof_io

let proof_io_of_body ledger_names body =
  body |> List.map (proof_io_of_statement ledger_names)
  |> List.fold_left merge_proof_io empty_proof_io

let find_compact_row rows compact_name =
  List.find_opt
    (fun row ->
      match assoc_string "compactName" row with
      | Some row_name -> String.equal row_name compact_name
      | None -> false)
    rows

let boundary_list_field boundary name =
  match boundary with Some row -> assoc_list name row | None -> []

let return_values_of_circuit (circuit : Midnight_ir.circuit) =
  let rec values_of_statement = function
    | Midnight_ir.Return { value; _ } -> [ value ]
    | Midnight_ir.If { then_body; else_body; _ } ->
        List.concat_map values_of_statement then_body
        @ List.concat_map values_of_statement else_body
    | Midnight_ir.Assign _ | Midnight_ir.MapInsert _ | Midnight_ir.Reject _
    | Midnight_ir.HostCall _ | Midnight_ir.Display _ | Midnight_ir.ExitCircuit _ ->
        []
  in
  List.concat_map values_of_statement circuit.body

let consistent_static_return_occurs_count (ir : Midnight_ir.t)
    (circuit : Midnight_ir.circuit) =
  if Option.is_none (vector_element_type circuit.return_type) then None
  else
    let count_for_expr expr =
      match
        ir.declarations
        |> List.find_opt (fun (decl : Midnight_ir.declaration) ->
               String.equal decl.compact_name expr.Midnight_ir.compact)
      with
      | Some { occurs = Some (count, _); _ } when count > 0 -> Some count
      | _ -> None
    in
    match return_values_of_circuit circuit with
    | [] -> None
    | first :: rest -> (
        match count_for_expr first with
        | None -> None
        | Some count ->
            if List.for_all (fun expr -> count_for_expr expr = Some count) rest
            then Some count
            else None)

let proof_return_boundary_json ?occurs_count compact_type =
  `Assoc
    ([ ("compactType", `String compact_type);
       ("exactByteLength", exact_byte_length_json compact_type) ]
    @ (match occurs_count with
      | None -> []
      | Some count -> [ ("occursCount", `Int count) ])
    @ abi_boundary_fields compact_type)

let optional_boundary_fields names row =
  names
  |> List.filter_map (fun name ->
         match field_or_null name row with
         | `Null -> None
         | value -> Some (name, value))

let local_proof_boundary_name_fields row =
  let field_metadata =
    optional_boundary_fields
      [
        "fieldPayloadKind";
        "fieldPayloadShape";
        "fieldRangePolicy";
        "fieldMinimumInteger";
        "fieldMaximumInteger";
        "fieldModulus";
      ]
      row
  in
  [
    ("sourceName", field_or_null "sourceName" row);
    ("compactName", field_or_null "compactName" row);
    ("storage", field_or_null "storage" row);
    ("groupPath", field_or_null "groupPath" row);
    ("compactType", field_or_null "compactType" row);
    ("occursCount", field_or_null "occursCount" row);
    ("picture", field_or_null "picture" row);
    ("usage", field_or_null "usage" row);
    ("exactByteLength", field_or_null "exactByteLength" row);
    ("boundaryKind", field_or_null "boundaryKind" row);
    ("byteLengthPolicy", field_or_null "byteLengthPolicy" row);
    ("minimumInteger", field_or_null "minimumInteger" row);
    ("fieldPayloadRequired", field_or_null "fieldPayloadRequired" row);
    ("vectorElementType", field_or_null "vectorElementType" row);
    ("vectorElementKind", field_or_null "vectorElementKind" row);
    ("mapOf", field_or_null "mapOf" row);
    ("mapBoundary", field_or_null "mapBoundary" row);
  ]
  @ field_metadata

let local_proof_input_row ~input_kind ~failure_phase row =
  `Assoc
    ([
       ("inputKind", `String input_kind);
       ("failurePhase", `String failure_phase);
       ("required", `Bool true);
     ]
    @ local_proof_boundary_name_fields row
    @ [ ("boundary", row) ])

let local_proof_witness_return_row row =
  let return_type =
    Option.value (assoc_string "returnType" row) ~default:"[]"
  in
  let return_field_metadata =
    optional_boundary_fields
      [
        "returnFieldPayloadKind";
        "returnFieldPayloadShape";
        "returnFieldRangePolicy";
        "returnFieldMinimumInteger";
        "returnFieldMaximumInteger";
        "returnFieldModulus";
      ]
      row
  in
  `Assoc
    ([
      ("inputKind", `String "witness-return");
      ("failurePhase", `String "proof-setup");
      ("required", `Bool (not (String.equal return_type "[]")));
      ("callbackSourceName", field_or_null "sourceName" row);
      ("callbackCompactName", field_or_null "compactName" row);
      ("returnType", `String return_type);
      ("returnExactByteLength", field_or_null "returnExactByteLength" row);
      ("returnBoundaryKind", field_or_null "returnBoundaryKind" row);
      ("returnByteLengthPolicy", field_or_null "returnByteLengthPolicy" row);
      ("returnMinimumInteger", field_or_null "returnMinimumInteger" row);
      ("returnFieldPayloadRequired", field_or_null "returnFieldPayloadRequired" row);
      ("returnVectorElementType", field_or_null "returnVectorElementType" row);
      ("returnVectorElementKind", field_or_null "returnVectorElementKind" row);
      ("returning", field_or_null "returning" row);
      ("boundary", row);
    ]
    @ return_field_metadata)

let local_proof_output_row ~output_kind row =
  `Assoc
    ([
       ("outputKind", `String output_kind);
       ("producedBy", `String "proof-circuit");
     ]
    @ local_proof_boundary_name_fields row
    @ [ ("boundary", row) ])

let local_proof_return_output_json return_type return_boundary =
  `Assoc
    [
      ("outputKind", `String "return-value");
      ("producedBy", `String "proof-circuit");
      ("present", `Bool (not (String.equal return_type "[]")));
      ("returnType", `String return_type);
      ("returnExactByteLength", exact_byte_length_json return_type);
      ("boundary", return_boundary);
    ]

let local_proof_inputs_json ?(map_lookup_evidence = []) public_arg_boundaries
    ledger_read_boundaries witness_callback_boundaries =
  let map_lookup_fields =
    if map_lookup_evidence = [] then []
    else [ ("mapLookupEvidence", `List map_lookup_evidence) ]
  in
  `Assoc
    ([
       ("version", `Int 1);
       ( "entryArguments",
         `List
           (List.map
              (local_proof_input_row ~input_kind:"entry-argument"
                 ~failure_phase:"input-adapter")
              public_arg_boundaries) );
       ( "ledgerSnapshots",
         `List
           (List.map
              (local_proof_input_row ~input_kind:"ledger-snapshot"
                 ~failure_phase:"input-adapter")
              ledger_read_boundaries) );
     ]
    @ map_lookup_fields
    @ [
        ( "witnessReturns",
          `List
            (List.map local_proof_witness_return_row witness_callback_boundaries)
        );
      ])

let local_proof_outputs_json ?(ledger_write_events = []) return_type
    return_boundary ledger_write_boundaries =
  `Assoc
    [
      ("version", `Int 1);
      ( "ledgerWrites",
        `List
          (List.map
             (local_proof_output_row ~output_kind:"ledger-write")
             ledger_write_boundaries) );
      ("ledgerWriteEvents", `List ledger_write_events);
      ("returnValue", local_proof_return_output_json return_type return_boundary);
    ]

let proof_plan_circuit_json ir ledger_names proof_circuit_names
    boundary (circuit : Midnight_ir.circuit) =
  let io = proof_io_of_body ledger_names circuit.body in
  let proof_required =
    List.exists (String.equal circuit.compact_name) proof_circuit_names
  in
  let computed_proof_surface =
    if proof_required then "provable-zkir"
    else if io.witness_callbacks <> [] then "impure-witness-runtime"
    else "pure-runtime"
  in
  let proof_surface =
    match boundary with
    | Some row ->
        Option.value (assoc_string "proofSurface" row)
          ~default:computed_proof_surface
    | None -> computed_proof_surface
  in
  let computed_proof_artifact_policy =
    match proof_surface with
    | "provable-zkir" -> "prover-verifier-required"
    | "impure-witness-runtime" -> "runtime-only-witness-impure"
    | _ -> "runtime-only-pure"
  in
  let proof_artifact_policy =
    match boundary with
    | Some row ->
        Option.value (assoc_string "proofArtifactPolicy" row)
          ~default:computed_proof_artifact_policy
    | None -> computed_proof_artifact_policy
  in
  let public_arg_boundaries = boundary_list_field boundary "publicInputs" in
  let witness_callback_boundaries =
    boundary_list_field boundary "witnessCallbacks"
  in
  let ledger_read_boundaries =
    boundary_list_field boundary "ledgerReadBoundaries"
  in
  let ledger_write_boundaries =
    boundary_list_field boundary "ledgerWriteBoundaries"
  in
  let ledger_write_events = boundary_list_field boundary "ledgerWriteEvents" in
  let map_lookup_evidence =
    boundary_list_field boundary "mapLookupEvidence"
  in
  let map_lookup_fields =
    if map_lookup_evidence = [] then []
    else [ ("mapLookupEvidence", `List map_lookup_evidence) ]
  in
  let return_boundary =
    proof_return_boundary_json
      ?occurs_count:(consistent_static_return_occurs_count ir circuit)
      circuit.return_type
  in
  let local_proof_inputs =
    match boundary with
    | Some row -> (
        match assoc "localProofInputs" row with
        | Some value -> value
        | None ->
            local_proof_inputs_json public_arg_boundaries
              ledger_read_boundaries witness_callback_boundaries
              ~map_lookup_evidence)
    | None ->
      local_proof_inputs_json public_arg_boundaries ledger_read_boundaries
          witness_callback_boundaries ~map_lookup_evidence
  in
  let local_proof_outputs =
    match boundary with
    | Some row -> (
        match assoc "localProofOutputs" row with
        | Some value -> value
        | None ->
            local_proof_outputs_json circuit.return_type return_boundary
              ~ledger_write_events ledger_write_boundaries)
    | None ->
        local_proof_outputs_json circuit.return_type return_boundary
          ~ledger_write_events ledger_write_boundaries
  in
  `Assoc
    ([
       ("sourceName", `String circuit.source_name);
       ("compactName", `String circuit.compact_name);
       ("proofRequired", `Bool proof_required);
       ("proofSurface", `String proof_surface);
       ("proofArtifactPolicy", `String proof_artifact_policy);
       ( "publicArgs",
         string_list_json
           (List.map
              (fun (decl : Midnight_ir.declaration) -> decl.compact_name)
              circuit.public_args) );
       ("publicArgBoundaries", `List public_arg_boundaries);
       ("witnessCallbacks", string_list_json io.witness_callbacks);
       ("witnessCallbackBoundaries", `List witness_callback_boundaries);
       ("ledgerReads", string_list_json io.ledger_reads);
       ("ledgerReadBoundaries", `List ledger_read_boundaries);
     ]
    @ map_lookup_fields
    @ [
        ("ledgerWrites", string_list_json io.ledger_writes);
        ("ledgerWriteBoundaries", `List ledger_write_boundaries);
        ("ledgerWriteEvents", `List ledger_write_events);
        ("returnType", `String circuit.return_type);
        ("returnExactByteLength", exact_byte_length_json circuit.return_type);
        ("returnBoundary", return_boundary);
        ("localProofInputs", local_proof_inputs);
        ("localProofOutputs", local_proof_outputs);
      ])

let proof_plan_circuit_rows (ir : Midnight_ir.t) =
  let ledger_names = names_for_storage Midnight_ir.Ledger ir in
  let proof_circuit_names = proof_circuits ir in
  let boundary_rows =
    Direct_zkir_boundary.to_yojson ir |> assoc_list "circuits"
  in
  List.map
    (fun (circuit : Midnight_ir.circuit) ->
      proof_plan_circuit_json ir ledger_names proof_circuit_names
        (find_compact_row boundary_rows circuit.compact_name)
        circuit)
    ir.circuits

let proof_surface_summary_json circuit_rows =
  let names_with_surface surface =
    circuit_rows
    |> List.filter_map (fun row ->
           match
             (assoc_string "compactName" row, assoc_string "proofSurface" row)
           with
           | Some name, Some actual when String.equal actual surface -> Some name
           | _ -> None)
  in
  `Assoc
    [
      ( "provableZkirCircuits",
        string_list_json (names_with_surface "provable-zkir") );
      ( "impureWitnessRuntimeCircuits",
        string_list_json (names_with_surface "impure-witness-runtime") );
      ( "pureRuntimeCircuits",
        string_list_json (names_with_surface "pure-runtime") );
    ]

let aggregate_proof_surface circuit_rows =
  let surfaces =
    circuit_rows
    |> List.filter_map (fun row -> assoc_string "proofSurface" row)
    |> unique_strings
  in
  match surfaces with
  | [] -> "none"
  | [ surface ] -> surface
  | _ -> "mixed"

let proof_plan_json_of_rows ~proof_circuit_names circuit_rows =
  `Assoc
    [
      ("version", `Int 1);
      ("proofCircuits", string_list_json proof_circuit_names);
      ("proofSurfaceSummary", proof_surface_summary_json circuit_rows);
      ("circuits", `List circuit_rows);
    ]

let proof_plan_json (ir : Midnight_ir.t) =
  let proof_circuit_names = proof_circuits ir in
  proof_plan_json_of_rows ~proof_circuit_names (proof_plan_circuit_rows ir)

let input_adapter_contract_circuit_json row =
  let local_inputs = field_or_null "localProofInputs" row in
  let map_lookup_fields =
    match field_or_null "mapLookupEvidence" local_inputs with
    | `List (_ :: _) as value -> [ ("mapLookupEvidence", value) ]
    | _ -> []
  in
  `Assoc
    ([
       ("compactName", field_or_null "compactName" row);
       ("proofSurface", field_or_null "proofSurface" row);
       ("proofRequired", field_or_null "proofRequired" row);
       ("entryArguments", field_or_null "entryArguments" local_inputs);
       ("ledgerSnapshots", field_or_null "ledgerSnapshots" local_inputs);
     ]
    @ map_lookup_fields
    @ [ ("witnessReturns", field_or_null "witnessReturns" local_inputs) ])

let input_adapter_contract_json circuit_rows =
  `Assoc
    [
      ("format", `String "cabol-midnight-input-adapter-contract");
      ("version", `Int 1);
      ("target", `String "MIDNIGHT-ZKIR-V1");
      ("abiVersion", `String midnight_abi_version);
      ("abiSchemaVersion", `Int midnight_abi_schema_version);
      ( "failurePhases",
        `Assoc
          [
            ("entryArguments", `String "input-adapter");
            ("ledgerSnapshots", `String "input-adapter");
            ("witnessReturns", `String "proof-setup");
          ] );
      ( "diagnosticCodes",
        `Assoc
          [
            ("size", `String "MIDNIGHT-SIZE-001");
            ("missingOrUnexpectedBoundary", `String "MIDNIGHT-INPUT-001");
            ("type", `String "MIDNIGHT-INPUT-002");
            ("rangeOrVectorCount", `String "MIDNIGHT-INPUT-003");
            ("duplicateBoundary", `String "MIDNIGHT-INPUT-004");
          ] );
      ("normalization", `String "cobol-and-compact-names-case-insensitive");
      ( "circuits",
        `List (List.map input_adapter_contract_circuit_json circuit_rows) );
    ]

let source_span_json kind loc =
  `Assoc [ ("kind", `String kind); ("location", Midnight_ir.loc_to_yojson loc) ]

let rec statement_source_spans = function
  | Midnight_ir.Assign { loc; _ } -> [ source_span_json "assign" loc ]
  | Midnight_ir.MapInsert { loc; _ } -> [ source_span_json "map-insert" loc ]
  | Midnight_ir.If { then_body; else_body; loc; _ } ->
      source_span_json "if" loc
      :: (List.concat_map statement_source_spans then_body
         @ List.concat_map statement_source_spans else_body)
  | Midnight_ir.Reject { loc; _ } -> [ source_span_json "reject" loc ]
  | Midnight_ir.HostCall { loc; _ } -> [ source_span_json "host-call" loc ]
  | Midnight_ir.Display { loc; _ } -> [ source_span_json "display" loc ]
  | Midnight_ir.Return { loc; _ } -> [ source_span_json "return" loc ]
  | Midnight_ir.ExitCircuit loc -> [ source_span_json "exit-circuit" loc ]

let contract_reject_human_message code = function
  | Some reason when not (String.equal (String.trim reason) "") -> reason
  | Some _ | None ->
      "CABOL contract branch rejects the transaction with code " ^ code ^ "."

let contract_reject_machine_diagnostic ~contract_name ~backend_mode
    ~(circuit : Midnight_ir.circuit) ~code ~reason ~loc =
  let human_message = contract_reject_human_message code reason in
  `Assoc
    [
      ("target", `String "MIDNIGHT-ZKIR-V1");
      ("backendMode", `String (backend_mode_name backend_mode));
      ("phase", `String "contract-reject");
      ("failurePhase", `String "contract-reject");
      ("layer", `String "midnight-contract-interface");
      ("diagnosticKind", `String "declared-contract-reject-point");
      ("observationStatus", `String "declared-not-observed");
      ("observedFailure", `Bool false);
      ("code", `String "MIDNIGHT-CONTRACT-REJECT");
      ("contractRejectCode", `String code);
      ( "contractRejectReason",
        match reason with None -> `Null | Some reason -> `String reason );
      ("contract", `String contract_name);
      ("circuit", `String circuit.compact_name);
      ("sourceName", `String circuit.source_name);
      ("compactName", `String circuit.compact_name);
      ("locationKind", `String "source");
      ("sourceLocation", Midnight_ir.loc_to_yojson loc);
      ( "location",
        `Assoc
          [
            ("artifactPath", `String midnight_abi_artifact_name);
            ("contract", `String contract_name);
            ("circuit", `String circuit.compact_name);
            ("sourceName", `String circuit.source_name);
            ("compactName", `String circuit.compact_name);
            ("contractRejectCode", `String code);
            ("sourceLocation", Midnight_ir.loc_to_yojson loc);
          ] );
      ("redactionStatus", `String "public-metadata-only");
      ("humanMessage", `String human_message);
    ]

let rec contract_reject_machine_diagnostic_rows ~contract_name ~backend_mode
    ~(circuit : Midnight_ir.circuit) = function
  | Midnight_ir.Reject { code; reason; loc } ->
      [
        contract_reject_machine_diagnostic ~contract_name ~backend_mode ~circuit
          ~code ~reason ~loc;
      ]
  | Midnight_ir.If { then_body; else_body; _ } ->
      List.concat_map
        (contract_reject_machine_diagnostic_rows ~contract_name ~backend_mode
           ~circuit)
        then_body
      @ List.concat_map
          (contract_reject_machine_diagnostic_rows ~contract_name ~backend_mode
             ~circuit)
          else_body
  | Midnight_ir.Assign _ | Midnight_ir.MapInsert _ | Midnight_ir.HostCall _
  | Midnight_ir.Display _ | Midnight_ir.Return _ | Midnight_ir.ExitCircuit _ ->
      []

let contract_interface_circuit_machine_diagnostics ~contract_name ~backend_mode
    (circuit : Midnight_ir.circuit) =
  List.concat_map
    (contract_reject_machine_diagnostic_rows ~contract_name ~backend_mode
       ~circuit)
    circuit.body

let rec rejection_interface_rows ~contract_name ~backend_mode
    ~(circuit : Midnight_ir.circuit) = function
  | Midnight_ir.Reject { code; reason; loc } ->
      let machine_diagnostic =
        contract_reject_machine_diagnostic ~contract_name ~backend_mode ~circuit
          ~code ~reason ~loc
      in
      [
        `Assoc
          [
            ("code", `String code);
            ("reason", (match reason with None -> `Null | Some r -> `String r));
            ("failurePhase", `String "contract-reject");
            ("location", Midnight_ir.loc_to_yojson loc);
            ("machineDiagnostics", `List [ machine_diagnostic ]);
            ("machineDiagnosticCount", `Int 1);
          ];
      ]
  | Midnight_ir.If { then_body; else_body; _ } ->
      List.concat_map
        (rejection_interface_rows ~contract_name ~backend_mode ~circuit)
        then_body
      @ List.concat_map
          (rejection_interface_rows ~contract_name ~backend_mode ~circuit)
          else_body
  | Midnight_ir.Assign _ | Midnight_ir.MapInsert _ | Midnight_ir.HostCall _
  | Midnight_ir.Display _ | Midnight_ir.Return _ | Midnight_ir.ExitCircuit _ ->
      []

let rec return_statement_interface_rows = function
  | Midnight_ir.Return { value; value_type; loc } ->
      [
        `Assoc
          [
            ("value", Midnight_ir.expression_to_yojson value);
            ("returnType", `String value_type);
            ("location", Midnight_ir.loc_to_yojson loc);
          ];
      ]
  | Midnight_ir.If { then_body; else_body; _ } ->
      List.concat_map return_statement_interface_rows then_body
      @ List.concat_map return_statement_interface_rows else_body
  | Midnight_ir.Assign _ | Midnight_ir.MapInsert _ | Midnight_ir.Reject _
  | Midnight_ir.HostCall _ | Midnight_ir.Display _ | Midnight_ir.ExitCircuit _ ->
      []

let return_convention return_type =
  if String.equal return_type "[]" then "unit-return" else "value-return"

let return_interface_json (circuit : Midnight_ir.circuit) plan_row =
  `Assoc
    [
      ("returnType", field_or_null "returnType" plan_row);
      ("returnConvention", `String (return_convention circuit.return_type));
      ("returnBoundary", field_or_null "returnBoundary" plan_row);
      ( "returnStatements",
        `List (List.concat_map return_statement_interface_rows circuit.body) );
    ]

let contract_interface_circuit_json ~contract_name ~backend_mode
    (circuit : Midnight_ir.circuit) plan_row =
  let witness_callback_boundaries =
    assoc_list "witnessCallbackBoundaries" plan_row
  in
  let machine_diagnostics =
    contract_interface_circuit_machine_diagnostics ~contract_name ~backend_mode
      circuit
  in
  `Assoc
    [
      ("sourceName", `String circuit.source_name);
      ("compactName", `String circuit.compact_name);
      ("visibility", `String "exported");
      ("sourceLocation", Midnight_ir.loc_to_yojson circuit.loc);
      ("proofRequired", field_or_null "proofRequired" plan_row);
      ("proofSurface", field_or_null "proofSurface" plan_row);
      ("proofArtifactPolicy", field_or_null "proofArtifactPolicy" plan_row);
      ("returnConvention", `String (return_convention circuit.return_type));
      ("publicInputs", field_or_null "publicArgBoundaries" plan_row);
      ("ledgerReads", field_or_null "ledgerReadBoundaries" plan_row);
      ("ledgerWrites", field_or_null "ledgerWriteBoundaries" plan_row);
      ("ledgerWriteEvents", field_or_null "ledgerWriteEvents" plan_row);
      ("witnessCallbacks", field_or_null "witnessCallbackBoundaries" plan_row);
      ( "witnessReturns",
        `List (List.map local_proof_witness_return_row witness_callback_boundaries)
      );
      ("returns", return_interface_json circuit plan_row);
      ("machineDiagnostics", `List machine_diagnostics);
      ("machineDiagnosticCount", `Int (List.length machine_diagnostics));
      ( "rejections",
        `List
          (List.concat_map
             (rejection_interface_rows ~contract_name ~backend_mode ~circuit)
             circuit.body) );
      ( "sourceMapSpans",
        `List (List.concat_map statement_source_spans circuit.body) );
    ]

let contract_interface_json ~backend_mode (ir : Midnight_ir.t) circuit_rows =
  let machine_diagnostics =
    ir.circuits
    |> List.concat_map (fun circuit ->
           contract_interface_circuit_machine_diagnostics
             ~contract_name:ir.contract_name ~backend_mode circuit)
  in
  let interface_circuits =
    ir.circuits
    |> List.map (fun (circuit : Midnight_ir.circuit) ->
           contract_interface_circuit_json ~contract_name:ir.contract_name
             ~backend_mode circuit
             (Option.value
                (find_compact_row circuit_rows circuit.compact_name)
                ~default:(`Assoc [])))
  in
  `Assoc
    [
      ("format", `String "cabol-midnight-contract-interface");
      ("version", `Int 1);
      ("target", `String "MIDNIGHT-ZKIR-V1");
      ("contractId", `String ir.contract_name);
      ("compactContract", `String ir.compact_name);
      ("backendMode", `String (backend_mode_name backend_mode));
      ("directBackendMode", `String direct_backend_mode_name);
      ("abiVersion", `String midnight_abi_version);
      ("abiSchemaVersion", `Int midnight_abi_schema_version);
      ("officialZkir", `Bool false);
      ("proofSurface", `String (aggregate_proof_surface circuit_rows));
      ("proofSurfaceSummary", proof_surface_summary_json circuit_rows);
      ("machineDiagnostics", `List machine_diagnostics);
      ("machineDiagnosticCount", `Int (List.length machine_diagnostics));
      ("circuits", `List interface_circuits);
    ]

let declaration_abi_json (decl : Midnight_ir.declaration) =
  let occurs_count =
    match vector_element_type decl.value_type.compact_type, decl.occurs with
    | Some _, Some (count, _) -> [ ("occursCount", `Int count) ]
    | _ -> []
  in
  `Assoc
    ([
       ("sourceName", `String decl.source_name);
       ("compactName", `String decl.compact_name);
       ("storage", `String (Midnight_ir.storage_to_string decl.storage));
       ("groupPath", string_list_json decl.group_path);
       ("compactType", `String decl.value_type.compact_type);
       ( "picture",
         match decl.value_type.picture with
         | None -> `Null
         | Some picture -> `String picture );
       ( "usage",
         match decl.value_type.usage with
         | None -> `Null
         | Some usage -> `String (string_of_usage usage) );
       ("exactByteLength", exact_byte_length_json decl.value_type.compact_type);
     ]
    @ occurs_count
    @ abi_boundary_fields ?usage:decl.value_type.usage
        decl.value_type.compact_type
    @ [
        ( "mapOf",
          match decl.map_of with
          | None -> `Null
          | Some map_decl -> Midnight_ir.map_decl_to_yojson map_decl );
        ( "mapBoundary",
          match decl.map_of with
          | None -> `Null
          | Some map_decl -> map_boundary_json map_decl );
      ])

let rec host_calls_of_statement = function
  | Midnight_ir.HostCall { target; compact_target; args; arg_types; returning; loc } ->
      [ (target, compact_target, args, arg_types, returning, loc) ]
  | Midnight_ir.If { then_body; else_body; _ } ->
      List.concat_map host_calls_of_statement then_body
      @ List.concat_map host_calls_of_statement else_body
  | Midnight_ir.Assign _ | Midnight_ir.MapInsert _ | Midnight_ir.Reject _
  | Midnight_ir.Display _ | Midnight_ir.Return _ | Midnight_ir.ExitCircuit _ ->
      []

let expression_type (ir : Midnight_ir.t) expr =
  match
    ir.declarations
    |> List.find_opt (fun (decl : Midnight_ir.declaration) ->
           String.equal decl.compact_name expr.Midnight_ir.compact)
  with
  | Some decl -> decl.value_type.compact_type
  | None -> (
      match expr.compact with
      | "true" | "false" -> "Boolean"
      | compact when String.length compact > 0 && compact.[0] = '"' -> "Bytes<32>"
      | compact -> (
          match int_of_string_opt compact with
          | Some _ -> "Uint<64>"
          | None -> "Field"))

let expression_usage (ir : Midnight_ir.t) expr =
  match
    ir.declarations
    |> List.find_opt (fun (decl : Midnight_ir.declaration) ->
           String.equal decl.compact_name expr.Midnight_ir.compact)
  with
  | None -> None
  | Some decl -> decl.value_type.usage

let expression_abi_json ?compact_type (ir : Midnight_ir.t) expr =
  let compact_type =
    match compact_type with
    | Some compact_type -> compact_type
    | None -> expression_type ir expr
  in
  `Assoc
    ([
       ("source", `String expr.Midnight_ir.source);
       ("compact", `String expr.compact);
       ("compactType", `String compact_type);
       ("exactByteLength", exact_byte_length_json compact_type);
     ]
    @ abi_boundary_fields ?usage:(expression_usage ir expr) compact_type)

let expression_abi_jsons ir args arg_types =
  let rec loop acc args arg_types =
    match (args, arg_types) with
    | [], [] -> List.rev acc
    | arg :: rest_args, compact_type :: rest_types ->
        loop
          (expression_abi_json ~compact_type ir arg :: acc)
          rest_args rest_types
    | arg :: rest_args, [] ->
        loop (expression_abi_json ir arg :: acc) rest_args []
    | [], _ :: rest_types -> loop acc [] rest_types
  in
  loop [] args arg_types

let return_occurs_count_abi_fields ir circuit =
  match consistent_static_return_occurs_count ir circuit with
  | None -> []
  | Some count -> [ ("returnOccursCount", `Int count) ]

let entry_abi_json ir (circuit : Midnight_ir.circuit) =
  `Assoc
    ([
       ("sourceName", `String circuit.source_name);
       ("compactName", `String circuit.compact_name);
       ("returnType", `String circuit.return_type);
       ("returnExactByteLength", exact_byte_length_json circuit.return_type);
     ]
    @ return_occurs_count_abi_fields ir circuit
    @ (abi_boundary_fields circuit.return_type
      |> List.map (fun (name, value) -> ("return" ^ String.capitalize_ascii name, value)))
    @ [
        ( "publicArgs",
          `List (List.map declaration_abi_json circuit.public_args) );
      ])

let witness_callback_abi_json ir
    (target, compact_target, args, arg_types, returning, _loc) =
  let return_type =
    match returning with
    | Some expr -> expression_type ir expr
    | None -> "[]"
  in
  let return_usage = Option.bind returning (expression_usage ir) in
  let arguments = expression_abi_jsons ir args arg_types in
  `Assoc
    ([
       ("sourceName", `String target);
       ("compactName", `String compact_target);
       ("arguments", `List arguments);
       ("returnType", `String return_type);
       ("returnExactByteLength", exact_byte_length_json return_type);
     ]
    @ (abi_boundary_fields ?usage:return_usage return_type
      |> List.map (fun (name, value) -> ("return" ^ String.capitalize_ascii name, value)))
    @ [
        ( "returning",
          match returning with
          | None -> `Null
          | Some expr -> expression_abi_json ~compact_type:return_type ir expr );
      ])

let unique_witness_calls calls =
  let seen = Hashtbl.create 16 in
  calls
  |> List.filter (fun (_target, compact_target, _args, _arg_types, _returning, _loc) ->
         if Hashtbl.mem seen compact_target then false
         else (
           Hashtbl.add seen compact_target ();
           true))

let abi_manifest_json (ir : Midnight_ir.t) =
  let witness_calls =
    ir.circuits
    |> List.concat_map (fun (circuit : Midnight_ir.circuit) ->
           List.concat_map host_calls_of_statement circuit.body)
    |> unique_witness_calls
  in
  `Assoc
    [
      ("version", `Int midnight_abi_schema_version);
      ("abiVersion", `String midnight_abi_version);
      ("entries", `List (List.map (entry_abi_json ir) ir.circuits));
      ( "witnessCallbacks",
        `List (List.map (witness_callback_abi_json ir) witness_calls) );
      ( "storage",
        `List (List.map declaration_abi_json ir.declarations) );
    ]

let midnight_abi_json ~backend_mode (ir : Midnight_ir.t) =
  let proof_circuit_names = proof_circuits ir in
  let circuit_rows = proof_plan_circuit_rows ir in
  `Assoc
    [
      ("format", `String "cabol-midnight-abi");
      ("version", `Int 1);
      ("target", `String "MIDNIGHT-ZKIR-V1");
      ("contract", `String ir.Midnight_ir.contract_name);
      ("compactContract", `String ir.compact_name);
      ("abiVersion", `String midnight_abi_version);
      ("abiSchemaVersion", `Int midnight_abi_schema_version);
      ("backendMode", `String (backend_mode_name backend_mode));
      ("backendModeStatus", `String (backend_mode_status backend_mode));
      ( "effectiveBackendMode",
        backend_mode_opt_json (effective_backend_mode backend_mode) );
      ("directBackendMode", `String direct_backend_mode_name);
      ("officialZkir", `Bool false);
      ("rawZkirEmitted", `Bool false);
      ("proofSurface", `String (aggregate_proof_surface circuit_rows));
      ( "proofSurfaceSummary",
        proof_surface_summary_json circuit_rows );
      ( "sourceArtifacts",
        `Assoc
          [
            ("midnightIr", `String "contract.midnight-ir.json");
            ("compact", `String "contract.compact");
            ("directZkirBoundary", `String "contract.direct-zkir-boundary.json");
            ("proofArtifactIndex", `String "contract.proof-artifacts.json");
            ("manifest", `String "contract.midnight-artifacts.json");
          ] );
      ( "adapterFailurePhases",
        `Assoc
          [
            ("entryArgument", `String "input-adapter");
            ("ledgerSnapshot", `String "input-adapter");
            ("witnessReturn", `String "proof-setup");
            ("contractReject", `String "contract-reject");
            ("verifierReject", `String "verifier-reject");
          ] );
      ( "contractInterface",
        contract_interface_json ~backend_mode ir circuit_rows );
      ("inputAdapterContract", input_adapter_contract_json circuit_rows);
      ("declarationAbi", abi_manifest_json ir);
      ( "proofPlan",
        proof_plan_json_of_rows ~proof_circuit_names circuit_rows );
    ]

let midnight_abi ~backend_mode ir =
  midnight_abi_json ~backend_mode ir |> Midnight_ir.pp_json

let product_abi ir =
  (* The product ABI describes callable values and structural circuit classes.
     Compile/proof/chain observations are separate records. Legacy manifests
     and replay readers keep their original metadata through [midnight_abi]. *)
  let fields = match midnight_abi_json ~backend_mode:Official_direct_zkir ir with
    | `Assoc fields -> fields | _ -> assert false
  in
  let semantic = ["format"; "version"; "target"; "contract"; "compactContract";
    "abiVersion"; "abiSchemaVersion"; "proofSurface"; "proofSurfaceSummary";
    "adapterFailurePhases"; "inputAdapterContract"; "declarationAbi"] in
  let interface = match List.assoc "contractInterface" fields with
    | `Assoc entries -> `Assoc (List.filter (fun (key, _) ->
        List.mem key ["format"; "version"; "target"; "contractId";
          "compactContract"; "abiVersion"; "abiSchemaVersion";
          "proofSurface"; "proofSurfaceSummary"; "circuits"]) entries)
    | _ -> assert false
  in
  `Assoc (List.filter (fun (key, _) -> List.mem key semantic) fields @ [
    ("backendMode", `String "direct-zkir");
    ("contractInterface", interface);
    ("sourceArtifacts", `Assoc [
      ("manifest", `String "manifest.json");
      ("abi", `String "contract.midnight-abi.json");
      ("execIr", `String "contract.midnight-exec.json");
      ("entrypoint", `String "contract/index.js");
      ("contractInfo", `String "compiler/contract-info.json")])])
  |> Midnight_ir.pp_json

let toolchain_manifest ?tool ?command ?exit_code ?generated ?version_probes
    ~status message =
  let opt_string name value =
    match value with None -> [] | Some value -> [ (name, `String value) ]
  in
  let opt_int name value =
    match value with None -> [] | Some value -> [ (name, `Int value) ]
  in
  let opt_json name value =
    match value with None -> [] | Some value -> [ (name, value) ]
  in
  `Assoc
    ([
       ("status", `String status);
       ("message", `String message);
     ]
    @ opt_string "tool" tool
    @ opt_string "command" command
    @ opt_int "exitCode" exit_code
    @ opt_json "versionProbes" version_probes
    @ opt_json "generatedArtifacts" generated)

let toolchain_report ?tool ?command ?exit_code ?generated ?version_probes
    ?diagnostic ~status message =
  {
    diagnostic;
    manifest =
      toolchain_manifest ?tool ?command ?exit_code ?generated ?version_probes
        ~status message;
  }

let compact_success_diagnostic message =
  Midnight_ir.diagnostic Midnight_ir.Info dummy_loc "MIDNIGHT-TOOLCHAIN-COMPACT"
    message

let compactc_success_diagnostic message =
  Midnight_ir.diagnostic Midnight_ir.Info dummy_loc "MIDNIGHT-TOOLCHAIN-COMPACTC"
    message

let toolchain_failure_diagnostic message =
  Midnight_ir.diagnostic Midnight_ir.Error dummy_loc "MIDNIGHT-TOOLCHAIN-FAILED"
    message

(* DEF-E-17: the failed toolchain report used to carry only the exit code,
   discarding the tool's own stderr. Append the (trimmed, bounded) stderr
   so the operator sees why the toolchain refused. *)
let tool_failure_message tool exit_code stderr =
  let stderr = String.trim stderr in
  let stderr =
    if String.length stderr > 2000 then
      String.sub stderr 0 2000 ^ "…"
    else stderr
  in
  if stderr = "" then
    Printf.sprintf "%s failed with exit code %d." tool exit_code
  else
    Printf.sprintf "%s failed with exit code %d: %s" tool exit_code stderr

let process_exit_code = function
  | Unix.WEXITED code -> Some code
  | Unix.WSIGNALED _ | Unix.WSTOPPED _ -> None

let process_status_name output = function
  | Unix.WEXITED 0 when String.trim output <> "" -> "success"
  | Unix.WEXITED _ | Unix.WSIGNALED _ | Unix.WSTOPPED _ -> "unavailable"

let read_channel ic =
  let buffer = Buffer.create 128 in
  let chunk = Bytes.create 4096 in
  let rec loop () =
    match input ic chunk 0 (Bytes.length chunk) with
    | 0 -> ()
    | n ->
        Buffer.add_subbytes buffer chunk 0 n;
        loop ()
  in
  loop ();
  Buffer.contents buffer

let version_probe_json command =
  (* M49: bounded — a hung version probe no longer wedges the run.
     DEF-E-17: both capture files are read out and deleted; the stderr
     side used to leak one temp file per probe. *)
  let code, out_path, err_path =
    run_shell_command_bounded ~timeout_seconds:60 command
  in
  let output = read_file_if_exists out_path in
  remove_file_if_exists out_path;
  remove_file_if_exists err_path;
  let status = Unix.WEXITED code in
  let value = String.trim output in
  `Assoc
    [
      ("command", `String command);
      ("status", `String (process_status_name output status));
      ( "exitCode",
        match process_exit_code status with Some code -> `Int code | None -> `Null
      );
      ("value", if value = "" then `Null else `String value);
    ]

let toolchain_version_probes_json ~tool exe =
  let probe_command flag =
    match tool with
    | "compact" ->
        Printf.sprintf "%s compile --%s 2>/dev/null" (Filename.quote exe) flag
    | "compactc" ->
        Printf.sprintf "%s --%s 2>/dev/null" (Filename.quote exe) flag
    | _ -> Printf.sprintf "%s --%s 2>/dev/null" (Filename.quote exe) flag
  in
  `Assoc
    [
      ("compilerVersion", version_probe_json (probe_command "version"));
      ("languageVersion", version_probe_json (probe_command "language-version"));
      ("ledgerVersion", version_probe_json (probe_command "ledger-version"));
      ("runtimeVersion", version_probe_json (probe_command "runtime-version"));
    ]

let parse_version_components value =
  let value = String.trim value in
  let len = String.length value in
  let is_digit ch = ch >= '0' && ch <= '9' in
  let is_version_char ch = is_digit ch || ch = '.' in
  let rec find_start idx =
    if idx >= len then None
    else if is_digit value.[idx] then Some idx
    else find_start (idx + 1)
  in
  let rec find_end idx =
    if idx >= len || not (is_version_char value.[idx]) then idx
    else find_end (idx + 1)
  in
  match find_start 0 with
  | None -> None
  | Some start ->
      let stop = find_end start in
      let token = String.sub value start (stop - start) in
      let parts = String.split_on_char '.' token in
      if parts = [] || List.exists (String.equal "") parts then None
      else
        let rec parse acc = function
          | [] -> Some (List.rev acc)
          | part :: rest -> (
              match int_of_string_opt part with
              | None -> None
              | Some n -> parse (n :: acc) rest)
        in
        parse [] parts

let compare_version_components left right =
  let rec loop left right =
    match (left, right) with
    | [], [] -> 0
    | [], r :: rest -> if r = 0 then loop [] rest else -1
    | l :: rest, [] -> if l = 0 then loop rest [] else 1
    | l :: left_rest, r :: right_rest ->
        let cmp = compare l r in
        if cmp <> 0 then cmp else loop left_rest right_rest
  in
  loop left right

let successful_probe_value name probes =
  match assoc name probes with
  | Some probe -> (
      match (assoc_string "status" probe, assoc_string "value" probe) with
      | Some "success", Some value -> Some value
      | _ -> None)
  | None -> None

let compact_language_compatibility_problem version_probes =
  match successful_probe_value "languageVersion" version_probes with
  | None -> None
  | Some reported -> (
      match
        ( parse_version_components reported,
          parse_version_components Compact_gen.language_version_requirement )
      with
      | Some reported_parts, Some required_parts
        when compare_version_components reported_parts required_parts < 0 ->
          Some
            (Printf.sprintf
               "Compact toolchain language version %s is lower than CABOL's generated Compact language requirement >= %s."
               reported Compact_gen.language_version_requirement)
      | None, Some _ ->
          Some
            (Printf.sprintf
               "Compact toolchain reported an unparsable language version %S; CABOL requires >= %s."
               reported Compact_gen.language_version_requirement)
      | _ -> None)

let failed_toolchain_report ~tool ~command ?exit_code ~output_dir
    ?version_probes message =
  let generated =
    generated_artifacts output_dir |> generated_artifacts_to_yojson
  in
  toolchain_report ~status:"failed" ~tool ~command ?exit_code ~generated
    ?version_probes message
    ~diagnostic:(toolchain_failure_diagnostic message)

let preflight_toolchain_report ~tool ~command ~output_dir ~version_probes =
  match compact_language_compatibility_problem version_probes with
  | None -> None
  | Some message ->
      Some
        (failed_toolchain_report ~tool ~command ~output_dir ~version_probes
           message)

let successful_toolchain_report ~tool ~command ~output_dir ~exit_code
    ~proof_circuits ~contract_info_names ~version_probes ~success_message
    ~success_diagnostic =
  let artifacts = generated_artifacts output_dir in
  let generated = generated_artifacts_to_yojson artifacts in
  let missing =
    required_artifact_problems ~output_dir ~proof_circuits artifacts
    @ contract_info_metadata_mismatches ~output_dir
        ~expected_names:contract_info_names artifacts
  in
  match missing with
  | [] ->
      (match compact_language_compatibility_problem version_probes with
      | None ->
          toolchain_report ~status:"success" ~tool ~command ~exit_code
            ~generated ~version_probes success_message
            ~diagnostic:(success_diagnostic success_message)
      | Some message ->
          toolchain_report ~status:"failed" ~tool ~command ~exit_code
            ~generated ~version_probes message
            ~diagnostic:(toolchain_failure_diagnostic message))
  | missing ->
      let message =
        Printf.sprintf
          "%s exited with code 0 but did not produce required Midnight artifacts or metadata entries in %s."
          tool (String.concat " and " missing)
      in
      toolchain_report ~status:"failed" ~tool ~command ~exit_code ~generated
        ~version_probes message
        ~diagnostic:(toolchain_failure_diagnostic message)

let compact_success_message ~tool_name ~requires_proof_artifacts =
  if requires_proof_artifacts then
    Printf.sprintf
      "Generated Compact-managed contract, ZKIR, and key artifacts with %s."
      tool_name
  else
    Printf.sprintf
      "Generated Compact-managed contract artifacts with %s; no ZKIR/key artifacts were required because no exported circuit touches ledger state."
      tool_name

let run_compact_command ~exe ~compact_file ~output_dir ~proof_circuits
    ~contract_info_names =
  let cmd =
    Printf.sprintf "%s compile %s %s" (Filename.quote exe)
      (Filename.quote compact_file) (Filename.quote output_dir)
  in
  let version_probes = toolchain_version_probes_json ~tool:"compact" exe in
  match
    preflight_toolchain_report ~tool:"compact" ~command:cmd ~output_dir
      ~version_probes
  with
  | Some report -> report
  | None ->
      (* DEF-E-17: the tool's stdout/stderr capture files were abandoned in
         the temp directory on every compile; read them and delete them, and
         surface the tool's stderr in the failure report. *)
      let rc, out_path, err_path =
        run_shell_command_bounded cmd
      in
      let _captured_stdout = read_file_if_exists out_path in
      let captured_stderr = read_file_if_exists err_path in
      remove_file_if_exists out_path;
      remove_file_if_exists err_path;
      if rc = 0 then
        let requires_proof_artifacts = proof_circuits <> [] in
        let message =
          compact_success_message ~tool_name:"compact compile"
            ~requires_proof_artifacts
        in
        successful_toolchain_report ~tool:"compact" ~command:cmd ~output_dir
          ~exit_code:rc ~proof_circuits ~contract_info_names ~version_probes
          ~success_message:message
          ~success_diagnostic:compact_success_diagnostic
      else
        let message =
          tool_failure_message "compact compile" rc captured_stderr
        in
        failed_toolchain_report ~tool:"compact" ~command:cmd ~exit_code:rc
          ~output_dir ~version_probes message

let run_compactc_command ~exe ~compact_file ~output_dir ~proof_circuits
    ~contract_info_names =
  let cmd =
    Printf.sprintf "%s %s %s" (Filename.quote exe)
      (Filename.quote compact_file) (Filename.quote output_dir)
  in
  let version_probes = toolchain_version_probes_json ~tool:"compactc" exe in
  match
    preflight_toolchain_report ~tool:"compactc" ~command:cmd ~output_dir
      ~version_probes
  with
  | Some report -> report
  | None ->
      (* DEF-E-17: as with compact, capture files are read out and deleted
         and the tool's stderr reaches the failure report. *)
      let rc, out_path, err_path =
        run_shell_command_bounded cmd
      in
      let _captured_stdout = read_file_if_exists out_path in
      let captured_stderr = read_file_if_exists err_path in
      remove_file_if_exists out_path;
      remove_file_if_exists err_path;
      if rc = 0 then
        let requires_proof_artifacts = proof_circuits <> [] in
        let message =
          compact_success_message ~tool_name:"compactc"
            ~requires_proof_artifacts
        in
        successful_toolchain_report ~tool:"compactc" ~command:cmd ~output_dir
          ~exit_code:rc ~proof_circuits ~contract_info_names ~version_probes
          ~success_message:message
          ~success_diagnostic:compactc_success_diagnostic
      else
        let message = tool_failure_message "compactc" rc captured_stderr in
        failed_toolchain_report ~tool:"compactc" ~command:cmd ~exit_code:rc
          ~output_dir ~version_probes message

let selected_toolchain_command ~compact_tool ~compactc_tool =
  match normalized_command_opt compact_tool with
  | Some exe -> Some (`Compact exe)
  | None -> (
      match normalized_command_opt compactc_tool with
      | Some exe -> Some (`Compactc exe)
      | None -> (
          match configured_command "CABOL_MIDNIGHT_COMPACT" with
          | Some exe -> Some (`Compact exe)
          | None -> (
              match configured_command "CABOL_MIDNIGHT_COMPACTC" with
              | Some exe -> Some (`Compactc exe)
              | None ->
                  if command_exists "compact" then Some (`Compact "compact")
                  else if command_exists "compactc" then Some (`Compactc "compactc")
                  else None)))

let run_toolchain ~compact_tool ~compactc_tool ~compact_file ~output_dir
    ~proof_circuits ~contract_info_names =
  if env_is_set "CABOL_MIDNIGHT_SKIP_COMPACT" then
    let message =
      "Skipped Compact toolchain because CABOL_MIDNIGHT_SKIP_COMPACT is set."
    in
    toolchain_report ~status:"skipped-env" message
      ~diagnostic:
        (Midnight_ir.diagnostic Midnight_ir.Info dummy_loc
           "MIDNIGHT-TOOLCHAIN-SKIPPED" message)
  else
    match selected_toolchain_command ~compact_tool ~compactc_tool with
    | Some (`Compact exe) ->
        run_compact_command ~exe ~compact_file ~output_dir
          ~proof_circuits ~contract_info_names
    | Some (`Compactc exe) ->
        run_compactc_command ~exe ~compact_file ~output_dir
          ~proof_circuits ~contract_info_names
    | None ->
        let message =
          "Compact toolchain not found on PATH; emitted Midnight IR and Compact source only."
        in
        toolchain_report ~status:"missing" message
          ~diagnostic:
            (Midnight_ir.diagnostic Midnight_ir.Warning dummy_loc
               "MIDNIGHT-TOOLCHAIN-MISSING" message)

let diagnostic_machine_phase (diagnostic : Midnight_ir.diagnostic) =
  if string_has_prefix ~prefix:"MIDNIGHT-TOOLCHAIN" diagnostic.code then
    "external-tool"
  else if
    String.equal diagnostic.code "MIDNIGHT-BACKEND-OFFICIAL-DIRECT-FAILED"
  then "configuration"
  else "compile"

let diagnostic_machine_rows ~contract_name ~backend_mode diagnostics =
  diagnostics
  |> List.filter (fun (diagnostic : Midnight_ir.diagnostic) ->
         match diagnostic.severity with
         | Midnight_ir.Info -> false
         | Midnight_ir.Warning | Midnight_ir.Error -> true)
  |> List.map (fun (diagnostic : Midnight_ir.diagnostic) ->
         let phase = diagnostic_machine_phase diagnostic in
         `Assoc
           [
             ("target", `String "MIDNIGHT-ZKIR-V1");
             ("backendMode", `String (backend_mode_name backend_mode));
             ("phase", `String phase);
             ("failurePhase", `String phase);
             ("layer", `String "midnight-diagnostics");
             ("severity", `String (Midnight_ir.severity_to_string diagnostic.severity));
             ("code", `String diagnostic.code);
             ("locationKind", `String "source");
             ("sourceLocation", Midnight_ir.loc_to_yojson diagnostic.loc);
             ( "location",
               `Assoc
                 [
                   ("artifactPath", `String "diagnostics.json");
                   ("contract", `String contract_name);
                   ("sourceLocation", Midnight_ir.loc_to_yojson diagnostic.loc);
                 ] );
             ("redactionStatus", `String "public-metadata-only");
             ("humanMessage", `String diagnostic.message);
           ])

let diagnostics_json ~contract_name ~backend_mode diagnostics =
  let machine_diagnostics =
    diagnostic_machine_rows ~contract_name ~backend_mode diagnostics
  in
  `Assoc
    [
      ( "diagnostics",
        `List (List.map Midnight_ir.diagnostic_to_yojson diagnostics) );
      ("machineDiagnostics", `List machine_diagnostics);
      ("machineDiagnosticCount", `Int (List.length machine_diagnostics));
    ]
  |> Midnight_ir.pp_json

let diagnostics_have_errors diagnostics =
  List.exists
    (fun d -> match d.Midnight_ir.severity with Midnight_ir.Error -> true | _ -> false)
    diagnostics

let skipped_for_ir_errors =
  Midnight_ir.diagnostic Midnight_ir.Info dummy_loc "MIDNIGHT-TOOLCHAIN-SKIPPED"
    "Skipped Compact toolchain because Midnight IR validation produced errors."

let skipped_for_ir_errors_report =
  toolchain_report ~status:"skipped-ir-errors"
    "Skipped Compact toolchain because Midnight IR validation produced errors."
    ~diagnostic:skipped_for_ir_errors

let not_requested_report =
  toolchain_report ~status:"not-requested"
    "Compact toolchain invocation was disabled by the caller."

let experimental_handoff_toolchain_report =
  toolchain_report ~status:"not-requested-backend-mode"
    "Compact toolchain invocation was not requested because backendMode is experimental-direct-handoff."

(* Lane X item 4: the retired MIDNIGHT-BACKEND-MODE-UNAVAILABLE error is
   replaced by an Info availability diagnostic (mode scope, always emitted
   when official-direct-zkir is requested) plus an outcome-dependent Error
   (gate chain failed, appended at diagnostics assembly). *)
let official_direct_availability_message =
  "official-direct-zkir is selected. Supported subset: transcript-path circuits proven through proof-server 8.0.3 (Lane S/G4 evidence); legacy-path carve-outs for map inserts and index-access-over-transcript; map membership (MZK-K, upstream-blocked) and R7 unrolled loops (CURRENT-LIMITATIONS §6) stay open."

let official_direct_availability_diagnostic =
  Midnight_ir.diagnostic Midnight_ir.Info dummy_loc
    "MIDNIGHT-BACKEND-OFFICIAL-DIRECT-AVAILABILITY"
    official_direct_availability_message

let official_direct_gate_failure_message =
  "official-direct-zkir was requested but the serializer/key/proof-runner gate chain did not fully pass; CABOL produced no trusted official ZKIR artifacts for this compile."

let official_direct_gate_failure_diagnostic =
  Midnight_ir.diagnostic Midnight_ir.Error dummy_loc
    "MIDNIGHT-BACKEND-OFFICIAL-DIRECT-FAILED"
    official_direct_gate_failure_message

let official_direct_toolchain_report =
  toolchain_report ~status:"skipped-backend-mode"
    "Skipped Compact toolchain because backendMode is official-direct-zkir; ZKIR/key artifacts come from the official serializer and proof-tool gate chain."

let official_direct_success_message =
  "Generated official direct Midnight ZKIR artifacts and verified local proof replay for the supported official-direct subset."

let official_direct_success_diagnostic =
  Midnight_ir.diagnostic Midnight_ir.Info dummy_loc
    "MIDNIGHT-BACKEND-OFFICIAL-DIRECT-ZKIR" official_direct_success_message

let official_direct_success_toolchain_report =
  toolchain_report ~status:"success" ~tool:"official-direct-zkir"
    official_direct_success_message
    ~diagnostic:official_direct_success_diagnostic

let backend_mode_diagnostics = function
  | Compact_managed_zkir | Experimental_direct_handoff -> []
  | Official_direct_zkir -> [ official_direct_availability_diagnostic ]

let diagnostic_of_validation_error (err : Frontend_validator.validation_error) =
  let severity =
    match err.severity with
    | Frontend_validator.Error -> Midnight_ir.Error
    | Frontend_validator.Warning -> Midnight_ir.Warning
    | Frontend_validator.Info -> Midnight_ir.Info
  in
  Midnight_ir.diagnostic severity err.location err.code err.message

let frontend_validation_diagnostics program =
  match Frontend_validator.validate_program program with
  | Frontend_validator.Valid -> []
  | Frontend_validator.Invalid errors ->
      List.map diagnostic_of_validation_error errors

let count_diagnostics severity diagnostics =
  List.fold_left
    (fun count diagnostic ->
      if diagnostic.Midnight_ir.severity = severity then count + 1 else count)
    0 diagnostics

let backend_mode_to_yojson ?(official_direct_success = false) = function
  | Compact_managed_zkir ->
      `Assoc
        [
          ("mode", `String (backend_mode_name Compact_managed_zkir));
          ("status", `String (backend_mode_status Compact_managed_zkir));
          ("officialZkir", `Bool false);
          ("rawZkirEmitted", `Bool false);
          ("compactSource", `String "contract.compact");
          ("directZkir", `Bool false);
          ( "message",
            `String
              "CABOL lowers to Midnight IR and Compact source; ZKIR/key artifacts are produced by the Compact toolchain when invoked." );
        ]
  | Experimental_direct_handoff ->
      `Assoc
        [
          ( "mode",
            `String (backend_mode_name Experimental_direct_handoff) );
          ( "status",
            `String (backend_mode_status Experimental_direct_handoff) );
          ("officialZkir", `Bool false);
          ("rawZkirEmitted", `Bool false);
          ("compactSource", `String "contract.compact");
          ("directZkir", `Bool false);
          ( "message",
            `String
              "CABOL selected the experimental direct-ZKIR handoff backend. It emits analysis and handoff artifacts only; it does not emit official Midnight ZKIR." );
        ]
  | Official_direct_zkir ->
      let status =
        backend_mode_status_for_compile ~official_direct_success
          Official_direct_zkir
      in
      `Assoc
        [
          ("mode", `String (backend_mode_name Official_direct_zkir));
          ("status", `String status);
          ("officialZkir", `Bool official_direct_success);
          ("rawZkirEmitted", `Bool official_direct_success);
          ("compactSource", `String "contract.compact");
          ("directZkir", `Bool official_direct_success);
          ( "message",
            `String
              (if official_direct_success then
                 "CABOL selected official-direct-zkir for this compile after official artifacts and verified proof-runner replay passed."
               else
                 "CABOL selected official-direct-zkir for this compile but the gate chain did not fully pass, so this mode fails closed and emits no trusted official ZKIR artifacts. Supported subset: transcript-path circuits proven through proof-server 8.0.3 (Lane S/G4 evidence); legacy-path carve-outs for map inserts and index-access-over-transcript; map membership (MZK-K, upstream-blocked) and R7 unrolled loops (CURRENT-LIMITATIONS §6) stay open.") );
        ]

let backend_mode_consistency_json ~official_direct_success ~backend_mode
    ~raw_zkir_emitted =
  let backend_mode_status =
    backend_mode_status_for_compile ~official_direct_success backend_mode
  in
  let effective_backend_mode =
    effective_backend_mode_for_compile ~official_direct_success backend_mode
  in
  let official_direct_available =
    official_direct_available_for_compile ~backend_mode
      ~official_direct_success
  in
  let official_zkir = official_direct_available in
  let raw_zkir_emitted = raw_zkir_emitted || official_direct_available in
  let direct_emitter_available = official_direct_available in
  let direct_handoff_stage =
    if official_direct_available then "official-direct-zkir"
    else "experimental-raw-artifact"
  in
  let direct_handoff_stage_available = true in
  let add_if condition code acc = if condition then code :: acc else acc in
  let contradictions =
    []
    (* Lane X item 4: official-direct-zkir is selectable, so requesting it
       always yields an effective backend and "selected" status. Per-compile
       trust is tracked separately by officialDirectAvailable. *)
    |> add_if
         (backend_mode = Official_direct_zkir
         && Option.is_none effective_backend_mode)
         "official-mode-has-no-effective-backend"
    |> add_if
         (backend_mode <> Official_direct_zkir
         && Option.is_none effective_backend_mode)
         "selected-mode-has-no-effective-backend"
    |> add_if
         (backend_mode = Official_direct_zkir
         && not (String.equal backend_mode_status "selected"))
         "official-mode-not-marked-selected"
    |> add_if
         (backend_mode <> Official_direct_zkir
         && not (String.equal backend_mode_status "selected"))
         "selected-mode-not-marked-selected"
    |> add_if
         (official_direct_available && backend_mode <> Official_direct_zkir)
         "official-direct-available-outside-official-mode"
    |> add_if (official_zkir && not official_direct_available)
         "official-zkir-without-official-direct-backend"
    |> add_if (raw_zkir_emitted && not official_zkir)
         "raw-zkir-emitted-without-official-zkir"
    |> add_if (direct_emitter_available && not raw_zkir_emitted)
         "direct-emitter-available-without-raw-zkir"
    |> add_if
         (String.equal direct_handoff_stage "experimental-raw-artifact"
         && raw_zkir_emitted)
         "experimental-handoff-claims-raw-zkir"
    |> add_if
         ((not direct_handoff_stage_available)
         && String.equal direct_handoff_stage "experimental-raw-artifact")
         "experimental-handoff-stage-unavailable"
    |> List.rev
  in
  `Assoc
    [
      ("format", `String "cabol-midnight-backend-mode-consistency");
      ("version", `Int 1);
      ("target", `String "MIDNIGHT-ZKIR-V1");
      ("backendMode", `String (backend_mode_name backend_mode));
      ("backendModeStatus", `String backend_mode_status);
      ("effectiveBackendMode", backend_mode_opt_json effective_backend_mode);
      ("officialDirectAvailable", `Bool official_direct_available);
      ("officialZkir", `Bool official_zkir);
      ("rawZkirEmitted", `Bool raw_zkir_emitted);
      ("directEmitterAvailable", `Bool direct_emitter_available);
      ("directHandoffStage", `String direct_handoff_stage);
      ("directHandoffStageAvailable", `Bool direct_handoff_stage_available);
      ("compactManagedAvailable", `Bool true);
      ("experimentalDirectHandoffAvailable", `Bool true);
      ("contradictions", string_list_json contradictions);
      ("consistent", `Bool (contradictions = []));
    ]

let official_direct_backend_readiness_json ?official_proof_tool_lifecycle
    ?official_proof_runner_status ?(official_proof_runner_failures = [])
    ?(official_direct_success = false) ~backend_mode official_text =
  let official_text_status = field_or_null "status" official_text in
  let official_format_finalized =
    match field_or_null "officialFormatFinalized" official_text with
    | `Bool value -> value
    | _ -> false
  in
  let official_serializer_implemented =
    match field_or_null "officialSerializerImplemented" official_text with
    | `Bool value -> value
    | _ -> false
  in
  let ast_built_count =
    match field_or_null "officialTextAstBuiltCount" official_text with
    | `Int value -> value
    | _ -> 0
  in
  let candidate_emitted =
    match field_or_null "officialTextCandidateEmitted" official_text with
    | `Bool value -> value
    | _ -> false
  in
  let requested_official =
    match backend_mode with Official_direct_zkir -> true | _ -> false
  in
  let binary_key_lifecycle_succeeded =
    match official_proof_tool_lifecycle with
    | Some result -> result.proof_lifecycle_succeeded
    | None -> false
  in
  let proof_runner_verified_success =
    match official_proof_runner_status with
    | Some "proof-runner-prove-and-verify-succeeded-verified" -> true
    | _ -> false
  in
  let blockers =
    if not requested_official then []
    else if official_direct_success then []
    else
      (if candidate_emitted then []
       else [ "official-text-candidate-not-ready" ])
      @
      (if ast_built_count > 0 then []
       else [ "official-text-ast-not-ready" ])
      @
      (if official_serializer_implemented then []
       else [ "official-zkir-serializer-unimplemented" ])
      @
      (if binary_key_lifecycle_succeeded then
        if proof_runner_verified_success then
          [ "official-direct-backend-availability-not-promoted" ]
        else if official_proof_runner_failures = [] then
          [ "official-proof-runner-replay-not-run" ]
        else official_proof_runner_failures
      else [ "binary-zkir-key-lifecycle-unimplemented" ])
  in
  let status =
    if not requested_official then "not-requested"
    else if official_direct_success then "official-direct-zkir-ready"
    else if candidate_emitted && ast_built_count > 0
            && binary_key_lifecycle_succeeded
    then
      match official_proof_runner_status with
      | Some "proof-runner-contract-ready-runtime-inputs-required" ->
          "blocked-before-proof-runner-replay-inputs"
      | Some "proof-runner-tool-not-configured" ->
          "blocked-before-proof-runner-configuration"
      | Some "proof-runner-tool-missing" ->
          "blocked-before-proof-runner-availability"
      | Some "proof-runner-version-probe-failed" ->
          "blocked-before-proof-runner-version"
      | Some "proof-runner-replay-input-validation-failed" ->
          "blocked-before-proof-runner-input-adapter"
      | Some "proof-runner-invocation-failed" ->
          "blocked-before-proof-generation"
      | Some "proof-runner-output-contract-invalid" ->
          "blocked-before-proof-output-contract"
      | Some "proof-runner-output-validation-failed" ->
          "blocked-before-proof-output-validation"
      | Some "proof-runner-contract-rejected" ->
          "blocked-by-contract-reject"
      | Some "proof-runner-verifier-rejected" ->
          "blocked-before-verifier-acceptance"
      | Some "proof-runner-prove-and-verify-succeeded-verified" ->
          "blocked-before-official-backend-promotion"
      | Some "proof-runner-prove-and-verify-succeeded-untrusted" ->
          "blocked-before-official-success-contract"
      | _ -> "blocked-before-proof-runner-replay"
    else if candidate_emitted && ast_built_count > 0 then
      "blocked-after-official-text-candidate"
    else "blocked-before-official-text-candidate"
  in
  `Assoc
    [
      ("format", `String "cabol-official-direct-zkir-backend-readiness");
      ("version", `Int 1);
      ("target", `String "MIDNIGHT-ZKIR-V1");
      ("requestedMode", `String (backend_mode_name backend_mode));
      ("status", `String status);
      ("validatorGated", `Bool true);
      ("officialDirectAvailable", `Bool official_direct_success);
      ("officialZkir", `Bool official_direct_success);
      ("rawZkirEmitted", `Bool official_direct_success);
      ( "proofRunnerStatus",
        match official_proof_runner_status with
        | Some status -> `String status
        | None -> `String "not-evaluated" );
      ("proofRunnerSuccessTrusted", `Bool proof_runner_verified_success);
      ( "officialSuccessPromotionStatus",
        `String
          (if proof_runner_verified_success then
             if official_direct_success then "promoted-official-direct-zkir"
             else "blocked-before-official-backend-promotion"
           else if binary_key_lifecycle_succeeded then
             "blocked-before-proof-runner-trusted-success"
           else "blocked-before-binary-key-lifecycle") );
      ( "officialSuccessPromotionBlocked",
        `Bool
          (requested_official && proof_runner_verified_success
         && not official_direct_success) );
      ("proofRunnerBlockers", string_list_json official_proof_runner_failures);
      ( "officialDirectGenerationDecision",
        official_direct_generation_decision_json );
      ( "externalContractDecision",
        official_external_contract_decision_json );
      ("officialFormatFinalized", `Bool official_format_finalized);
      ( "officialSerializerContractStatus",
        field_or_null "officialSerializerContractStatus" official_text );
      ( "officialSerializerBlockers",
        field_or_null "officialSerializerBlockers" official_text );
      ( "officialSerializerPinStatus",
        field_or_null "officialSerializerPinStatus" official_text );
      ( "officialSerializerPinDecisionStatus",
        field_or_null "officialSerializerPinDecisionStatus" official_text );
      ( "serializerPinProvided",
        field_or_null "serializerPinProvided" official_text );
      ( "serializerPinValidationStatus",
        field_or_null "serializerPinValidationStatus" official_text );
      ( "serializerPinValidationFailures",
        field_or_null "serializerPinValidationFailures" official_text );
      ( "serializerPinValidShape",
        field_or_null "serializerPinValidShape" official_text );
      ( "serializerPinVerifiedOfficial",
        field_or_null "serializerPinVerifiedOfficial" official_text );
      ( "providedSerializerPinContract",
        field_or_null "providedSerializerPinContract" official_text );
      ( "providedSerializerPinContractVersion",
        field_or_null "providedSerializerPinContractVersion" official_text );
      ( "providedSerializerPinKind",
        field_or_null "providedSerializerPinKind" official_text );
      ( "pinnedOfficialSerializerContract",
        field_or_null "pinnedOfficialSerializerContract" official_text );
      ( "pinnedOfficialSerializerContractVersion",
        field_or_null "pinnedOfficialSerializerContractVersion" official_text );
      ( "pinnedOfficialSourceUri",
        field_or_null "pinnedOfficialSourceUri" official_text );
      ( "pinnedOfficialContentDigest",
        field_or_null "pinnedOfficialContentDigest" official_text );
      ( "pinnedOfficialSourceRepositoryRef",
        field_or_null "pinnedOfficialSourceRepositoryRef" official_text );
      ( "pinnedOfficialCrateName",
        field_or_null "pinnedOfficialCrateName" official_text );
      ( "pinnedOfficialCrateVersion",
        field_or_null "pinnedOfficialCrateVersion" official_text );
      ( "pinnedOfficialIrFormat",
        field_or_null "pinnedOfficialIrFormat" official_text );
      ( "officialTextGrammarVersion",
        field_or_null "officialTextGrammarVersion" official_text );
      ( "officialZkirInstructionSetVersion",
        field_or_null "officialZkirInstructionSetVersion" official_text );
      ( "pinnedOfficialBinaryToolName",
        field_or_null "pinnedOfficialBinaryToolName" official_text );
      ( "pinnedOfficialSupportedCliSubcommands",
        field_or_null "pinnedOfficialSupportedCliSubcommands" official_text );
      ( "pinnedOfficialAcceptedInputExtensions",
        field_or_null "pinnedOfficialAcceptedInputExtensions" official_text );
      ( "pinnedOfficialGeneratedOutputExtensions",
        field_or_null "pinnedOfficialGeneratedOutputExtensions" official_text );
      ( "officialGrammarPinned",
        field_or_null "officialGrammarPinned" official_text );
      ( "officialSerializerImplemented",
        field_or_null "officialSerializerImplemented" official_text );
      ("officialTextStatus", official_text_status);
      ("officialTextAstBuiltCount", `Int ast_built_count);
      ( "officialTextAstCircuits",
        field_or_null "officialTextAstCircuits" official_text );
      ("officialTextCandidateEmitted", `Bool candidate_emitted);
      ( "officialTextCandidateCircuits",
        field_or_null "officialTextCandidateCircuits" official_text );
      ("blockers", string_list_json blockers);
      ( "message",
        `String
          (if requested_official then
             if official_direct_success then
               "official-direct-zkir is selected for this compile. CABOL has current official text/source-map, binary ZKIR, prover-key, verifier-key, and verified proof-runner replay artifacts."
             else if proof_runner_verified_success then
               "official-direct-zkir is still fail-closed. CABOL has current official text/source-map, binary ZKIR, prover-key, verifier-key, and verified proof-runner replay artifacts; official success still requires the remaining success conjuncts (serializer promotion, proof-runner digest binding) to pass."
             else if binary_key_lifecycle_succeeded then
               "official-direct-zkir is still fail-closed. CABOL has current official text/source-map, binary ZKIR, prover-key, and verifier-key artifacts; proof-runner replay must succeed under a verified official runner contract before official success can be claimed."
             else
               "official-direct-zkir is still fail-closed. CABOL records the AST-backed official-text candidate readiness, but the serializer and the .bzkir/prover/verifier key lifecycle did not produce trusted artifacts for this compile."
           else
             "official-direct-zkir was not requested for this compile.") );
    ]

let artifact_manifest_json ~ir ~output_dir ~toolchain ~backend_mode
    ~official_proof_tool_config ~official_serializer_tool_config
    ~official_serializer_external_validation ~official_serializer_promotion
    ~official_proof_tool_lifecycle ~official_proof_runner_contract
    ~official_direct_success
    ~direct_zkir_rendered_artifacts ~direct_zkir_sidecar_files diagnostics =
  let artifact name = `String name in
  let proof_circuit_names = proof_circuits ir in
  let direct_zkir_comparison =
    parse_artifact_json direct_zkir_rendered_artifacts.comparison
  in
  let direct_zkir_raw_artifact =
    parse_artifact_json direct_zkir_rendered_artifacts.raw_artifact
  in
  let direct_zkir_official_emitter =
    parse_artifact_json direct_zkir_rendered_artifacts.official_emitter
  in
  let direct_zkir_official_text =
    parse_artifact_json direct_zkir_rendered_artifacts.official_text
  in
  let direct_zkir_expected_contents =
    direct_zkir_artifact_expected_contents direct_zkir_rendered_artifacts
  in
  let proof_plan_circuit_rows = proof_plan_circuit_rows ir in
  let proof_plan =
    proof_plan_json_of_rows ~proof_circuit_names proof_plan_circuit_rows
  in
  let proof_surface = aggregate_proof_surface proof_plan_circuit_rows in
  let midnight_abi_sidecar = midnight_abi_json ~backend_mode ir in
  let raw_zkir_emitted =
    official_direct_success
    || bool_field_or_default "rawZkirEmitted" ~default:false
         direct_zkir_comparison
  in
  let official_direct_proof_artifacts =
    official_direct_proof_artifacts_json ~output_dir ~backend_mode
      ~official_proof_tool_config ~official_direct_success
      ~official_proof_runner_status:
        official_proof_runner_contract.proof_runner_status
      ~official_proof_runner_ready_for_replay:
        official_proof_runner_contract.proof_runner_ready_for_replay
      ~official_proof_runner_failures:
        official_proof_runner_contract.proof_runner_failures
      ~official_serializer_promotion ?official_proof_tool_lifecycle
      ~proof_circuits:proof_circuit_names direct_zkir_official_text
  in
  let proof_file_discovery =
    proof_file_discovery_json ~output_dir ~backend_mode
      ~proof_circuits:proof_circuit_names ~official_direct_proof_artifacts
  in
  let artifact_staleness_summary =
    artifact_staleness_summary_json ~output_dir ~backend_mode ~toolchain
      ~proof_circuits:proof_circuit_names ~direct_zkir_expected_contents
      ~direct_zkir_sidecar_files ~official_direct_proof_artifacts
  in
  `Assoc
    [
      ("target", `String "MIDNIGHT-ZKIR-V1");
      ("contract", `String ir.Midnight_ir.contract_name);
      ("abiVersion", `String midnight_abi_version);
      ("abiSchemaVersion", `Int midnight_abi_schema_version);
      ("backendMode", `String (backend_mode_name backend_mode));
      ( "backendModeStatus",
        `String
          (backend_mode_status_for_compile ~official_direct_success
             backend_mode) );
      ( "effectiveBackendMode",
        backend_mode_opt_json
          (effective_backend_mode_for_compile ~official_direct_success
             backend_mode) );
      ("directBackendMode", `String direct_backend_mode_name);
      ("officialZkir", `Bool official_direct_success);
      ("rawZkirEmitted", `Bool raw_zkir_emitted);
      ("directEmitterAvailable", `Bool official_direct_success);
      ("proofSurface", `String proof_surface);
      ( "proofSurfaceSummary",
        proof_surface_summary_json proof_plan_circuit_rows );
      ( "backendModePolicy",
        backend_mode_policy_json ~official_direct_success backend_mode );
      ( "backendModeConsistency",
        backend_mode_consistency_json ~official_direct_success ~backend_mode
          ~raw_zkir_emitted );
      ("backend", backend_mode_to_yojson ~official_direct_success backend_mode);
      ( "officialDirectBackendReadiness",
        official_direct_backend_readiness_json ?official_proof_tool_lifecycle
          ~official_proof_runner_status:
            official_proof_runner_contract.proof_runner_status
          ~official_proof_runner_failures:
            official_proof_runner_contract.proof_runner_failures
          ~official_direct_success ~backend_mode
          direct_zkir_official_text );
      ( "contractInterface",
        contract_interface_json ~backend_mode ir proof_plan_circuit_rows );
      ("midnightAbiArtifact", `String midnight_abi_artifact_name);
      ( "midnightAbiArtifactStatus",
        artifact_status_json ~output_dir midnight_abi_artifact_name );
      ("proofArtifactsRequired", `Bool (proof_circuit_names <> []));
      ("proofCircuits", string_list_json proof_circuit_names);
      ("compactSource", compact_source_contract_json);
      ("proofPlan", proof_plan);
      ( "directZkirBoundaryArtifact",
        `String "contract.direct-zkir-boundary.json" );
      ( "directZkirBoundary",
        Direct_zkir_boundary.to_yojson
          ~source_plan:"contract.direct-zkir-plan.json" ir );
      ( "proofArtifactStatus",
        proof_artifact_statuses_json ~output_dir proof_circuit_names );
      ( "directZkirEligibility",
        Direct_zkir_plan.eligibility_json
          ~plan_artifact:"contract.direct-zkir-plan.json"
          ~boundary_artifact:"contract.direct-zkir-boundary.json"
          ~draft_artifact:"contract.direct-zkir-draft.json"
          ~wire_program_artifact:"contract.direct-zkir-wire-program.json"
          ~encoder_input_artifact:"contract.direct-zkir-encoder-input.json"
          ~raw_preview_artifact:"contract.direct-zkir-raw-preview.json"
          ~raw_encoder_artifact:"contract.direct-zkir-raw-encoder.json"
          ~raw_text_candidate_artifact:"contract.direct-zkir-raw-text.json"
          ~raw_artifact_artifact:"contract.direct-zkir-raw-artifact.json"
          ~comparison_artifact:"contract.direct-zkir-comparison.json" ir );
      ( "directZkirArtifactStatus",
        direct_zkir_artifact_statuses_json ~output_dir
          direct_zkir_expected_contents );
      ( "directZkirHandoffStatus",
        direct_zkir_handoff_manifest_summary_json
          ~raw_artifact:direct_zkir_raw_artifact direct_zkir_comparison );
      ( "officialDirectEmitterArtifact",
        `String "contract.direct-zkir-official-emitter.json" );
      ( "officialDirectEmitterMapArtifact",
        `String "contract.direct-zkir-official-emitter.map.json" );
      ( "officialDirectEmitter",
        Direct_zkir_emit.summary_json direct_zkir_official_emitter );
      ( "officialDirectTextArtifact",
        `String "contract.direct-zkir-official-text.json" );
      ( "officialDirectText",
        Direct_zkir_emit.official_text_summary_json direct_zkir_official_text );
      ( "officialDirectSerializerToolContract",
        official_serializer_tool_contract_json
          ?official_proof_tool_lifecycle
          ~requested_official:(backend_mode = Official_direct_zkir)
          ~backend_mode ~expected_contract:ir.Midnight_ir.contract_name
          ~output_dir ~midnight_abi:midnight_abi_sidecar
          ~official_serializer_tool_config
          ~external_validation:official_serializer_external_validation
          ~promotion:official_serializer_promotion
          direct_zkir_official_text );
      ("officialDirectProofArtifacts", official_direct_proof_artifacts);
      ("proofFileDiscovery", proof_file_discovery);
      ("artifactStalenessSummary", artifact_staleness_summary);
      ( "officialDirectProofRunner",
        redact_command_output_fields_json
          official_proof_runner_contract.proof_runner_json );
      ( "officialDirectProofRunnerMachine",
        official_proof_runner_machine_summary_json
          ~contract_name:ir.Midnight_ir.contract_name ~backend_mode
          official_proof_runner_contract );
      ( "officialDirectProofRunnerReplayArtifact",
        `String official_proof_runner_replay_artifact_name );
      ( "officialDirectProofRunnerReplayArtifactStatus",
        artifact_status_json ~output_dir
          official_proof_runner_replay_artifact_name );
      ( "directZkirComparisonStatus",
        direct_zkir_comparison_manifest_summary_json direct_zkir_comparison );
      ( "officialDirectComparisonGate",
        official_direct_comparison_gate_json direct_zkir_comparison );
      ( "directZkirRawPreviewFileStatus",
        direct_zkir_raw_preview_file_statuses_json ~output_dir
          ~preview_files:direct_zkir_sidecar_files.raw_preview_files
          ~preview_map_files:direct_zkir_sidecar_files.raw_preview_map_files
          ~preview_program_files:
            direct_zkir_sidecar_files.raw_preview_program_files );
      ( "directZkirRawEncoderFileStatus",
        direct_zkir_raw_encoder_file_statuses_json ~output_dir
          ~encoder_files:direct_zkir_sidecar_files.raw_encoder_files );
      ( "directZkirOfficialTextCandidateFileStatus",
        direct_zkir_official_text_candidate_file_statuses_json ~output_dir
          ~candidate_files:
            direct_zkir_sidecar_files.official_text_candidate_files
          ~candidate_map_files:
            direct_zkir_sidecar_files.official_text_candidate_map_files );
      ( "directZkirOfficialIrSourceCandidateFileStatus",
        direct_zkir_official_ir_source_candidate_file_statuses_json ~output_dir
          ~candidate_files:
            direct_zkir_sidecar_files.official_ir_source_candidate_files
          ~candidate_map_files:
            direct_zkir_sidecar_files.official_ir_source_candidate_map_files
      );
      ( "directZkirRawTextCandidateFileStatus",
        direct_zkir_raw_text_candidate_file_statuses_json ~output_dir
          ~candidate_files:direct_zkir_sidecar_files.raw_text_candidate_files
          ~candidate_map_files:
            direct_zkir_sidecar_files.raw_text_candidate_map_files );
      ( "directZkirRawArtifactFileStatus",
        direct_zkir_raw_artifact_file_statuses_json ~output_dir
          ~raw_artifact_json:direct_zkir_raw_artifact
          ~artifact_files:direct_zkir_sidecar_files.raw_artifact_files
          ~artifact_map_files:direct_zkir_sidecar_files.raw_artifact_map_files
      );
      ("abi", abi_manifest_json ir);
      ("outputDir", `String output_dir);
      ( "artifacts",
        `Assoc
          [
            ("midnightIr", artifact "contract.midnight-ir.json");
            ("midnightExec", artifact "contract.midnight-exec.json");
            ("midnightAbi", artifact midnight_abi_artifact_name);
            ("compact", artifact "contract.compact");
            ("directZkirPlan", artifact "contract.direct-zkir-plan.json");
            ( "directZkirBoundary",
              artifact "contract.direct-zkir-boundary.json" );
            ("directZkirDraft", artifact "contract.direct-zkir-draft.json");
            ( "directZkirWireProgram",
              artifact "contract.direct-zkir-wire-program.json" );
            ( "directZkirEncoderInput",
              artifact "contract.direct-zkir-encoder-input.json" );
            ( "officialDirectEmitter",
              artifact "contract.direct-zkir-official-emitter.json" );
            ( "officialDirectEmitterMap",
              artifact "contract.direct-zkir-official-emitter.map.json" );
            ( "officialDirectText",
              artifact "contract.direct-zkir-official-text.json" );
            ( "directZkirRawPreview",
              artifact "contract.direct-zkir-raw-preview.json" );
            ( "directZkirRawEncoder",
              artifact "contract.direct-zkir-raw-encoder.json" );
            ( "directZkirRawTextCandidate",
              artifact "contract.direct-zkir-raw-text.json" );
            ( "directZkirRawArtifact",
              artifact "contract.direct-zkir-raw-artifact.json" );
            ( "directZkirRawTextCandidateDirectory",
              artifact "direct-zkir/raw-text/" );
            ( "directZkirOfficialTextCandidateDirectory",
              artifact "direct-zkir/official-text/" );
            ( "officialDirectProofArtifactDirectory",
              artifact "direct-zkir/official/" );
            ( "directZkirRawArtifactDirectory",
              artifact "direct-zkir/raw-artifact/" );
            ( "directZkirRawEncoderDirectory",
              artifact "direct-zkir/raw-encoder/" );
            ( "directZkirRawPreviewDirectory",
              artifact "direct-zkir/raw-preview/" );
            ( "directZkirComparison",
              artifact "contract.direct-zkir-comparison.json" );
            ("proofArtifactIndex", artifact "contract.proof-artifacts.json");
            ( "officialProofRunnerReplay",
              artifact official_proof_runner_replay_artifact_name );
            ("diagnostics", artifact "diagnostics.json");
            ("manifest", artifact "contract.midnight-artifacts.json");
            ("compilerDirectory", artifact "compiler/");
            ("contractDirectory", artifact "contract/");
            ("keysDirectory", artifact "keys/");
            ("zkirDirectory", artifact "zkir/");
          ] );
      ( "generatedArtifacts",
        generated_artifacts_to_yojson (generated_artifacts output_dir) );
      ( "diagnostics",
        `Assoc
          [
            ("errors", `Int (count_diagnostics Midnight_ir.Error diagnostics));
            ("warnings", `Int (count_diagnostics Midnight_ir.Warning diagnostics));
            ("infos", `Int (count_diagnostics Midnight_ir.Info diagnostics));
          ] );
      ("toolchain", toolchain.manifest);
    ]

let artifact_manifest ~ir ~output_dir ~toolchain ~backend_mode
    ~official_proof_tool_config ~official_serializer_tool_config
    ~official_serializer_external_validation ~official_serializer_promotion
    ~official_proof_tool_lifecycle ~official_proof_runner_contract
    ~official_direct_success
    ~direct_zkir_rendered_artifacts ~direct_zkir_sidecar_files diagnostics =
  artifact_manifest_json ~ir ~output_dir ~toolchain ~backend_mode
    ~official_proof_tool_config ~official_serializer_tool_config
    ~official_serializer_external_validation ~official_serializer_promotion
    ~official_proof_tool_lifecycle ~official_proof_runner_contract
    ~official_direct_success ~direct_zkir_rendered_artifacts
    ~direct_zkir_sidecar_files diagnostics
  |> Midnight_ir.pp_json

let proof_artifact_index_json ~ir ~output_dir ~toolchain ~backend_mode
    ~official_proof_tool_config ~official_serializer_tool_config
    ~official_serializer_pin ~official_serializer_external_validation
    ~official_serializer_promotion ~official_proof_tool_lifecycle
    ~official_proof_runner_contract ~official_direct_success
    ~direct_zkir_rendered_artifacts ~direct_zkir_sidecar_files =
  let proof_circuit_names = proof_circuits ir in
  let proof_plan_circuit_rows = proof_plan_circuit_rows ir in
  let proof_plan =
    proof_plan_json_of_rows ~proof_circuit_names proof_plan_circuit_rows
  in
  let proof_surface = aggregate_proof_surface proof_plan_circuit_rows in
  let official_text =
    Direct_zkir_emit.official_text_json ?official_serializer_pin ir
  in
  let midnight_abi_sidecar = midnight_abi_json ~backend_mode ir in
  let official_direct_proof_artifacts =
    official_direct_proof_artifacts_json ~output_dir ~backend_mode
      ~official_proof_tool_config ~official_direct_success
      ~official_proof_runner_status:
        official_proof_runner_contract.proof_runner_status
      ~official_proof_runner_ready_for_replay:
        official_proof_runner_contract.proof_runner_ready_for_replay
      ~official_proof_runner_failures:
        official_proof_runner_contract.proof_runner_failures
      ~official_serializer_promotion ?official_proof_tool_lifecycle
      ~proof_circuits:proof_circuit_names official_text
  in
  let proof_file_discovery =
    proof_file_discovery_json ~output_dir ~backend_mode
      ~proof_circuits:proof_circuit_names ~official_direct_proof_artifacts
  in
  let direct_zkir_expected_contents =
    direct_zkir_artifact_expected_contents direct_zkir_rendered_artifacts
  in
  let artifact_staleness_summary =
    artifact_staleness_summary_json ~output_dir ~backend_mode ~toolchain
      ~proof_circuits:proof_circuit_names ~direct_zkir_expected_contents
      ~direct_zkir_sidecar_files ~official_direct_proof_artifacts
  in
  `Assoc
    [
      ("format", `String "cabol-midnight-proof-artifacts");
      ("version", `Int 1);
      ("target", `String "MIDNIGHT-ZKIR-V1");
      ("contract", `String ir.Midnight_ir.contract_name);
      ("abiVersion", `String midnight_abi_version);
      ("abiSchemaVersion", `Int midnight_abi_schema_version);
      ("backendMode", `String (backend_mode_name backend_mode));
      ( "backendModeStatus",
        `String
          (backend_mode_status_for_compile ~official_direct_success
             backend_mode) );
      ( "effectiveBackendMode",
        backend_mode_opt_json
          (effective_backend_mode_for_compile ~official_direct_success
             backend_mode) );
      ("directBackendMode", `String direct_backend_mode_name);
      ("officialZkir", `Bool official_direct_success);
      ("rawZkirEmitted", `Bool official_direct_success);
      ("directEmitterAvailable", `Bool official_direct_success);
      ("proofSurface", `String proof_surface);
      ( "proofSurfaceSummary",
        proof_surface_summary_json proof_plan_circuit_rows );
      ( "backendModePolicy",
        backend_mode_policy_json ~official_direct_success backend_mode );
      ( "backendModeConsistency",
        backend_mode_consistency_json ~official_direct_success ~backend_mode
          ~raw_zkir_emitted:official_direct_success );
      ("backend", backend_mode_to_yojson ~official_direct_success backend_mode);
      ( "officialDirectBackendReadiness",
        official_direct_backend_readiness_json ?official_proof_tool_lifecycle
          ~official_proof_runner_status:
            official_proof_runner_contract.proof_runner_status
          ~official_proof_runner_failures:
            official_proof_runner_contract.proof_runner_failures
          ~official_direct_success ~backend_mode official_text );
      ( "contractInterface",
        contract_interface_json ~backend_mode ir proof_plan_circuit_rows );
      ("midnightAbiArtifact", `String midnight_abi_artifact_name);
      ( "midnightAbiArtifactStatus",
        artifact_status_json ~output_dir midnight_abi_artifact_name );
      ("proofArtifactsRequired", `Bool (proof_circuit_names <> []));
      ("proofCircuits", string_list_json proof_circuit_names);
      ("compactSource", compact_source_contract_json);
      ("proofPlan", proof_plan);
      ( "directZkirBoundaryArtifact",
        `String "contract.direct-zkir-boundary.json" );
      ( "directZkirBoundary",
        Direct_zkir_boundary.to_yojson
          ~source_plan:"contract.direct-zkir-plan.json" ir );
      ( "officialDirectEmitterArtifact",
        `String "contract.direct-zkir-official-emitter.json" );
      ( "officialDirectEmitterMapArtifact",
        `String "contract.direct-zkir-official-emitter.map.json" );
      ( "officialDirectEmitter",
        Direct_zkir_emit.to_yojson ir |> Direct_zkir_emit.summary_json );
      ( "officialDirectTextArtifact",
        `String "contract.direct-zkir-official-text.json" );
      ( "officialDirectText",
        official_text |> Direct_zkir_emit.official_text_summary_json );
      ( "officialDirectSerializerToolContract",
        official_serializer_tool_contract_json
          ?official_proof_tool_lifecycle
          ~requested_official:(backend_mode = Official_direct_zkir)
          ~backend_mode ~expected_contract:ir.Midnight_ir.contract_name
          ~output_dir ~midnight_abi:midnight_abi_sidecar
          ~official_serializer_tool_config
          ~external_validation:official_serializer_external_validation
          ~promotion:official_serializer_promotion
          official_text );
      ("officialDirectProofArtifacts", official_direct_proof_artifacts);
      ("proofFileDiscovery", proof_file_discovery);
      ("artifactStalenessSummary", artifact_staleness_summary);
      ( "officialDirectProofRunner",
        redact_command_output_fields_json
          official_proof_runner_contract.proof_runner_json );
      ( "officialDirectProofRunnerMachine",
        official_proof_runner_machine_summary_json
          ~contract_name:ir.Midnight_ir.contract_name ~backend_mode
          official_proof_runner_contract );
      ( "officialDirectProofRunnerReplayArtifact",
        `String official_proof_runner_replay_artifact_name );
      ( "officialDirectProofRunnerReplayArtifactStatus",
        artifact_status_json ~output_dir
          official_proof_runner_replay_artifact_name );
      ( "proofArtifactStatus",
        proof_artifact_statuses_json ~output_dir proof_circuit_names );
      ( "generatedArtifacts",
        generated_artifacts_to_yojson (generated_artifacts output_dir) );
      ("toolchain", toolchain.manifest);
    ]

let proof_artifact_index ~ir ~output_dir ~toolchain ~backend_mode
    ~official_proof_tool_config ~official_serializer_tool_config
    ~official_serializer_pin ~official_serializer_external_validation
    ~official_serializer_promotion ~official_proof_tool_lifecycle
    ~official_proof_runner_contract ~official_direct_success
    ~direct_zkir_rendered_artifacts ~direct_zkir_sidecar_files =
  proof_artifact_index_json ~ir ~output_dir ~toolchain ~backend_mode
    ~official_proof_tool_config ~official_serializer_tool_config
    ~official_serializer_pin ~official_serializer_external_validation
    ~official_serializer_promotion ~official_proof_tool_lifecycle
    ~official_proof_runner_contract ~official_direct_success
    ~direct_zkir_rendered_artifacts ~direct_zkir_sidecar_files
  |> Midnight_ir.pp_json

let compile_ir_to_directory ?(invoke_toolchain = true)
    ?(backend_mode = default_backend_mode) ?compact_tool ?compactc_tool
    ?managed_reference_root
    ?(official_proof_tool_config = official_proof_tool_config_from_env ())
    ?(official_proof_runner_config = official_proof_runner_config_from_env ())
    ?(official_serializer_tool_config = official_serializer_tool_config_from_env ())
    ?official_serializer_pin ?ir_minor ?ir_major ?ledger_v9
    ~output_dir (base_ir : Midnight_ir.t) =
  let timings = Phase_timings.from_env () in
  let time phase body = Phase_timings.with_phase timings phase body in
  (* Explicit CLI/env version selection wins; otherwise the single version
     authority resolves the effective line from the environment. The
     defaults preserve the v2/v8 line byte-identically. *)
  let effective_ir_major =
    match ir_major with
    | Some major -> major
    | None -> Direct_zkir_emit.ir_major_version_from_env ()
  in
  let effective_ir_minor =
    match ir_minor with
    | Some minor -> minor
    | None ->
        Direct_zkir_emit.ir_minor_version_from_env
          ~ir_major:effective_ir_major ()
  in
  let effective_ledger_v9 =
    match ledger_v9 with
    | Some selected -> selected
    | None -> effective_ir_major = 3
  in
  time Compile_ir (fun () ->
  ensure_dir output_dir;
  let mode_diagnostics = backend_mode_diagnostics backend_mode in
  let ir =
    { base_ir with diagnostics = base_ir.diagnostics @ mode_diagnostics }
  in
  let compact_source =
    time Compact (fun () -> Compact_gen.render ir)
  in
  let midnight_abi =
    time Abi (fun () ->
      midnight_abi ~backend_mode ir)
  in
  let ir_file = Filename.concat output_dir "contract.midnight-ir.json" in
  let midnight_exec_file =
    Filename.concat output_dir "contract.midnight-exec.json"
  in
  let midnight_abi_file = Filename.concat output_dir midnight_abi_artifact_name in
  let compact_file = Filename.concat output_dir "contract.compact" in
  let direct_zkir_plan_file =
    Filename.concat output_dir "contract.direct-zkir-plan.json"
  in
  let direct_zkir_draft_file =
    Filename.concat output_dir "contract.direct-zkir-draft.json"
  in
  let direct_zkir_boundary_file =
    Filename.concat output_dir "contract.direct-zkir-boundary.json"
  in
  let direct_zkir_wire_program_file =
    Filename.concat output_dir "contract.direct-zkir-wire-program.json"
  in
  let direct_zkir_encoder_input_file =
    Filename.concat output_dir "contract.direct-zkir-encoder-input.json"
  in
  let direct_zkir_raw_preview_file =
    Filename.concat output_dir "contract.direct-zkir-raw-preview.json"
  in
  let direct_zkir_official_emitter_file =
    Filename.concat output_dir "contract.direct-zkir-official-emitter.json"
  in
  let direct_zkir_official_emitter_map_file =
    Filename.concat output_dir "contract.direct-zkir-official-emitter.map.json"
  in
  let direct_zkir_official_text_file =
    Filename.concat output_dir "contract.direct-zkir-official-text.json"
  in
  let direct_zkir_raw_encoder_file =
    Filename.concat output_dir "contract.direct-zkir-raw-encoder.json"
  in
  let direct_zkir_raw_text_file =
    Filename.concat output_dir "contract.direct-zkir-raw-text.json"
  in
  let direct_zkir_raw_artifact_file =
    Filename.concat output_dir "contract.direct-zkir-raw-artifact.json"
  in
  let direct_zkir_comparison_file =
    Filename.concat output_dir "contract.direct-zkir-comparison.json"
  in
  let diagnostics_file = Filename.concat output_dir "diagnostics.json" in
  let proof_artifacts_file =
    Filename.concat output_dir "contract.proof-artifacts.json"
  in
  let proof_runner_replay_artifact_file =
    Filename.concat output_dir official_proof_runner_replay_artifact_name
  in
  let manifest_file =
    Filename.concat output_dir "contract.midnight-artifacts.json"
  in
  let direct_zkir_plan =
    time Plan (fun () -> Direct_zkir_plan.render ir)
  in
  let direct_zkir_boundary =
    time Boundary (fun () -> Direct_zkir_boundary.render ir)
  in
  let direct_zkir_draft =
    time Draft (fun () -> Direct_zkir_draft.render ir)
  in
  let direct_zkir_wire_program =
    time Wire_program (fun () -> Direct_zkir_wire_program.render ir)
  in
  let direct_zkir_encoder_input =
    time Encoder_input (fun () -> Direct_zkir_encoder_input.render ir)
  in
  let direct_zkir_official_emitter =
    time Emitter (fun () -> Direct_zkir_emit.render ir)
  in
  let direct_zkir_official_emitter_map =
    time Emitter_map (fun () -> Direct_zkir_emit.render_map ir)
  in
  let direct_zkir_official_text =
    time Official_text (fun () ->
      Direct_zkir_emit.render_official_text ~ir_minor:effective_ir_minor
        ~ir_major:effective_ir_major ?official_serializer_pin ir)
  in
  let direct_zkir_raw_preview =
    time Raw_preview (fun () -> Direct_zkir_raw_preview.render ir)
  in
  let direct_zkir_raw_encoder =
    time Raw_encoder (fun () -> Direct_zkir_raw_encoder.render ir)
  in
  let direct_zkir_raw_text =
    time Raw_text (fun () -> Direct_zkir_raw_text.render ir)
  in
  let direct_zkir_raw_artifact =
    time Raw_artifact (fun () -> Direct_zkir_raw_artifact.render ir)
  in
  let direct_zkir_plan_json =
    time Artifact_parse (fun () -> parse_artifact_json direct_zkir_plan)
  in
  let direct_zkir_boundary_json =
    time Artifact_parse (fun () -> parse_artifact_json direct_zkir_boundary)
  in
  let direct_zkir_draft_json =
    time Artifact_parse (fun () -> parse_artifact_json direct_zkir_draft)
  in
  let direct_zkir_wire_program_json =
    time Artifact_parse (fun () -> parse_artifact_json direct_zkir_wire_program)
  in
  let direct_zkir_encoder_input_json =
    time Artifact_parse (fun () -> parse_artifact_json direct_zkir_encoder_input)
  in
  let _direct_zkir_official_emitter_json =
    time Artifact_parse (fun () -> parse_artifact_json direct_zkir_official_emitter)
  in
  let _direct_zkir_official_emitter_map_json =
    time Artifact_parse (fun () -> parse_artifact_json direct_zkir_official_emitter_map)
  in
  let direct_zkir_official_text_json =
    time Artifact_parse (fun () -> parse_artifact_json direct_zkir_official_text)
  in
  let direct_zkir_raw_preview_json =
    time Artifact_parse (fun () -> parse_artifact_json direct_zkir_raw_preview)
  in
  let direct_zkir_raw_encoder_json =
    time Artifact_parse (fun () -> parse_artifact_json direct_zkir_raw_encoder)
  in
  let direct_zkir_raw_text_json =
    time Artifact_parse (fun () -> parse_artifact_json direct_zkir_raw_text)
  in
  let direct_zkir_raw_artifact_json =
    time Artifact_parse (fun () -> parse_artifact_json direct_zkir_raw_artifact)
  in
  let direct_zkir_sidecar_files =
    time Sidecars (fun () ->
      direct_zkir_sidecar_files_from_json
      ~encoder_input_json:direct_zkir_encoder_input_json
      ~official_text_json:direct_zkir_official_text_json
      ~raw_preview_json:direct_zkir_raw_preview_json
      ~raw_encoder_json:direct_zkir_raw_encoder_json
      ~raw_text_json:direct_zkir_raw_text_json
      ~raw_artifact_json:direct_zkir_raw_artifact_json)
  in
  time Initial_writes (fun () ->
  write_file ir_file (Midnight_ir.pp_json (Midnight_ir.to_yojson ir));
  write_file midnight_exec_file (Exec_ir_emit.render ir);
  write_file midnight_abi_file midnight_abi;
  write_file compact_file compact_source;
  write_file direct_zkir_plan_file direct_zkir_plan;
  write_file direct_zkir_boundary_file direct_zkir_boundary;
  write_file direct_zkir_draft_file direct_zkir_draft;
  write_file direct_zkir_wire_program_file direct_zkir_wire_program;
  write_file direct_zkir_encoder_input_file direct_zkir_encoder_input;
  write_file direct_zkir_official_emitter_file direct_zkir_official_emitter;
  write_file direct_zkir_official_emitter_map_file
    direct_zkir_official_emitter_map;
  write_file direct_zkir_official_text_file direct_zkir_official_text;
  write_file direct_zkir_raw_preview_file direct_zkir_raw_preview;
  write_file direct_zkir_raw_encoder_file direct_zkir_raw_encoder;
  write_file direct_zkir_raw_text_file direct_zkir_raw_text;
  write_file direct_zkir_raw_artifact_file direct_zkir_raw_artifact;
  direct_zkir_sidecar_files.raw_preview_files
  |> List.iter (fun (_circuit, path, content) ->
         write_file (Filename.concat output_dir path) content);
  direct_zkir_sidecar_files.raw_preview_map_files
  |> List.iter (fun (_circuit, path, content) ->
         write_file (Filename.concat output_dir path) content);
  direct_zkir_sidecar_files.raw_preview_program_files
  |> List.iter (fun (_circuit, path, content) ->
         write_file (Filename.concat output_dir path) content);
  direct_zkir_sidecar_files.raw_encoder_files
  |> List.iter (fun (_circuit, path, content) ->
         write_file (Filename.concat output_dir path) content);
  direct_zkir_sidecar_files.official_text_candidate_files
  |> List.iter (fun (_circuit, path, content) ->
         write_file (Filename.concat output_dir path) content);
  direct_zkir_sidecar_files.official_text_candidate_map_files
  |> List.iter (fun (_circuit, path, content) ->
         write_file (Filename.concat output_dir path) content);
  direct_zkir_sidecar_files.official_ir_source_candidate_files
  |> List.iter (fun (_circuit, path, content) ->
         write_file (Filename.concat output_dir path) content);
  direct_zkir_sidecar_files.official_ir_source_candidate_map_files
  |> List.iter (fun (_circuit, path, content) ->
         write_file (Filename.concat output_dir path) content);
  direct_zkir_sidecar_files.raw_text_candidate_files
  |> List.iter (fun (_circuit, path, content) ->
         write_file (Filename.concat output_dir path) content);
  direct_zkir_sidecar_files.raw_text_candidate_map_files
  |> List.iter (fun (_circuit, path, content) ->
         write_file (Filename.concat output_dir path) content);
  direct_zkir_sidecar_files.raw_artifact_files
  |> List.iter (fun (_circuit, path, content) ->
         write_file (Filename.concat output_dir path) content);
  direct_zkir_sidecar_files.raw_artifact_map_files
  |> List.iter (fun (_circuit, path, content) ->
         write_file (Filename.concat output_dir path) content));
  let proof_circuits = proof_circuits ir in
  let contract_info_names = contract_info_expected_names ir in
  let toolchain =
    time Toolchain (fun () ->
      match backend_mode with
    | Official_direct_zkir -> official_direct_toolchain_report
    | Experimental_direct_handoff -> experimental_handoff_toolchain_report
    | Compact_managed_zkir ->
        if not invoke_toolchain then not_requested_report
        else if diagnostics_have_errors ir.diagnostics then skipped_for_ir_errors_report
        else run_toolchain ~compact_tool ~compactc_tool ~compact_file ~output_dir
            ~proof_circuits ~contract_info_names)
  in
  let initial_diagnostics =
    ir.diagnostics
    @
    match toolchain.diagnostic with
    | None -> []
    | Some d -> [ d ]
  in
  write_file diagnostics_file
    (diagnostics_json ~contract_name:ir.Midnight_ir.contract_name
       ~backend_mode initial_diagnostics);
  let render_direct_zkir_comparison toolchain =
    time Comparison (fun () ->
    Direct_zkir_comparison.to_yojson_from_artifacts
      ~source_plan:"contract.direct-zkir-plan.json"
      ~source_boundary:"contract.direct-zkir-boundary.json"
      ~source_draft:"contract.direct-zkir-draft.json" ~output_dir
      ~source_wire_program:"contract.direct-zkir-wire-program.json"
      ~source_encoder_input:"contract.direct-zkir-encoder-input.json"
      ~source_raw_preview:"contract.direct-zkir-raw-preview.json"
      ~source_raw_encoder:"contract.direct-zkir-raw-encoder.json"
      ~source_raw_text_candidate:"contract.direct-zkir-raw-text.json"
      ~source_raw_artifact:"contract.direct-zkir-raw-artifact.json"
      ?managed_reference_root
      ~toolchain_manifest:toolchain.manifest ~proof_circuits
      ~plan:direct_zkir_plan_json ~boundary:direct_zkir_boundary_json
      ~draft:direct_zkir_draft_json ~wire_program:direct_zkir_wire_program_json
      ~encoder_input:direct_zkir_encoder_input_json
      ~raw_preview:direct_zkir_raw_preview_json
      ~raw_preview_map_files:direct_zkir_sidecar_files.raw_preview_map_files
      ~raw_preview_program_files:
        direct_zkir_sidecar_files.raw_preview_program_files
      ~raw_encoder:direct_zkir_raw_encoder_json
      ~raw_encoder_files:direct_zkir_sidecar_files.raw_encoder_files
      ~raw_text_candidate:direct_zkir_raw_text_json
      ~raw_text_candidate_map_files:
        direct_zkir_sidecar_files.raw_text_candidate_map_files
      ~raw_artifact:direct_zkir_raw_artifact_json
      ~raw_artifact_files:direct_zkir_sidecar_files.raw_artifact_files
      ~raw_artifact_map_files:direct_zkir_sidecar_files.raw_artifact_map_files
      ()
    |> Midnight_ir.pp_json)
  in
  let direct_zkir_rendered_artifacts_with_comparison comparison =
    {
      plan = direct_zkir_plan;
      boundary = direct_zkir_boundary;
      draft = direct_zkir_draft;
      wire_program = direct_zkir_wire_program;
      encoder_input = direct_zkir_encoder_input;
      official_emitter = direct_zkir_official_emitter;
      official_emitter_map = direct_zkir_official_emitter_map;
      official_text = direct_zkir_official_text;
      raw_preview = direct_zkir_raw_preview;
      raw_encoder = direct_zkir_raw_encoder;
      raw_text = direct_zkir_raw_text;
      raw_artifact = direct_zkir_raw_artifact;
      comparison;
    }
  in
  let midnight_abi_sidecar_json = midnight_abi_json ~backend_mode ir in
  let official_text_for_validation = direct_zkir_official_text_json in
  let official_serializer_contract_for_validation =
    field_or_null "officialSerializerContract" official_text_for_validation
  in
  let serializer_pin_verified_for_validation =
    bool_field_or_default "serializerPinVerifiedOfficial" ~default:false
      official_text_for_validation
  in
  let serializer_tool_contract_pinned_for_validation =
    bool_field_or_default "officialSerializerToolContractPinned"
      ~default:false official_serializer_contract_for_validation
  in
  let grammar_pinned_for_validation =
    bool_field_or_default "officialGrammarPinned" ~default:false
      official_text_for_validation
  in
  let serializer_contract_pinned_for_validation =
    serializer_tool_contract_pinned_for_validation
    || grammar_pinned_for_validation
  in
  let planned_serializer_circuits_for_validation =
    string_list_field "officialTextCandidateCircuits"
      official_text_for_validation
  in
  let serializer_candidate_input_report =
    official_serializer_candidate_input_report_json
      ~requested_official:(backend_mode = Official_direct_zkir)
      ~backend_mode ~expected_contract:ir.Midnight_ir.contract_name
      ~serializer_pin_verified:serializer_pin_verified_for_validation
      ~serializer_contract_pinned:serializer_contract_pinned_for_validation
      ~planned_circuits:planned_serializer_circuits_for_validation
      ~midnight_abi:midnight_abi_sidecar_json official_text_for_validation
  in
  let official_serializer_external_validation =
    time Serializer_validation (fun () ->
      official_serializer_external_validation_json
      ~requested_official:(backend_mode = Official_direct_zkir)
      ~output_dir ~official_serializer_tool_config
      ~candidate_input_report:serializer_candidate_input_report
      official_text_for_validation)
  in
  let official_serializer_promotion =
    time Serializer_promotion (fun () ->
      official_serializer_promote_validated_ir_source
      ~requested_official:(backend_mode = Official_direct_zkir)
      ~output_dir
      ~external_validation:official_serializer_external_validation
      official_text_for_validation)
  in
  let official_proof_tool_lifecycle =
    time Proof_lifecycle (fun () ->
      if
      Option.is_some official_proof_tool_config.fake_lifecycle
      || not official_serializer_promotion.promotion_succeeded
    then None
    else
      Some
        (official_external_proof_tool_lifecycle
           ~requested_official:(backend_mode = Official_direct_zkir)
           ~output_dir ~official_proof_tool_config
           ~official_serializer_promotion
           ~proof_circuits official_text_for_validation))
  in
  let official_proof_runner_preflight_config =
    { official_proof_runner_config with runner_replay_input_path = None }
  in
  let official_proof_runner_preflight_contract =
    time Proof_preflight (fun () ->
      official_proof_runner_contract_result
      ~requested_official:(backend_mode = Official_direct_zkir)
      ~output_dir
      ~official_proof_runner_config:official_proof_runner_preflight_config
      ~official_proof_tool_lifecycle
      ~midnight_abi:midnight_abi_sidecar_json
      ~ledger_v9:effective_ledger_v9
      ())
  in
  let replay_input_requested =
    Option.is_some official_proof_runner_config.runner_replay_input_path
  in
  (if replay_input_requested then
     let provisional_proof_artifact_index_text =
       time Proof_index_provisional (fun () ->
       proof_artifact_index ~ir ~output_dir ~toolchain ~backend_mode
         ~official_proof_tool_config ~official_serializer_tool_config
         ~official_serializer_pin ~official_serializer_external_validation
         ~official_serializer_promotion ~official_proof_tool_lifecycle
         ~official_proof_runner_contract:
           official_proof_runner_preflight_contract
         ~official_direct_success:false
         ~direct_zkir_rendered_artifacts:
           (direct_zkir_rendered_artifacts_with_comparison
              (render_direct_zkir_comparison toolchain))
         ~direct_zkir_sidecar_files)
     in
     write_file proof_artifacts_file provisional_proof_artifact_index_text
   else ());
  let official_proof_runner_contract =
    time Proof_replay (fun () ->
      if replay_input_requested then
      official_proof_runner_contract_result
        ~proof_artifacts_file
        ?preflight_version_probe_result:
          official_proof_runner_preflight_contract
            .proof_runner_version_probe_result
        ~requested_official:(backend_mode = Official_direct_zkir)
        ~output_dir
        ~official_proof_runner_config
        ~official_proof_tool_lifecycle
        ~midnight_abi:midnight_abi_sidecar_json
        ~ledger_v9:effective_ledger_v9
        ()
    else official_proof_runner_preflight_contract)
  in
  let official_proof_runner_digest_binding_status =
    time Digest_binding (fun () ->
      official_proof_runner_digest_binding ~output_dir
      official_proof_runner_contract.proof_runner_json)
  in
  let official_direct_success =
    let proof_tool_succeeded =
      match official_proof_tool_lifecycle with
      | Some result -> result.proof_lifecycle_succeeded
      | None -> false
    in
    backend_mode = Official_direct_zkir
    && official_serializer_promotion.promotion_succeeded
    && proof_tool_succeeded
    && official_proof_runner_contract.proof_runner_succeeded
    && official_proof_runner_contract.proof_runner_failures = []
    && String.equal official_proof_runner_contract.proof_runner_status
         "proof-runner-prove-and-verify-succeeded-verified"
    && official_proof_runner_digest_binding_status.proof_runner_digest_complete
  in
  let final_ir = if official_direct_success then base_ir else ir in
  let final_toolchain =
    if official_direct_success then official_direct_success_toolchain_report
    else toolchain
  in
  (* Lane X item 4: keep official-direct-zkir fail-closed. The mode itself is
     selectable now, so a requested-but-untrusted compile must still report
     an error; the availability diagnostic above is Info-only. *)
  let gate_failure_diagnostics =
    if backend_mode = Official_direct_zkir && not official_direct_success then
      [ official_direct_gate_failure_diagnostic ]
    else []
  in
  let diagnostics =
    final_ir.diagnostics @ gate_failure_diagnostics
    @
    match final_toolchain.diagnostic with
    | None -> []
    | Some d -> [ d ]
  in
  time Final_writes (fun () ->
  write_file ir_file (Midnight_ir.pp_json (Midnight_ir.to_yojson final_ir));
  write_file diagnostics_file
    (diagnostics_json ~contract_name:final_ir.Midnight_ir.contract_name
       ~backend_mode diagnostics);
  (* DEF-E-30: the replay envelope labels its ("backendMode", <mode>) and the
     replay validator only accepts "official-direct-zkir", so emitting the
     file in non-official modes produced an artifact `cabol replay` always
     refused. It is written only when the mode can yield a replay-valid
     bundle. The machine summary stays embedded in the manifest and proof
     index in every mode (their artifact-status entries report present:false
     here); a stale bundle from an earlier official-mode compile into the
     same directory is removed so replay never validates leftover content. *)
  (if backend_mode = Official_direct_zkir then
     let official_proof_runner_replay_artifact_text =
       official_proof_runner_replay_artifact
         ~contract_name:ir.Midnight_ir.contract_name ~backend_mode
         ~output_dir ~official_direct_success official_proof_runner_contract
     in
     write_file proof_runner_replay_artifact_file
       official_proof_runner_replay_artifact_text
   else remove_file_if_exists proof_runner_replay_artifact_file));
  let direct_zkir_comparison =
    render_direct_zkir_comparison final_toolchain
  in
  time Comparison_write (fun () ->
    write_file direct_zkir_comparison_file direct_zkir_comparison);
  let direct_zkir_rendered_artifacts =
    direct_zkir_rendered_artifacts_with_comparison direct_zkir_comparison
  in
  let artifact_manifest =
    time Manifest (fun () ->
      artifact_manifest ~ir:final_ir ~output_dir ~toolchain:final_toolchain
      ~backend_mode
      ~official_proof_tool_config ~official_serializer_tool_config
      ~official_serializer_external_validation ~official_serializer_promotion
      ~official_proof_tool_lifecycle ~official_proof_runner_contract
      ~official_direct_success
      ~direct_zkir_rendered_artifacts ~direct_zkir_sidecar_files diagnostics)
  in
  let proof_artifact_index_text =
    time Proof_index (fun () ->
      proof_artifact_index ~ir:final_ir ~output_dir ~toolchain:final_toolchain
      ~backend_mode
      ~official_proof_tool_config ~official_serializer_tool_config
      ~official_serializer_pin ~official_serializer_external_validation
      ~official_serializer_promotion ~official_proof_tool_lifecycle
      ~official_proof_runner_contract
      ~official_direct_success
      ~direct_zkir_rendered_artifacts ~direct_zkir_sidecar_files)
  in
  time Manifest_writes (fun () ->
  write_file proof_artifacts_file proof_artifact_index_text;
  write_file manifest_file artifact_manifest);
  (* Lane X item 3: midnight-js consumable package (contract/index.js +
     zkir/ + keys/ + compiler/contract-info.json). Availability reflects
     what this compile actually produced; missing sources yield
     available:false rows, never a crash. *)
  time Package_prepare (fun () ->
   let promoted_set = official_serializer_promotion.promotion_promoted_paths in
   let generated_set, trusted_set =
     match official_proof_tool_lifecycle with
     | None -> ([], [])
     | Some lifecycle ->
         ( lifecycle.proof_lifecycle_generated_paths,
           lifecycle.proof_lifecycle_trusted_paths )
   in
   (* Same circuit universe the promotion/lifecycle stages operate on:
      promoted candidates plus ledger proof circuits. *)
   let package_circuit_names =
     official_direct_artifact_circuits ~proof_circuits
       official_text_for_validation
   in
   (* Lane A (compactc parity): per-circuit pure/proof flags from the
      same proof-surface root the manifest uses (boundary rows fall
      back to this classification). Unknown names fail closed:
      neither pure nor provable. *)
   let package_ledger_names =
     names_for_storage Midnight_ir.Ledger final_ir
   in
   let package_circuit_surface circuit_name =
     match
       List.find_opt
         (fun (circuit : Midnight_ir.circuit) ->
           String.equal circuit.compact_name circuit_name)
         final_ir.Midnight_ir.circuits
     with
     | None -> "impure-witness-runtime"
     | Some circuit ->
         let io = proof_io_of_body package_ledger_names circuit.body in
         let proof_required =
           List.exists (String.equal circuit_name) proof_circuits
         in
         Direct_zkir_boundary.proof_surface ~proof_required
           ~witness_callbacks:io.witness_callbacks
   in
   let package_circuits =
     package_circuit_names
     |> List.map (fun circuit ->
            let bzkir_rel = official_direct_artifact_path circuit "bzkir" in
            let prover_rel = official_direct_artifact_path circuit "prover" in
            let verifier_rel =
              official_direct_artifact_path circuit "verifier"
            in
            let member path set =
              List.exists (fun entry -> String.equal entry path) set
            in
            let surface = package_circuit_surface circuit in
            {
              Midnight_js_package.circuit = circuit;
              bzkir_source =
                (if member bzkir_rel promoted_set then Some bzkir_rel
                 else None);
              prover_source =
                (if member prover_rel generated_set then Some prover_rel
                 else None);
              verifier_source =
                (if member verifier_rel generated_set then Some verifier_rel
                 else None);
              trusted =
                member bzkir_rel trusted_set
                && member prover_rel trusted_set
                && member verifier_rel trusted_set;
              pure = String.equal surface "pure-runtime";
              proof = String.equal surface "provable-zkir";
            })
   in
   Midnight_js_package.emit_package ~output_dir
     ~contract_name:final_ir.Midnight_ir.contract_name
     ~backend_mode:(backend_mode_name backend_mode)
     ~ir_minor:effective_ir_minor
     ~ir_major:effective_ir_major
     ~exec_ir_text:(time Exec_ir (fun () -> Exec_ir_emit.render ir)) ~circuits:package_circuits);
  { ir = final_ir; compact_source; diagnostics; artifact_manifest; output_dir })

let compile_to_directory ?(invoke_toolchain = true)
    ?(backend_mode = default_backend_mode) ?compact_tool ?compactc_tool
    ?managed_reference_root
    ?(official_proof_tool_config = official_proof_tool_config_from_env ())
    ?(official_proof_runner_config = official_proof_runner_config_from_env ())
    ?(official_serializer_tool_config = official_serializer_tool_config_from_env ())
    ?official_serializer_pin ?ir_minor ?ir_major ?ledger_v9
    ~output_dir program =
  let timings = Phase_timings.from_env () in
  let time phase body = Phase_timings.with_phase timings phase body in
  time Compile (fun () ->
  let frontend_diagnostics =
    time Frontend_validation (fun () -> frontend_validation_diagnostics program)
  in
  let lowered_ir = time Lower (fun () -> Midnight_ir.lower_program program) in
  let base_ir =
    { lowered_ir with
      diagnostics = frontend_diagnostics @ lowered_ir.diagnostics
    }
  in
  compile_ir_to_directory ~invoke_toolchain ~backend_mode ?compact_tool
    ?compactc_tool ?managed_reference_root ~official_proof_tool_config
    ~official_proof_runner_config ~official_serializer_tool_config
    ?official_serializer_pin ?ir_minor ?ir_major ?ledger_v9
    ~output_dir base_ir)

let has_errors result =
  diagnostics_have_errors result.diagnostics
