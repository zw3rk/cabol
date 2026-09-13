(** Exact compatibility interface for the installed Midnight module.

    This preserves the complete former inferred surface. *)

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
    Compact_managed_zkir
  | Experimental_direct_handoff
  | Official_direct_zkir
val midnight_abi_version : string
val midnight_abi_schema_version : int
val midnight_abi_artifact_name : string
val official_proof_runner_replay_artifact_name : string
val official_proof_tool_env_var : string
val official_proof_tool_version_arg_env_var : string
val official_proof_tool_default_version_arg : string
val official_proof_tool_contract_pin_env_var : string
val official_proof_runner_env_var : string
val official_proof_runner_version_arg_env_var : string
val official_proof_runner_default_version_arg : string
val official_proof_runner_replay_input_env_var : string
val official_proof_runner_contract_verified_env_var : string
val official_proof_runner_contract_pin_env_var : string
val official_proof_runner_contract_name_env_var : string
val official_proof_runner_contract_version_env_var : string
val official_proof_runner_contract_authority_env_var : string
val official_serializer_tool_env_var : string
val official_serializer_tool_version_arg_env_var : string
val official_serializer_tool_default_version_arg : string
val backend_mode_name : backend_mode -> string
val direct_backend_mode_name : string
val default_backend_mode : backend_mode
val supported_backend_modes : backend_mode list
val unavailable_backend_modes : backend_mode list
val backend_mode_status : backend_mode -> string
val effective_backend_mode : backend_mode -> backend_mode option
val backend_mode_status_for_compile :
  official_direct_success:bool -> backend_mode -> string
val effective_backend_mode_for_compile :
  official_direct_success:bool -> backend_mode -> backend_mode option
val supported_backend_modes_for_compile :
  official_direct_success:bool -> backend_mode list
val unavailable_backend_modes_for_compile :
  official_direct_success:bool -> backend_mode list
val official_direct_available_for_compile :
  backend_mode:backend_mode -> official_direct_success:bool -> bool
type generated_artifacts = {
  compiler_files : string list;
  contract_files : string list;
  direct_zkir_files : string list;
  keys_files : string list;
  zkir_files : string list;
}
val ensure_dir : string -> unit
val write_file : string -> string -> unit
val command_exists : string -> bool
val normalized_command_opt : string option -> string option
val configured_command : string -> string option
val configured_bool : string -> bool
val env_is_set : string -> bool
val option_string_json : 'a option -> [> `Null | `String of 'a ]
val option_int_json : 'a option -> [> `Int of 'a | `Null ]
val option_bool_json : 'a option -> [> `Bool of 'a | `Null ]
val directory_exists : string -> bool
val relative_path : root:string -> string -> string
val files_under : root:string -> string -> string list
val generated_artifacts : string -> generated_artifacts
val string_list_json : 'a list -> [> `List of [> `String of 'a ] list ]
val backend_mode_list_json :
  backend_mode list -> [> `List of [> `String of string ] list ]
val backend_mode_opt_json :
  backend_mode option -> [> `Null | `String of string ]
val official_external_contract_decision_json :
  [> `Assoc of
       (string *
        [> `Assoc of (string * [> `String of string ]) list
         | `Int of int
         | `List of
             [> `Assoc of
                  (string *
                   [> `List of [> `String of string ] list
                    | `String of string ])
                  list
              | `String of string ]
             list
         | `String of string ])
       list ]
val official_direct_generation_decision_json :
  [> `Assoc of
       (string *
        [> `Assoc of
             (string *
              [> `Assoc of (string * [> `String of string ]) list
               | `Int of int
               | `List of
                   [> `Assoc of
                        (string *
                         [> `List of [> `String of string ] list
                          | `String of string ])
                        list
                    | `String of string ]
                   list
               | `String of string ])
             list
         | `Int of int
         | `List of [> `String of string ] list
         | `String of string ])
       list ]
val backend_mode_policy_json :
  ?official_direct_success:bool ->
  backend_mode ->
  [> `Assoc of
       (string *
        [> `Assoc of
             (string *
              [> `Assoc of
                   (string *
                    [> `Assoc of (string * [> `String of string ]) list
                     | `Int of int
                     | `List of
                         [> `Assoc of
                              (string *
                               [> `List of [> `String of string ] list
                                | `String of string ])
                              list
                          | `String of string ]
                         list
                     | `String of string ])
                   list
               | `Int of int
               | `List of [> `String of string ] list
               | `String of string ])
             list
         | `Bool of bool
         | `Int of int
         | `List of [> `String of string ] list
         | `Null
         | `String of string ])
       list ]
val bytes_length_of_compact_type : string -> int option
val exact_byte_length_json : string -> [> `Int of int | `Null ]
val compact_type_starts_with : string -> string -> bool
val uint_bits_of_compact_type : string -> int option
val repeat_int : int -> 'a -> 'a list
val proof_field_byte_widths_for_bytes : int -> int list option
val proof_field_byte_widths_for_compact_type : String.t -> int list option
val proof_field_byte_widths_json :
  String.t -> [> `List of [> `Int of int ] list | `Null ]
(* M49: bounded shell runner for user-configured official tools. Exposed
   so the timeout law is testable; production call sites are the
   validator/compact/compactc/version-probe invocations. *)
val run_shell_command_bounded :
  ?timeout_seconds:int ->
  ?stdout_path:string ->
  ?stderr_path:string ->
  string ->
  int * string * string

val sha256_hex : string -> string
val semantic_value_digest_algorithm : string
val semantic_value_digest : string -> string
val vector_element_type : string -> string option
val boundary_kind : String.t -> string
val byte_length_policy_json :
  Cabol_common.Ast.usage option -> string -> [> `Null | `String of string ]
val minimum_integer_json : string -> [> `Int of int | `Null ]
val field_payload_required_json : String.t -> [> `Bool of bool ]
val abi_boundary_fields :
  ?usage:Cabol_common.Ast.usage ->
  String.t ->
  (string * [> `Bool of bool | `Int of int | `Null | `String of string ])
  list
val compact_type_of_map_type : Cabol_common.Ast.map_type -> string
val usage_of_map_type :
  Cabol_common.Ast.map_type -> Cabol_common.Ast.usage option
val map_component_boundary_json :
  Cabol_common.Ast.map_type ->
  [> `Assoc of
       (string * [> `Bool of bool | `Int of int | `Null | `String of string ])
       list ]
val map_boundary_json :
  Cabol_common.Ast.map_decl ->
  [> `Assoc of
       (string *
        [> `Assoc of
             (string *
              [> `Bool of bool | `Int of int | `Null | `String of string ])
             list ])
       list ]
val generated_artifacts_to_yojson :
  generated_artifacts ->
  [> `Assoc of (string * [> `List of [> `String of string ] list ]) list ]
val has_artifact : String.t list -> String.t -> bool
val artifact_is_nonempty : output_dir:string -> string -> bool
val artifact_size : output_dir:string -> string -> int option
val artifact_digest : output_dir:string -> string -> string option
val file_sha256_digest : string -> string option
val artifact_sha256_digest : output_dir:string -> string -> string option
val artifact_status_json :
  output_dir:string ->
  string ->
  [> `Assoc of
       (string * [> `Bool of bool | `Int of int | `Null | `String of string ])
       list ]
val artifact_sha256_status_json :
  output_dir:string ->
  string ->
  [> `Assoc of
       (string * [> `Bool of bool | `Int of int | `Null | `String of string ])
       list ]
val artifact_status_with_expected_json :
  output_dir:string ->
  content:string ->
  string ->
  [> `Assoc of
       (string * [> `Bool of bool | `Int of int | `Null | `String of string ])
       list ]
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
val direct_zkir_artifact_expected_contents :
  direct_zkir_rendered_artifacts -> (string * string) list
val direct_zkir_artifact_statuses_json :
  output_dir:string ->
  (string * string) list ->
  [> `List of
       [> `Assoc of
            (string *
             [> `Bool of bool | `Int of int | `Null | `String of string ])
            list ]
       list ]
val assoc : 'a -> [> `Assoc of ('a * 'b) list ] -> 'b option
val assoc_string :
  'a -> [> `Assoc of ('a * [> `String of 'b ]) list ] -> 'b option
val assoc_bool : 'a -> [> `Assoc of ('a * [> `Bool of bool ]) list ] -> bool
val assoc_int : 'a -> [> `Assoc of ('a * [> `Int of int ]) list ] -> int
val assoc_list :
  'a -> [> `Assoc of ('a * [> `List of 'b list ]) list ] -> 'b list
val parse_artifact_json : string -> Yojson.Safe.t
val direct_zkir_sidecar_files_from_json :
  encoder_input_json:[> `Assoc of
                          (string *
                           [> `List of
                                [> `Assoc of (string * Yojson.Safe.t) list ]
                                list ])
                          list ] ->
  official_text_json:[> `Assoc of
                          (string *
                           [> `List of
                                [> `Assoc of
                                     (string *
                                      [> `Assoc of
                                           (string * Yojson.Safe.t) list
                                       | `Bool of bool
                                       | `String of string ])
                                     list ]
                                list ])
                          list ] ->
  raw_preview_json:[> `Assoc of
                        (string *
                         [> `List of
                              [> `Assoc of
                                   (string *
                                    [> `Bool of bool | `String of string ])
                                   list ]
                              list
                          | `String of string ])
                        list ] ->
  raw_encoder_json:[> `Assoc of
                        (string *
                         [> `List of
                              [> `Assoc of (string * Yojson.Safe.t) list ]
                              list
                          | `String of string ])
                        list ] ->
  raw_text_json:[> `Assoc of
                     (string *
                      [> `List of
                           [> `Assoc of (string * Yojson.Safe.t) list ] list
                       | `String of string ])
                     list ] ->
  raw_artifact_json:[> `Assoc of
                         (string *
                          [> `List of
                               [> `Assoc of (string * Yojson.Safe.t) list ]
                               list
                           | `String of string ])
                         list ] ->
  direct_zkir_sidecar_files
val field_or_null : 'a -> [> `Assoc of ('a * ([> `Null ] as 'b)) list ] -> 'b
val bool_field_or_default :
  'a ->
  default:'b -> [> `Assoc of ('a * [> `Bool of 'b | `Null ]) list ] -> 'b
val nested_list_count :
  'a ->
  'b ->
  [> `Assoc of ('a * [> `Assoc of ('b * [> `List of 'c list ]) list ]) list ] ->
  int
val local_proof_return_value_present :
  [> `Assoc of
       (string *
        [> `Assoc of
             (string * [> `Assoc of (string * [> `Bool of bool ]) list ])
             list ])
       list ] ->
  bool
val project_fields :
  'a list ->
  [> `Assoc of ('a * ([> `Null ] as 'b)) list ] ->
  [> `Assoc of ('a * 'b) list ]
val count_json_rows : ('a -> bool) -> 'a list -> int
val sum_json_int :
  'a -> [> `Assoc of ('a * [> `Int of int ]) list ] list -> int
val circuit_compact_names :
  [> `Assoc of (string * [> `String of 'a ]) list ] list -> 'a list
val direct_handoff_ready :
  [> `Assoc of (string * [> `Bool of bool ]) list ] -> bool
val direct_handoff_circuit_summary :
  [> `Assoc of (string * ([> `Bool of bool | `Null ] as 'a)) list ] ->
  [> `Assoc of (string * 'a) list ]
val raw_artifact_validation_fields :
  [> `Assoc of
       (string * ([> `Assoc of (string * 'a) list | `Null ] as 'a)) list ] ->
  (string * 'a) list
val direct_zkir_handoff_manifest_summary_json :
  raw_artifact:[> `Assoc of
                    (string *
                     ([> `Assoc of (string * 'a) list
                       | `Bool of bool
                       | `Int of int
                       | `List of
                           [> `Assoc of
                                (string *
                                 [> `Bool of bool
                                  | `Int of int
                                  | `Null
                                  | `String of String.t ])
                                list
                            | `String of String.t ]
                           list
                       | `Null
                       | `String of string ]
                      as 'a))
                    list ] ->
  [> `Assoc of (string * 'a) list ] -> [> `Assoc of (string * 'a) list ]
val official_direct_comparison_gate_json :
  [> `Assoc of
       (string *
        ([> `Assoc of (string * [> `Int of int ]) list
          | `Bool of bool
          | `Int of int
          | `List of [> `String of string ] list
          | `Null
          | `String of string ]
         as 'a))
       list ] ->
  [> `Assoc of (string * 'a) list ]
val direct_zkir_comparison_manifest_summary_json :
  [> `Assoc of
       (string *
        ([> `Assoc of (string * 'a) list
          | `Bool of bool
          | `Int of int
          | `List of
              [> `Assoc of (string * [> `Null ]) list | `String of string ]
              list
          | `Null
          | `String of string ]
         as 'a))
       list ] ->
  [> `Assoc of (string * 'a) list ]
val direct_zkir_raw_preview_file_statuses_json :
  output_dir:string ->
  preview_files:(String.t * string * string) list ->
  preview_map_files:(String.t * string * string) list ->
  preview_program_files:(String.t * string * string) list ->
  [> `List of
       [> `Assoc of
            (string *
             [> `Assoc of
                  (string *
                   [> `Bool of bool | `Int of int | `Null | `String of string
                   ])
                  list
              | `Null
              | `String of String.t ])
            list ]
       list ]
val direct_zkir_raw_encoder_file_statuses_json :
  output_dir:string ->
  encoder_files:('a * string * string) list ->
  [> `List of
       [> `Assoc of
            (string *
             [> `Assoc of
                  (string *
                   [> `Bool of bool | `Int of int | `Null | `String of string
                   ])
                  list
              | `String of 'a ])
            list ]
       list ]
val direct_zkir_official_text_candidate_file_statuses_json :
  output_dir:string ->
  candidate_files:(String.t * string * string) list ->
  candidate_map_files:(String.t * string * string) list ->
  [> `List of
       [> `Assoc of
            (string *
             [> `Assoc of
                  (string *
                   [> `Bool of bool | `Int of int | `Null | `String of string
                   ])
                  list
              | `Null
              | `String of String.t ])
            list ]
       list ]
val direct_zkir_official_ir_source_candidate_file_statuses_json :
  output_dir:string ->
  candidate_files:(String.t * string * string) list ->
  candidate_map_files:(String.t * string * string) list ->
  [> `List of
       [> `Assoc of
            (string *
             [> `Assoc of
                  (string *
                   [> `Bool of bool | `Int of int | `Null | `String of string
                   ])
                  list
              | `Null
              | `String of String.t ])
            list ]
       list ]
val direct_zkir_raw_text_candidate_file_statuses_json :
  output_dir:string ->
  candidate_files:(String.t * string * string) list ->
  candidate_map_files:(String.t * string * string) list ->
  [> `List of
       [> `Assoc of
            (string *
             [> `Assoc of
                  (string *
                   [> `Bool of bool | `Int of int | `Null | `String of string
                   ])
                  list
              | `Null
              | `String of String.t ])
            list ]
       list ]
val direct_zkir_raw_artifact_file_statuses_json :
  output_dir:string ->
  raw_artifact_json:[> `Assoc of
                         (string *
                          [> `List of
                               [> `Assoc of
                                    (string *
                                     ([> `Assoc of
                                           (string *
                                            [> `Assoc of
                                                 (string * [> `Bool of bool ])
                                                 list
                                             | `Bool of bool
                                             | `Int of int
                                             | `List of 'b list
                                             | `Null
                                             | `String of string ])
                                           list
                                       | `Bool of bool
                                       | `Int of int
                                       | `List of 'c list
                                       | `Null
                                       | `String of String.t ]
                                      as 'a))
                                    list ]
                               list ])
                         list ] ->
  artifact_files:(String.t * string * string) list ->
  artifact_map_files:(String.t * string * string) list ->
  [> `List of [> `Assoc of (string * 'a) list ] list ]
val proof_artifact_status_json :
  output_dir:string ->
  string ->
  [> `Assoc of
       (string *
        [> `Assoc of
             (string *
              [> `Bool of bool | `Int of int | `Null | `String of string ])
             list
         | `String of string ])
       list ]
val proof_artifact_statuses_json :
  output_dir:string ->
  string list ->
  [> `List of
       [> `Assoc of
            (string *
             [> `Assoc of
                  (string *
                   [> `Bool of bool | `Int of int | `Null | `String of string
                   ])
                  list
              | `String of string ])
            list ]
       list ]
val compact_source_contract_json :
  [> `Assoc of (string * [> `String of string ]) list ]
val required_artifact_problem :
  output_dir:string -> String.t list -> String.t -> String.t option
val required_artifact_problems :
  output_dir:string ->
  proof_circuits:string list -> generated_artifacts -> String.t list
val normalize_metadata_name : string -> string
val metadata_tokens_of_json :
  ([< `Assoc of (string * 'a) list
    | `Bool of 'b
    | `Float of 'c
    | `Floatlit of 'd
    | `Int of 'e
    | `Intlit of 'f
    | `List of 'a list
    | `Null
    | `String of string
    | `Tuple of 'a list
    | `Variant of string * 'a option ]
   as 'a) ->
  string list
val unique_strings : 'a list -> 'a list
val duplicate_strings : 'a list -> 'a list
val contract_info_expected_names :
  Midnight_ir.t -> string list
val official_direct_artifact_circuits :
  proof_circuits:'a list ->
  [> `Assoc of (string * [> `List of [> `String of 'a ] list ]) list ] ->
  'a list
val official_direct_artifact_path : string -> string -> string
val official_direct_existing_artifacts : output_dir:string -> string list
type official_fake_tool_output_state =
    FakeMissing
  | FakeEmpty
  | FakePresent of string
  | FakeStale of string
val fake_output_state_name : official_fake_tool_output_state -> string
val official_fake_output_state_for_path :
  ('a * official_fake_tool_output_state) list ->
  'a -> official_fake_tool_output_state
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
val official_proof_tool_pin_kinds : string list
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
val official_proof_runner_pin_kinds : string list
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
val make_official_fake_tool_lifecycle :
  ?version_exit_code:int ->
  ?version_stdout:string ->
  ?compatible_version_prefix:string ->
  ?invocation_exit_code:int ->
  ?outputs:(string * official_fake_tool_output_state) list ->
  unit -> official_fake_tool_lifecycle
val make_official_fake_serializer_lifecycle :
  ?version_exit_code:int ->
  ?version_stdout:string ->
  ?compatible_version_prefix:string ->
  ?invocation_exit_code:int ->
  ?validation_exit_code:int ->
  ?outputs:(string * official_fake_tool_output_state) list ->
  unit -> official_fake_serializer_lifecycle
val make_official_proof_runner_pin :
  ?source_uri:string ->
  ?content_digest:string ->
  ?source_repository_ref:string ->
  ?binary_tool_name:string ->
  ?version_probe_command:string ->
  ?prove_and_verify_command:string ->
  ?supported_cli_subcommands:string list ->
  ?accepted_input_extensions:string list ->
  ?generated_output_extensions:string list ->
  ?verified_official:bool ->
  pin_kind:string ->
  contract_name:string ->
  contract_version:string ->
  authority:string -> unit -> official_proof_runner_pin
val official_proof_runner_pin_to_json :
  official_proof_runner_pin ->
  [> `Assoc of
       (string *
        [> `Bool of bool
         | `Int of int
         | `List of [> `String of string ] list
         | `Null
         | `String of string ])
       list ]
val bind_result :
  ('a, 'b) result -> ('a -> ('c, 'b) result) -> ('c, 'b) result
val required_json_string_field :
  string ->
  [> `Assoc of (string * [> `String of 'a ]) list ] -> ('a, string) result
val required_json_int_field :
  string ->
  [> `Assoc of (string * [> `Int of 'a ]) list ] -> ('a, string) result
val required_json_bool_field :
  string ->
  [> `Assoc of (string * [> `Bool of 'a ]) list ] -> ('a, string) result
val optional_json_string_field :
  string ->
  [> `Assoc of (string * [> `Null | `String of 'a ]) list ] ->
  ('a option, string) result
val optional_json_string_list_field :
  string ->
  [> `Assoc of (string * [> `List of [> `String of 'a ] list | `Null ]) list
  ] -> ('a list, string) result
val official_proof_runner_pin_of_json :
  [> `Assoc of
       (string *
        [> `Bool of bool
         | `Int of int
         | `List of [> `String of string ] list
         | `Null
         | `String of String.t ])
       list ] ->
  (official_proof_runner_pin, string) result
val official_proof_runner_pin_of_string :
  string -> (official_proof_runner_pin, string) result
val official_proof_runner_pin_from_file :
  string -> (official_proof_runner_pin, string) result
val official_proof_runner_pin_path_from_sources :
  ?cli_path:string -> ?env_path:string -> unit -> string option
val official_proof_runner_pin_from_env :
  unit -> official_proof_runner_pin option * string option * string option
val make_official_proof_tool_pin :
  ?source_uri:string ->
  ?content_digest:string ->
  ?source_repository_ref:string ->
  ?binary_tool_name:string ->
  ?version_probe_command:string ->
  ?compile_command:string ->
  ?supported_cli_subcommands:string list ->
  ?accepted_input_extensions:string list ->
  ?generated_output_extensions:string list ->
  ?verified_official:bool ->
  pin_kind:string ->
  contract_name:string ->
  contract_version:string ->
  authority:string -> unit -> official_proof_tool_pin
val official_proof_tool_pin_to_json :
  official_proof_tool_pin ->
  [> `Assoc of
       (string *
        [> `Bool of bool
         | `Int of int
         | `List of [> `String of string ] list
         | `Null
         | `String of string ])
       list ]
val official_proof_tool_pin_of_json :
  [> `Assoc of
       (string *
        [> `Bool of bool
         | `Int of int
         | `List of [> `String of string ] list
         | `Null
         | `String of String.t ])
       list ] ->
  (official_proof_tool_pin, string) result
val official_proof_tool_pin_of_string :
  string -> (official_proof_tool_pin, string) result
val official_proof_tool_pin_from_file :
  string -> (official_proof_tool_pin, string) result
val official_proof_tool_pin_path_from_sources :
  ?cli_path:string -> ?env_path:string -> unit -> string option
val official_proof_tool_pin_from_env :
  unit -> official_proof_tool_pin option * string option * string option
val make_official_proof_tool_config :
  ?command:string ->
  ?version_arg:string ->
  ?fake_lifecycle:official_fake_tool_lifecycle ->
  ?contract_pin:official_proof_tool_pin ->
  ?contract_pin_source:string ->
  ?contract_pin_error:string -> unit -> official_proof_tool_config
val make_official_proof_runner_config :
  ?command:string ->
  ?version_arg:string ->
  ?replay_input_path:string ->
  ?contract_verified:bool ->
  ?contract_name:string ->
  ?contract_version:string ->
  ?contract_authority:string ->
  ?contract_pin:official_proof_runner_pin ->
  ?contract_pin_source:string ->
  ?contract_pin_error:string -> unit -> official_proof_runner_config
val make_official_serializer_tool_config :
  ?command:string ->
  ?version_arg:string ->
  ?fake_lifecycle:official_fake_serializer_lifecycle ->
  unit -> official_serializer_tool_config
val official_proof_tool_config_from_env : unit -> official_proof_tool_config
val official_proof_runner_config_from_env :
  unit -> official_proof_runner_config
val official_serializer_tool_config_from_env :
  unit -> official_serializer_tool_config
val string_list_field :
  'a ->
  [> `Assoc of ('a * [> `List of [> `String of 'b ] list ]) list ] -> 'b list
val string_has_prefix : prefix:string -> string -> bool
val string_is_nonempty : string -> bool
val string_contains : needle:string -> string -> bool
val command_first_token : string -> string option
val command_names_binary : binary_tool_name:String.t -> string -> bool
val string_list_contains : String.t -> String.t list -> bool
val official_source_uri : string -> bool
val is_proof_tool_command_or_library_pin_kind : string -> bool
val is_proof_runner_command_or_library_pin_kind : string -> bool
val require_selected_optional :
  'a list ref ->
  ?missing:'a -> mismatch:'a -> expected:String.t -> String.t option -> unit
val official_proof_tool_pin_failures : official_proof_tool_pin -> string list
val official_proof_tool_pin_validation_json :
  ?load_error:string ->
  official_proof_tool_pin option ->
  bool * bool * string * string list *
  [> `Assoc of
       (string *
        [> `Assoc of
             (string *
              [> `Bool of bool
               | `Int of int
               | `List of [> `String of string ] list
               | `Null
               | `String of string ])
             list
         | `Bool of bool
         | `Int of int
         | `List of [> `String of string ] list
         | `Null
         | `String of string ])
       list ]
val official_proof_runner_pin_failures :
  official_proof_runner_pin -> string list
val official_proof_runner_pin_validation_json :
  ?load_error:string ->
  official_proof_runner_pin option ->
  bool * bool * string * string list *
  [> `Assoc of
       (string *
        [> `Assoc of
             (string *
              [> `Bool of bool
               | `Int of int
               | `List of [> `String of string ] list
               | `Null
               | `String of string ])
             list
         | `Bool of bool
         | `Int of int
         | `List of [> `String of string ] list
         | `Null
         | `String of string ])
       list ]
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
val official_serializer_artifact_specs : string -> (string * string) list
val official_text_candidate_path : string -> string
val official_text_candidate_map_path : string -> string
val official_ir_source_candidate_path : string -> string
val official_ir_source_candidate_map_path : string -> string
val fake_serializer_artifact_status_json :
  path:string ->
  artifact_kind:string ->
  official_fake_tool_output_state ->
  string option *
  [> `Assoc of
       (string * [> `Bool of bool | `Int of int | `Null | `String of string ])
       list ]
type official_serializer_candidate_input_report = {
  candidate_inputs_ready : bool;
  candidate_input_status : string;
  candidate_input_failures : string list;
  candidate_input_json : Yojson.Safe.t;
}
val json_string_opt :
  'a -> [> `Assoc of ('a * [> `Null | `String of 'b ]) list ] -> 'b option
val json_int_opt :
  'a -> [> `Assoc of ('a * [> `Int of 'b | `Null ]) list ] -> 'b option
val json_bool_opt :
  'a -> [> `Assoc of ('a * [> `Bool of 'b | `Null ]) list ] -> 'b option
val json_string_equals :
  'a ->
  String.t ->
  [> `Assoc of ('a * [> `Null | `String of String.t ]) list ] -> bool
val json_bool_equals :
  'a -> bool -> [> `Assoc of ('a * [> `Bool of bool | `Null ]) list ] -> bool
val json_is_present : 'a -> [> `Assoc of ('a * [> `Null ]) list ] -> bool
val json_list_present :
  'a -> [> `Assoc of ('a * [> `List of 'b | `Null ]) list ] -> bool
val json_empty_list :
  'a -> [> `Assoc of ('a * [> `List of 'b list | `Null ]) list ] -> bool
val failure_list_from_checks : (bool * 'a) list -> 'a list
val candidate_text_line_count : string -> int
val official_candidate_text_digest : string -> string
val consecutive_line_numbers : int -> int list -> bool
val official_serializer_candidate_input_report_json :
  requested_official:bool ->
  backend_mode:backend_mode ->
  expected_contract:String.t ->
  serializer_pin_verified:bool ->
  serializer_contract_pinned:bool ->
  planned_circuits:String.t list ->
  midnight_abi:[> `Assoc of (string * Yojson.Safe.t) list ] ->
  [> `Assoc of
       (string *
        [> `Bool of bool
         | `List of
             [> `Assoc of (string * Yojson.Safe.t) list | `String of String.t
             ] list
         | `Null
         | `String of String.t ])
       list ] ->
  official_serializer_candidate_input_report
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
val official_fake_serializer_lifecycle_json :
  requested_official:bool ->
  candidate_input_report:official_serializer_candidate_input_report ->
  circuits:string list ->
  official_fake_serializer_lifecycle ->
  official_fake_serializer_lifecycle_result
val official_fake_serializer_lifecycle_disabled_json :
  [> `Assoc of
       (string *
        [> `Bool of bool | `Int of int | `List of 'a list | `String of string
        ])
       list ]
val read_file_if_exists : string -> string
val remove_file_if_exists : string -> unit
val run_captured_shell_command : string -> captured_command_result
val captured_command_status : captured_command_result -> string
val captured_command_json :
  captured_command_result ->
  [> `Assoc of (string * [> `Int of int | `String of string ]) list ]
val redacted_command_output_json :
  string ->
  string ->
  [> `Assoc of
       (string * [> `Bool of bool | `Int of int | `String of string ]) list ]
val redact_command_output_fields_json :
  ([> `Assoc of (string * 'a) list
    | `Bool of bool
    | `Int of int
    | `List of 'a list
    | `String of string ]
   as 'a) ->
  'a
val official_serializer_validation_command :
  tool_command:string -> candidate_path:string -> string
val write_file_atomically : string -> string -> unit
val copy_file_atomically : source:string -> destination:string -> string
val official_serializer_external_validation_json :
  requested_official:bool ->
  output_dir:string ->
  official_serializer_tool_config:official_serializer_tool_config ->
  candidate_input_report:official_serializer_candidate_input_report ->
  [> `Assoc of
       (string *
        [> `Assoc of
             (string *
              [> `Assoc of
                   (string *
                    [> `Assoc of
                         (string * [> `Null | `String of string ]) list
                     | `Null ])
                   list
               | `Null ])
             list
         | `List of [> `String of string ] list
         | `Null ])
       list ] ->
  [> `Assoc of
       (string *
        [> `Assoc of (string * [> `Int of int | `String of string ]) list
         | `Bool of bool
         | `Int of int
         | `List of
             [> `Assoc of
                  (string * [> `Int of int | `String of string ]) list
              | `String of string ]
             list
         | `Null
         | `String of string ])
       list ]
type official_serializer_promotion_result = {
  promotion_status : string;
  promotion_invoked : bool;
  promotion_succeeded : bool;
  promotion_promoted_paths : string list;
  promotion_failures : string list;
  promotion_json : Yojson.Safe.t;
}
val official_serializer_no_promotion :
  string ->
  string list ->
  string ->
  requested_official:bool ->
  external_validation:[> `Assoc of (string * Yojson.Safe.t) list ] ->
  [> `Assoc of (string * [> `List of [> `String of string ] list ]) list ] ->
  official_serializer_promotion_result
val official_serializer_promote_validated_ir_source :
  requested_official:bool ->
  output_dir:string ->
  external_validation:[> `Assoc of (string * Yojson.Safe.t) list ] ->
  [> `Assoc of (string * [> `List of [> `String of string ] list ]) list ] ->
  official_serializer_promotion_result
val official_serializer_tool_contract_json :
  ?official_proof_tool_lifecycle:official_proof_tool_lifecycle_result ->
  requested_official:bool ->
  backend_mode:backend_mode ->
  expected_contract:String.t ->
  output_dir:string ->
  official_serializer_tool_config:official_serializer_tool_config ->
  midnight_abi:[> `Assoc of (string * Yojson.Safe.t) list ] ->
  external_validation:Yojson.Safe.t ->
  promotion:official_serializer_promotion_result ->
  [> `Assoc of (string * Yojson.Safe.t) list ] ->
  [> `Assoc of (string * Yojson.Safe.t) list ]
val official_direct_proof_tool_contract_json :
  ?official_proof_tool_lifecycle:official_proof_tool_lifecycle_result ->
  requested_official:bool ->
  official_serializer_ready:bool ->
  official_proof_tool_config:official_proof_tool_config ->
  [> `Assoc of (string * Yojson.Safe.t) list ] ->
  official_proof_tool_contract
val official_direct_artifact_status_json :
  output_dir:string ->
  artifact_kind:string ->
  failure_phase:string option ->
  generation_status:string ->
  trusted_for_current_compile:bool ->
  string ->
  [> `Assoc of
       (string * [> `Bool of bool | `Int of int | `Null | `String of string ])
       list ]
val official_direct_circuit_proof_artifacts_json :
  output_dir:string ->
  failure_phase:string option ->
  generation_status:string ->
  promoted_paths:String.t list ->
  generated_paths:String.t list ->
  trusted_paths:String.t list ->
  promotion_succeeded:bool ->
  string ->
  [> `Assoc of
       (string *
        [> `Assoc of
             (string *
              [> `Bool of bool | `Int of int | `Null | `String of string ])
             list
         | `String of string ])
       list ]
val official_delegated_artifact_specs : string -> (string * string) list
val fake_artifact_status_json :
  path:string ->
  artifact_kind:string ->
  official_fake_tool_output_state ->
  string option *
  [> `Assoc of
       (string * [> `Bool of bool | `Int of int | `Null | `String of string ])
       list ]
type official_fake_tool_lifecycle_result = {
  fake_status : string;
  fake_version_probe_status : string;
  fake_invocation_status : string;
  fake_artifact_validation_status : string;
  fake_tool_version : string option;
  fake_failures : string list;
  fake_json : Yojson.Safe.t;
}
val official_fake_tool_lifecycle_json :
  requested_official:bool ->
  official_serializer_ready:bool ->
  circuits:string list ->
  official_fake_tool_lifecycle -> official_fake_tool_lifecycle_result
val official_fake_tool_lifecycle_disabled_json :
  [> `Assoc of
       (string *
        [> `Bool of bool | `Int of int | `List of 'a list | `String of string
        ])
       list ]
val official_proof_tool_default_compile_command : string
val official_proof_tool_compile_command :
  template:string ->
  tool_command:string ->
  text_zkir:string -> prover_key:string -> verifier_key:string -> string
val json_append : 'a list -> ([> `Assoc of 'a list ] as 'b) -> 'b
val official_external_artifact_check_json :
  output_dir:string ->
  artifact_kind:string ->
  generation_status:string ->
  trusted_for_current_compile:bool ->
  failure_phase:string option ->
  string ->
  [> `Assoc of
       (string * [> `Bool of bool | `Int of int | `Null | `String of string ])
       list ]
val official_external_proof_tool_lifecycle :
  ?compatible_version_prefix:string ->
  requested_official:bool ->
  output_dir:string ->
  official_proof_tool_config:official_proof_tool_config ->
  official_serializer_promotion:official_serializer_promotion_result ->
  proof_circuits:String.t list ->
  [> `Assoc of
       (string *
        [> `Assoc of (string * [> `Bool of bool | `Null ]) list
         | `List of [> `String of String.t ] list
         | `Null ])
       list ] ->
  official_proof_tool_lifecycle_result
val official_external_proof_tool_lifecycle_disabled_json :
  [> `Assoc of
       (string *
        [> `Bool of bool | `Int of int | `List of 'a list | `String of string
        ])
       list ]
val official_direct_proof_artifacts_json :
  ?official_proof_tool_lifecycle:official_proof_tool_lifecycle_result ->
  ?official_proof_runner_status:string ->
  ?official_proof_runner_ready_for_replay:bool ->
  ?official_proof_runner_failures:String.t list ->
  output_dir:string ->
  backend_mode:backend_mode ->
  ?official_direct_success:bool ->
  official_proof_tool_config:official_proof_tool_config ->
  official_serializer_promotion:official_serializer_promotion_result ->
  proof_circuits:string list ->
  [> `Assoc of (string * Yojson.Safe.t) list ] ->
  [> `Assoc of (string * Yojson.Safe.t) list ]
type artifact_staleness_family_summary = {
  family_json : Yojson.Safe.t;
  confirmed_stale_paths : string list;
  potentially_stale_paths : string list;
}
val artifact_status_present :
  [> `Assoc of (string * [> `Bool of bool ]) list ] -> bool
val artifact_status_matches_expected :
  [> `Assoc of (string * [> `Bool of 'a ]) list ] -> 'a option
val artifact_staleness_summary_json :
  output_dir:string ->
  backend_mode:backend_mode ->
  toolchain:toolchain_report ->
  proof_circuits:string list ->
  direct_zkir_expected_contents:(string * string) list ->
  direct_zkir_sidecar_files:direct_zkir_sidecar_files ->
  official_direct_proof_artifacts:[> `Assoc of (string * Yojson.Safe.t) list
                                  ] ->
  [> `Assoc of (string * Yojson.Safe.t) list ]
val proof_file_discovery_json :
  output_dir:string ->
  backend_mode:backend_mode ->
  proof_circuits:string list ->
  official_direct_proof_artifacts:[> `Assoc of
                                       (string *
                                        ([> `Assoc of (string * 'a) list
                                          | `List of
                                              [> `Assoc of
                                                   (string *
                                                    ([> `Assoc of
                                                          (string * 'b) list
                                                      | `Bool of bool
                                                      | `Int of int
                                                      | `List of
                                                          [> `Assoc of
                                                               (string * 'b)
                                                               list ]
                                                          list
                                                      | `Null
                                                      | `String of string ]
                                                     as 'b))
                                                   list
                                               | `String of string ]
                                              list
                                          | `Null
                                          | `String of string ]
                                         as 'a))
                                       list ] ->
  [> `Assoc of
       (string *
        [> `Assoc of (string * 'a) list
         | `Bool of bool
         | `Int of int
         | `List of [> `String of string ] list
         | `String of string ])
       list ]
val required_json_count :
  [> `Assoc of (string * [> `Bool of bool ]) list ] list -> int
val map_lookup_evidence_selected_key_compact :
  [> `Assoc of
       (string * [> `Assoc of (string * [> `String of 'a ]) list | `Null ])
       list ] ->
  'a option
val map_lookup_evidence_selected_value_boundary :
  [> `Assoc of (string * [> `Assoc of 'a | `Null ]) list ] ->
  [> `Assoc of 'a ] option
val map_lookup_boundary_semantic_fingerprint :
  [> `Assoc of
       (string *
        [> `Assoc of (string * [> `Assoc of 'a ]) list
         | `Bool of bool
         | `Int of int
         | `Null
         | `String of string ])
       list as 'a ] ->
  string
val map_lookup_boundaries_semantically_match :
  [> `Assoc of
       (string *
        [> `Assoc of (string * [> `Assoc of 'a ]) list
         | `Bool of bool
         | `Int of int
         | `Null
         | `String of string ])
       list as 'a ] ->
  [> `Assoc of
       (string *
        [> `Assoc of (string * [> `Assoc of 'b ]) list
         | `Bool of bool
         | `Int of int
         | `Null
         | `String of string ])
       list as 'b ] ->
  bool
type map_lookup_contract_expected_value =
    Expected_string of string
  | Expected_bool of bool
  | Expected_int_list of int list
val map_lookup_contract_value_matches :
  map_lookup_contract_expected_value ->
  [> `Bool of bool | `List of [> `Int of int ] list | `String of String.t ] ->
  bool
val map_lookup_contract_fields_match :
  ('a * map_lookup_contract_expected_value) list ->
  [> `Assoc of
       ('a *
        [> `Bool of bool
         | `List of [> `Int of int ] list
         | `String of String.t ])
       list ] ->
  bool
val map_lookup_contract_object :
  'a ->
  ('b * map_lookup_contract_expected_value) list ->
  [> `Assoc of
       ('a *
        [> `Assoc of
             ('b *
              ([> `Bool of bool
                | `List of [> `Int of int ] list
                | `String of String.t ]
               as 'c))
             list
         | `Null ])
       list ] ->
  [> `Assoc of ('b * 'c) list ] option
val map_lookup_contract_validation_failures :
  fail:('a -> 'b) ->
  field:'c ->
  expected_fields:('d * map_lookup_contract_expected_value) list ->
  missing_code:'a ->
  malformed_code:'a ->
  [> `Assoc of
       ('c *
        [> `Assoc of
             ('d *
              [> `Bool of bool
               | `List of [> `Int of int ] list
               | `String of String.t ])
             list
         | `Null ])
       list ] ->
  'b list
val map_lookup_snapshot_commitment_expected_fields :
  (string * map_lookup_contract_expected_value) list
val map_lookup_selected_entry_commitment_expected_fields :
  (string * map_lookup_contract_expected_value) list
val map_lookup_membership_proof_expected_fields :
  (string * map_lookup_contract_expected_value) list
val map_lookup_selected_value_membership_expected_fields :
  (string * map_lookup_contract_expected_value) list
val map_lookup_selected_entry_commitment_contract :
  [> `Assoc of
       (string *
        [> `Assoc of
             (string *
              ([> `Bool of bool
                | `List of [> `Int of int ] list
                | `String of String.t ]
               as 'a))
             list
         | `Null ])
       list ] ->
  [> `Assoc of (string * 'a) list ] option
val map_lookup_membership_proof_contract :
  [> `Assoc of
       (string *
        [> `Assoc of
             (string *
              ([> `Bool of bool
                | `List of [> `Int of int ] list
                | `String of String.t ]
               as 'a))
             list
         | `Null ])
       list ] ->
  [> `Assoc of (string * 'a) list ] option
val map_lookup_selected_value_membership_binding_contract :
  [> `Assoc of
       (string *
        [> `Assoc of
             (string *
              ([> `Bool of bool
                | `List of [> `Int of int ] list
                | `String of String.t ]
               as 'a))
             list
         | `Null ])
       list ] ->
  [> `Assoc of (string * 'a) list ] option
val map_lookup_snapshot_commitment_contract :
  [> `Assoc of
       (string *
        [> `Assoc of
             (string *
              ([> `Bool of bool
                | `List of [> `Int of int ] list
                | `String of String.t ]
               as 'a))
             list
         | `Null ])
       list ] ->
  [> `Assoc of (string * 'a) list ] option
val derived_map_lookup_snapshot_proof_input_row :
  snapshot_commitment:[> `Assoc of
                           (string *
                            ([> `Bool of bool
                              | `Int of 'b
                              | `Null
                              | `String of string ]
                             as 'a))
                           list ] ->
  map_name:string ->
  commitment_digest:string option ->
  commitment_algorithm:string option ->
  entry_count:'b option -> status:string -> [> `Assoc of (string * 'a) list ]
val derived_map_lookup_selected_entry_proof_input_row :
  selected_entry_commitment:[> `Assoc of
                                 (string *
                                  ([> `Bool of bool
                                    | `Null
                                    | `String of string ]
                                   as 'a))
                                 list ] ->
  map_name:string ->
  selected_key_compact:string option ->
  material_digest:string option ->
  material_digest_algorithm:string option ->
  status:string -> [> `Assoc of (string * 'a) list ]
val derived_map_lookup_selected_value_proof_input_row :
  selected_value_membership_binding:[> `Assoc of
                                         (string *
                                          ([> `Bool of bool
                                            | `List of [> `Int of int ] list
                                            | `Null
                                            | `String of string ]
                                           as 'a))
                                         list ] ->
  selected_value_boundary:[> `Assoc of (string * 'a) list ] ->
  map_name:string ->
  selected_key_compact:string option ->
  selected_value_digest:'b option ->
  selected_value_digest_algorithm:string option ->
  status:string -> [> `Assoc of (string * 'a) list ]
val derived_map_lookup_membership_proof_input_row :
  membership_proof:[> `Assoc of
                        (string *
                         ([> `Bool of bool | `Null | `String of string ]
                          as 'a))
                        list ] ->
  map_name:string ->
  selected_key_compact:string option ->
  snapshot_commitment_bound:bool ->
  selected_entry_commitment_bound:bool ->
  status:string -> [> `Assoc of (string * 'a) list ]
val derived_map_lookup_selected_value_membership_binding_input_row :
  selected_value_membership_binding:[> `Assoc of
                                         (string *
                                          ([> `Bool of bool
                                            | `Null
                                            | `String of string ]
                                           as 'a))
                                         list ] ->
  map_name:string ->
  selected_key_compact:string option ->
  selected_value_proof_input_bound:bool ->
  selected_entry_commitment_bound:bool ->
  membership_proof_input_bound:bool ->
  status:string -> [> `Assoc of (string * 'a) list ]
val expected_map_lookup_derived_proof_inputs :
  [> `Assoc of
       (string *
        [> `Assoc of
             (string *
              ([> `Bool of bool
                | `Int of 'b
                | `List of [> `Int of int ] list
                | `Null
                | `String of String.t ]
               as 'a))
             list
         | `Null
         | `String of String.t ])
       list ]
  list -> [> `Assoc of (string * 'a) list ] list
val official_proof_runner_input_contract_json :
  [> `Assoc of
       (string *
        ([> `Assoc of
              (string *
               [> `List of
                    [> `Assoc of
                         (string *
                          ([> `Int of int
                            | `List of
                                [> `Assoc of
                                     (string *
                                      ([> `Assoc of (string * 'c) list
                                        | `Bool of bool
                                        | `Int of 'd
                                        | `List of [> `Int of int ] list
                                        | `Null
                                        | `String of String.t ]
                                       as 'c))
                                     list ]
                                list
                            | `Null ]
                           as 'b))
                         list ]
                    list ])
              list
          | `Int of int
          | `List of [> `Assoc of (string * 'b) list ] list
          | `Null
          | `String of string ]
         as 'a))
       list ] ->
  int * [> `Assoc of (string * 'a) list ]
val duplicate_compact_names :
  [> `Assoc of (string * [> `String of String.t ]) list ] list ->
  String.t list
val map_ledger_write_events :
  ([> `Assoc of (string * [> `String of string ]) list ] as 'a) list ->
  'a list
val json_non_null : [> `Null ] -> bool
val ledger_write_output_is_map :
  [> `Assoc of (string * [> `Null | `String of string ]) list ] -> bool
val scalar_ledger_write_outputs :
  ([> `Assoc of (string * [> `Null | `String of string ]) list ] as 'a) list ->
  'a list
val scalar_ledger_write_events :
  ([> `Assoc of (string * [> `String of string ]) list ] as 'a) list ->
  'a list
val path_sensitive_ledger_write_events :
  ([> `Assoc of
        (string * [> `Bool of bool | `Null | `String of string ]) list ]
   as 'a)
  list -> 'a list
val ledger_write_event_target_name :
  [> `Assoc of (string * [> `String of string ]) list ] -> string
val ledger_write_path_step :
  [> `Assoc of (string * [> `List of 'a list ]) list ] -> 'a option
val ledger_write_path_step_string :
  'a -> [> `Assoc of ('a * [> `String of 'b ]) list ] -> 'b option
val assoc_int_opt :
  'a -> [> `Assoc of ('a * [> `Int of 'b ]) list ] -> 'b option
val ledger_write_path_step_int :
  'a -> [> `Assoc of ('a * [> `Int of 'b ]) list ] -> 'b option
val ledger_write_path_step_location_key :
  [> `Assoc of
       (string * [> `Assoc of (string * [> `Int of int ]) list ]) list ] ->
  string option
val ledger_write_path_step_condition_key :
  [> `Assoc of
       (string * [> `Assoc of (string * [> `String of 'a ]) list ]) list ] ->
  'a option
val ledger_write_path_step_branch_key :
  [> `Assoc of
       (string *
        [> `Assoc of (string * [> `Int of int | `String of string ]) list
         | `String of string ])
       list ] ->
  string option
val ledger_write_event_disclosed :
  [> `Assoc of (string * [> `Bool of bool | `Null ]) list ] -> bool
val ledger_write_event_native_scalar_field_boundary :
  [> `Assoc of (string * [> `String of String.t ]) list ] -> bool
val ledger_write_event_selectable_branch_boundary :
  [> `Assoc of
       (string * [> `Assoc of (string * [> `String of String.t ]) list ])
       list ] ->
  bool
type branch_ledger_write_event = {
  branch_ledger_write_event_id : string option;
  branch_ledger_write_target : string;
  branch_ledger_write_key : string;
  branch_ledger_write_arm : string;
  branch_ledger_write_arm_ordinal : int;
  branch_ledger_write_arm_statement_count : int;
}
val branch_ledger_write_event_of_row :
  [> `Assoc of
       (string *
        [> `Assoc of (string * [> `String of String.t ]) list
         | `Bool of bool
         | `List of
             [> `Assoc of
                  (string *
                   [> `Assoc of
                        (string * [> `Int of int | `String of string ]) list
                    | `Int of int
                    | `String of string ])
                  list ]
             list
         | `Null
         | `String of string ])
       list ] ->
  branch_ledger_write_event option
val branch_ledger_write_event_groups :
  [> `Assoc of
       (string *
        [> `Assoc of (string * [> `String of String.t ]) list
         | `Bool of bool
         | `List of
             [> `Assoc of
                  (string *
                   [> `Assoc of
                        (string * [> `Int of int | `String of string ]) list
                    | `Int of int
                    | `String of string ])
                  list ]
             list
         | `Null
         | `String of string ])
       list ]
  list -> (string * branch_ledger_write_event list) list
val string_list_has_duplicates : String.t list -> bool
val branch_arm_target_set : branch_ledger_write_event list -> String.t list
val branch_arm_is_exhaustive_write_set :
  branch_ledger_write_event list -> bool
val selected_branch_ledger_write_targets_for_group :
  branch_ledger_write_event list -> String.t list
val selected_branch_ledger_write_events_for_group :
  branch_ledger_write_event list -> branch_ledger_write_event list
val branch_ledger_write_event_identity : branch_ledger_write_event -> string
val selected_branch_ledger_write_event_identities :
  [> `Assoc of
       (string *
        [> `Assoc of (string * [> `String of String.t ]) list
         | `Bool of bool
         | `List of
             [> `Assoc of
                  (string *
                   [> `Assoc of
                        (string * [> `Int of int | `String of string ]) list
                    | `Int of int
                    | `String of string ])
                  list ]
             list
         | `Null
         | `String of string ])
       list ]
  list -> String.t list
val selected_branch_ledger_write_logical_targets :
  [> `Assoc of
       (string *
        [> `Assoc of (string * [> `String of String.t ]) list
         | `Bool of bool
         | `List of
             [> `Assoc of
                  (string *
                   [> `Assoc of
                        (string * [> `Int of int | `String of string ]) list
                    | `Int of int
                    | `String of string ])
                  list ]
             list
         | `Null
         | `String of string ])
       list ]
  list -> String.t list
val ledger_write_row_selected_branch_event :
  String.t list ->
  [> `Assoc of
       (string *
        [> `Assoc of (string * [> `String of String.t ]) list
         | `Bool of bool
         | `List of
             [> `Assoc of
                  (string *
                   [> `Assoc of
                        (string * [> `Int of int | `String of string ]) list
                    | `Int of int
                    | `String of string ])
                  list ]
             list
         | `Null
         | `String of string ])
       list ] ->
  bool
val scalar_ledger_write_event_groups :
  ([> `Assoc of (string * [> `String of string ]) list ] as 'a) list ->
  (string * 'a list) list
val selected_branch_ledger_write_targets :
  [> `Assoc of
       (string *
        [> `Assoc of (string * [> `String of String.t ]) list
         | `Bool of bool
         | `List of
             [> `Assoc of
                  (string *
                   [> `Assoc of
                        (string * [> `Int of int | `String of string ]) list
                    | `Int of int
                    | `String of string ])
                  list ]
             list
         | `Null
         | `String of string ])
       list ]
  list -> String.t list
val duplicate_scalar_ledger_write_targets :
  [> `Assoc of
       (string *
        [> `Assoc of (string * [> `String of String.t ]) list
         | `Bool of bool
         | `List of
             [> `Assoc of
                  (string *
                   [> `Assoc of
                        (string * [> `Int of int | `String of string ]) list
                    | `Int of int
                    | `String of string ])
                  list ]
             list
         | `Null
         | `String of String.t ])
       list ]
  list -> String.t list
val path_sensitive_ledger_write_targets :
  [> `Assoc of
       (string *
        [> `Assoc of (string * [> `String of String.t ]) list
         | `Bool of bool
         | `List of
             [> `Assoc of
                  (string *
                   [> `Assoc of
                        (string * [> `Int of int | `String of string ]) list
                    | `Int of int
                    | `String of string ])
                  list ]
             list
         | `Null
         | `String of String.t ])
       list ]
  list -> String.t list
val ledger_write_path_selection_policy : string
val ledger_write_path_policy : string
val ledger_write_path_policy_phase : string
val ledger_write_path_policy_status : string
val ledger_write_path_failure_code : string
val map_ledger_write_duplicate_key_policy : string
val map_ledger_write_duplicate_key_policy_phase : string
val map_ledger_write_duplicate_key_policy_status : string
val map_ledger_write_duplicate_key_failure_code : string
val map_ledger_write_unfingerprintable_key_failure_code : string
val map_ledger_write_promoted_insert_status : string
val map_ledger_write_output_policy_promoted : string
val map_ledger_write_output_policy_blocked : string
val map_ledger_write_row_promoted :
  [> `Assoc of (string * [> `String of String.t ]) list ] -> bool
val map_ledger_write_output_policy_for_rows :
  [> `Assoc of (string * [> `String of String.t ]) list ] list -> string
val official_proof_runner_output_contract_json :
  [> `Assoc of
       (string *
        ([> `Assoc of
              (string *
               [> `List of
                    [> `Assoc of
                         (string *
                          ([> `Assoc of (string * 'b) list
                            | `Bool of bool
                            | `Int of int
                            | `List of
                                [> `Assoc of
                                     (string *
                                      [> `Assoc of
                                           (string * [> `String of String.t ])
                                           list
                                       | `Bool of bool
                                       | `List of
                                           [> `Assoc of
                                                (string *
                                                 [> `Assoc of
                                                      (string *
                                                       [> `Int of int
                                                        | `String of string ])
                                                      list
                                                  | `Int of int
                                                  | `String of string ])
                                                list ]
                                           list
                                       | `Null
                                       | `String of String.t ])
                                     list
                                 | `String of String.t ]
                                list
                            | `Null
                            | `String of string ]
                           as 'b))
                         list ]
                    list ])
              list
          | `Int of int
          | `List of [> `Assoc of (string * 'b) list ] list
          | `Null
          | `String of string ]
         as 'a))
       list ] ->
  int * int * int * int * [> `Assoc of (string * 'a) list ]
val absolute_file_size : string -> int option
val absolute_file_digest : string -> string option
val absolute_file_sha256_digest : string -> string option
val absolute_file_status_json :
  string ->
  [> `Assoc of
       (string * [> `Bool of bool | `Int of int | `Null | `String of string ])
       list ]
val absolute_file_sha256_status_json :
  string ->
  [> `Assoc of
       (string * [> `Bool of bool | `Int of int | `Null | `String of string ])
       list ]
val normalized_replay_name : string -> string
val replay_row_name :
  [> `Assoc of (string * [> `String of 'a ]) list ] -> 'a option
val replay_row_display_name :
  [> `Assoc of (string * [> `String of string ]) list ] -> string
type replay_name_field = Absent | Invalid | Present of string
val replay_name_field :
  'a ->
  [> `Assoc of ('a * [> `String of string ]) list ] -> replay_name_field
val replay_name_fields : string list
val replay_allowed_name_fields : String.t -> string list
val replay_disallowed_name_fields : String.t -> string list
val replay_first_present_name :
  'a list ->
  [> `Assoc of ('a * [> `String of string ]) list ] -> string option
val replay_row_name_for_section :
  String.t ->
  [> `Assoc of (string * [> `String of string ]) list ] -> string option
val replay_row_key_for_section :
  String.t ->
  [> `Assoc of (string * [> `String of string ]) list ] -> string option
val replay_row_display_name_for_section :
  String.t -> [> `Assoc of (string * [> `String of string ]) list ] -> string
type replay_string_field =
    Missing_string
  | Invalid_string
  | Present_string of string
type replay_value_ref_field =
    Missing_value_ref
  | Invalid_value_ref
  | Empty_value_ref
  | Present_value_ref
val replay_payload : ([> `Assoc of (string * 'a) list ] as 'a) -> 'a
val replay_payload_has_value :
  [> `Assoc of (string * [> `Null ]) list ] -> bool
val replay_payload_field :
  string -> ([> `Assoc of (string * 'a) list ] as 'a) -> 'a option
val replay_payload_value_ref_field :
  ([> `Assoc of (string * 'a) list | `String of string ] as 'a) ->
  replay_value_ref_field
val replay_payload_has_value_ref :
  ([> `Assoc of (string * 'a) list | `String of string ] as 'a) -> bool
val replay_payload_value_field_names :
  ([> `Assoc of (string * 'a) list | `Null ] as 'a) -> string list
val replay_payload_value_ref_status_name : replay_value_ref_field -> string
val replay_payload_shape_summary :
  ([> `Assoc of (string * 'a) list | `Null | `String of string ] as 'a) ->
  string * string * string list * int * replay_value_ref_field
val replay_payload_shape_metadata_json :
  ?prefix:string ->
  ([> `Assoc of (string * 'a) list | `Null | `String of string ] as 'a) ->
  (string *
   [> `Int of int | `List of [> `String of string ] list | `String of string
   ])
  list
val replay_absent_payload_shape_metadata_json :
  ?prefix:string ->
  unit ->
  (string *
   [> `Int of int | `List of [> `String of 'a ] list | `String of string ])
  list
val replay_payload_shape_metadata_json_opt :
  ?prefix:string ->
  ([> `Assoc of (string * 'a) list | `Null | `String of string ] as 'a)
  option ->
  (string *
   [> `Int of int | `List of [> `String of string ] list | `String of string
   ])
  list
val replay_payload_string_field :
  string ->
  ([> `Assoc of (string * 'a) list | `String of 'b ] as 'a) -> 'b option
val replay_payload_string_field_status :
  string ->
  ([> `Assoc of (string * 'a) list | `String of string ] as 'a) ->
  replay_string_field
val replay_payload_bool_field :
  string ->
  ([> `Assoc of (string * 'a) list | `Bool of 'b ] as 'a) -> 'b option
val strip_hex_prefix : string -> string
val is_hex_char : char -> bool
val is_hex_string : string -> bool
val decimal_string_is_nonnegative : string -> bool
val normalized_decimal_string : string -> string option
val decimal_double : string -> String.t
val decimal_power_of_two : int -> String.t
val decimal_compare : string -> string -> int
val decimal_string_fits_uint_bits : string -> int -> bool
val boundary_field_or_return :
  'a -> 'a -> [> `Assoc of ('a * ([> `Null ] as 'b)) list ] -> 'b
val boundary_string_or_return :
  'a -> 'a -> [> `Assoc of ('a * [> `String of 'b ]) list ] -> 'b option
val boundary_compact_type :
  [> `Assoc of (string * [> `String of 'a ]) list ] -> 'a option
val exact_byte_length :
  [> `Assoc of (string * [> `Int of 'a | `Null ]) list ] -> 'a option
val byte_length_policy :
  [> `Assoc of (string * [> `String of string ]) list ] -> string
val validation_phase_for_section : string -> string
val replay_failure : section:string -> name:string -> string -> string
val replay_validation_failure_phase : string -> bool
val replay_validation_default_phase_for_status : string -> string
val replay_validation_failure_parts :
  status:string -> string -> string * string * string option * string option
val replay_validation_human_message : string -> string
val replay_validation_machine_diagnostics :
  status:string ->
  contract:string option ->
  circuit:string option ->
  replay_input_path:string option ->
  file_status:([> `Null | `String of string ] as 'a) ->
  string list ->
  [> `Assoc of
       (string * [> `Assoc of (string * 'a) list | `String of string ]) list
  ] list
val replay_row_name_failures :
  section:String.t ->
  [> `Assoc of (string * [> `String of string ]) list ] -> string list
val replay_section_shape_failure : string -> string -> string
val replay_section_shape_row :
  [> `Assoc of (string * [> `List of 'a list ]) list ] ->
  string ->
  string list * 'a list *
  [> `Assoc of (string * [> `Bool of bool | `String of string ]) list ]
val replay_required_sections : string list
val replay_proof_semantic_top_level_sections : (string * string) list
val replay_proof_semantic_forbidden_fields : (string * string) list
val replay_proof_semantic_rejected_row :
  section:string ->
  field:string option ->
  source_section:string ->
  semantic_kind:string ->
  failure_code:string ->
  [> `Assoc of (string * [> `Bool of bool | `String of string ]) list ]
val replay_proof_semantic_top_level_section_rejections :
  [> `Assoc of (string * 'a) list ] ->
  [> `Assoc of (string * [> `Bool of bool | `String of string ]) list ] list
val replay_proof_semantic_top_level_field_rejections :
  [> `Assoc of (string * 'a) list ] ->
  [> `Assoc of (string * [> `Bool of bool | `String of string ]) list ] list
val replay_proof_semantic_nested_field_rejections :
  [> `Assoc of
       (string * [> `List of [> `Assoc of (string * 'a) list ] list ]) list ] ->
  [> `Assoc of (string * [> `Bool of bool | `String of string ]) list ] list
val replay_proof_semantic_spoof_rows :
  [> `Assoc of
       (string * [> `List of [> `Assoc of (string * 'a) list ] list ]) list ] ->
  [> `Assoc of (string * [> `Bool of bool | `String of string ]) list ] list
val replay_proof_semantic_spoof_failures :
  [> `Assoc of
       (string * [> `List of [> `Assoc of (string * 'a) list ] list ]) list ] ->
  string list
val replay_boundary_kind :
  [> `Assoc of (string * [> `String of string ]) list ] -> string
val replay_field_payload_kind :
  [> `Assoc of (string * [> `String of string ]) list ] -> string
val replay_boundary_named :
  'a ->
  [> `Assoc of (string * ([> `String of 'a ] as 'b)) list ] ->
  [> `Assoc of (string * 'b) list ]
val map_component_boundary :
  [> `Assoc of
       (string * [> `Assoc of ('a * [> `Assoc of 'b ]) list | `Null ]) list ] ->
  'a -> [> `Assoc of 'b ] option
val vector_occurs_count :
  [> `Assoc of (string * [> `Int of 'a | `Null ]) list ] -> 'a option
val vector_element_boundary :
  [> `Assoc of (string * [> `String of String.t ]) list ] ->
  [> `Assoc of
       (string *
        [> `Bool of bool | `Int of int | `Null | `String of String.t ])
       list ]
  option
val length_prefixed : string -> string
val replay_value_fingerprint :
  [> `Assoc of
       (string *
        ([> `Assoc of (string * [> `Assoc of (string * 'a) list ]) list
          | `Bool of bool
          | `Int of int
          | `Null
          | `String of String.t ]
         as 'a))
       list ] ->
  ([> `Assoc of (string * 'b) list
    | `Bool of bool
    | `List of 'b list
    | `String of string ]
   as 'b) ->
  string option
val replay_vector_fingerprint :
  [> `Assoc of
       (string *
        ([> `Assoc of (string * [> `Assoc of (string * 'a) list ]) list
          | `Bool of bool
          | `Int of int
          | `Null
          | `String of String.t ]
         as 'a))
       list ] ->
  ([> `Assoc of (string * 'b) list
    | `Bool of bool
    | `List of 'b list
    | `String of string ]
   as 'b) ->
  string option
val replay_map_fingerprint :
  [> `Assoc of
       (string *
        ([> `Assoc of (string * [> `Assoc of (string * 'a) list ]) list
          | `Bool of bool
          | `Int of int
          | `Null
          | `String of String.t ]
         as 'a))
       list ] ->
  ([> `Assoc of (string * 'b) list
    | `Bool of bool
    | `List of 'b list
    | `String of string ]
   as 'b) ->
  string option
val replay_key_fingerprint :
  [> `Assoc of
       (string *
        ([> `Assoc of (string * [> `Assoc of (string * 'a) list ]) list
          | `Bool of bool
          | `Int of int
          | `Null
          | `String of String.t ]
         as 'a))
       list ] ->
  ([> `Assoc of (string * 'b) list
    | `Bool of bool
    | `List of 'b list
    | `String of string ]
   as 'b) ->
  string option
val duplicate_map_key_failures :
  section:string -> name:string -> ('a * 'b) list -> string list
val replay_value_validation_failures_named :
  section:String.t ->
  name:string ->
  [> `Assoc of
       (string *
        ([> `Assoc of (string * [> `Assoc of (string * 'a) list ]) list
          | `Bool of bool
          | `Int of int
          | `Null
          | `String of String.t ]
         as 'a))
       list ] ->
  ([> `Assoc of (string * 'b) list
    | `Bool of bool
    | `List of 'b list
    | `Null
    | `String of string ]
   as 'b) ->
  string list
val replay_vector_validation_failures :
  section:String.t ->
  name:string ->
  [> `Assoc of
       (string *
        ([> `Assoc of (string * [> `Assoc of (string * 'a) list ]) list
          | `Bool of bool
          | `Int of int
          | `Null
          | `String of String.t ]
         as 'a))
       list ] ->
  ([> `Assoc of (string * 'b) list
    | `Bool of bool
    | `List of 'b list
    | `Null
    | `String of string ]
   as 'b) ->
  string list
val replay_map_validation_failures :
  section:String.t ->
  name:string ->
  [> `Assoc of
       (string *
        ([> `Assoc of (string * [> `Assoc of (string * 'a) list ]) list
          | `Bool of bool
          | `Int of int
          | `Null
          | `String of String.t ]
         as 'a))
       list ] ->
  ([> `Assoc of (string * 'b) list
    | `Bool of bool
    | `List of 'b list
    | `Null
    | `String of string ]
   as 'b) ->
  string list
val replay_value_validation_failures :
  section:String.t ->
  [> `Assoc of
       (string *
        ([> `Assoc of (string * [> `Assoc of (string * 'a) list ]) list
          | `Bool of bool
          | `Int of int
          | `Null
          | `String of String.t ]
         as 'a))
       list ] ->
  ([> `Assoc of (string * 'b) list
    | `Bool of bool
    | `List of 'b list
    | `Null
    | `String of string ]
   as 'b) ->
  string list
val semantic_value_digest_result :
  section:String.t ->
  name:string ->
  [> `Assoc of
       (string *
        ([> `Assoc of (string * [> `Assoc of (string * 'a) list ]) list
          | `Bool of bool
          | `Int of int
          | `Null
          | `String of String.t ]
         as 'a))
       list ] ->
  ([> `Assoc of (string * 'b) list
    | `Bool of bool
    | `List of 'b list
    | `Null
    | `String of string ]
   as 'b) ->
  (string * string) option
val absent_semantic_value_digest_metadata_json :
  ?prefix:string ->
  unit -> (string * [> `Bool of bool | `Null | `String of string ]) list
val semantic_value_digest_metadata_json :
  ?prefix:string ->
  section:String.t ->
  name:string ->
  [> `Assoc of
       (string *
        ([> `Assoc of (string * [> `Assoc of (string * 'a) list ]) list
          | `Bool of bool
          | `Int of int
          | `Null
          | `String of String.t ]
         as 'a))
       list ] ->
  ([> `Assoc of (string * 'b) list
    | `Bool of bool
    | `List of 'b list
    | `Null
    | `String of string ]
   as 'b) ->
  (string * [> `Bool of bool | `Null | `String of string ]) list
val semantic_value_digest_metadata_json_opt :
  ?prefix:string ->
  section:String.t ->
  name:string ->
  [> `Assoc of
       (string *
        ([> `Assoc of (string * [> `Assoc of (string * 'a) list ]) list
          | `Bool of bool
          | `Int of int
          | `Null
          | `String of String.t ]
         as 'a))
       list ]
  option ->
  ([> `Assoc of (string * 'b) list
    | `Bool of bool
    | `List of 'b list
    | `Null
    | `String of string ]
   as 'b)
  option -> (string * [> `Bool of bool | `Null | `String of string ]) list
val redacted_replay_input_row_json :
  section:string ->
  [> `Assoc of
       (string *
        ([> `Bool of bool
          | `Int of int
          | `List of [> `String of string ] list
          | `Null
          | `String of string ]
         as 'a))
       list ] ->
  ([> `Assoc of (string * 'b) list | `Null | `String of string ] as 'b) ->
  [> `Assoc of (string * 'a) list ]
val duplicate_replay_names :
  section:String.t ->
  [> `Assoc of (string * [> `String of string ]) list ] list -> String.t list
val replay_section_validation :
  section:String.t ->
  expected_rows:[> `Assoc of
                     (string *
                      ([> `Assoc of
                            (string * [> `Assoc of (string * 'a) list ]) list
                        | `Bool of bool
                        | `Int of int
                        | `List of [> `String of string ] list
                        | `Null
                        | `String of String.t ]
                       as 'a))
                     list ]
                list ->
  ([> `Assoc of (string * 'b) list
    | `Bool of bool
    | `List of 'b list
    | `Null
    | `String of string ]
   as 'b)
  list -> string list * [> `Assoc of (string * 'a) list ] list
val replay_row_by_key :
  section:String.t -> Yojson.Safe.t list -> string -> Yojson.Safe.t option
val map_lookup_evidence_name : Yojson.Safe.t -> string option
val map_lookup_selected_key_boundary :
  Yojson.Safe.t -> [> `Assoc of (string * Yojson.Safe.t) list ] option
val map_lookup_selected_key_compact : Yojson.Safe.t -> string option
val map_entries_with_key_fingerprints :
  section:String.t ->
  map_name:string ->
  Yojson.Safe.t -> Yojson.Safe.t -> (string * Yojson.Safe.t) list
val map_snapshot_commitment_preimage :
  map_name:string -> canonical_entries:string -> string
val selected_entry_commitment_material_preimage :
  map_name:string -> canonical_entry:string -> string
val map_snapshot_commitment :
  section:String.t ->
  map_name:string ->
  Yojson.Safe.t -> Yojson.Safe.t -> (string * string * int) option
val selected_entry_commitment_material :
  map_name:string ->
  selected_key_fingerprint:string option ->
  matched_entry:[> `Assoc of
                     (string *
                      ([> `Assoc of (string * 'a) list
                        | `Bool of bool
                        | `List of 'a list
                        | `String of string ]
                       as 'a))
                     list ]
                option ->
  value_boundary:[> `Assoc of
                      (string *
                       ([> `Assoc of
                             (string * [> `Assoc of (string * 'b) list ])
                             list
                         | `Bool of bool
                         | `Int of int
                         | `Null
                         | `String of String.t ]
                        as 'b))
                      list ]
                 option ->
  (string * string) option
val replay_supplied_selected_entry_material_mismatch_failures :
  map_name:String.t ->
  selected_entry_commitment_material:(String.t * 'a) option ->
  [> `Assoc of
       (string *
        [> `List of
             [> `Assoc of (string * [> `String of String.t ]) list ] list ])
       list ] ->
  string list
val map_lookup_evidence_contract_failures :
  map_name:string ->
  [> `Assoc of
       (string *
        [> `Assoc of
             (string *
              [> `Bool of bool
               | `List of [> `Int of int ] list
               | `String of String.t ])
             list
         | `Null ])
       list ] ->
  string list
val redacted_map_lookup_evidence_row_json :
  Yojson.Safe.t ->
  map_name:string ->
  selected_key_compact:string option ->
  map_snapshot_present:bool ->
  selected_key_present:bool ->
  membership_matched:bool ->
  selected_value_present:bool ->
  blocked_by_map_validation:bool ->
  blocked_by_selected_key_validation:bool ->
  selected_value_boundary_status:String.t ->
  proof_semantic_spoofed:bool ->
  map_snapshot_commitment:(string * string * int) option ->
  selected_entry_commitment_material:(string * string) option ->
  [> `Assoc of (string * Yojson.Safe.t) list ]
val replay_map_lookup_evidence_validation :
  proof_semantic_spoofed:bool ->
  Yojson.Safe.t ->
  Yojson.Safe.t ->
  string list * [> `Assoc of (string * Yojson.Safe.t) list ] list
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
val replay_bundle_safe_name :
  int -> [> `Assoc of (string * [> `String of string ]) list ] -> string
val replay_bundle_member_with_defaults :
  [> `Assoc of (string * ([> `Null | `String of string ] as 'a)) list ] ->
  ([> `Assoc of (String.t * 'a) list ] as 'b) -> 'b
val official_replay_input_expansion_json :
  input_path:string ->
  status:string ->
  is_bundle:bool ->
  expanded_paths:'a list ->
  failures:'a list ->
  [> `Assoc of
       (string *
        [> `Assoc of
             (string *
              [> `Bool of bool | `Int of int | `Null | `String of string ])
             list
         | `Bool of bool
         | `Int of int
         | `List of [> `String of 'a ] list
         | `String of string ])
       list ]
val official_replay_input_expansion :
  output_dir:string -> string -> official_replay_input_expansion
val official_verified_replay_run_summary_json :
  official_verified_replay_run ->
  [> `Assoc of (string * Yojson.Safe.t) list ]
val official_replay_input_validation_json :
  requested_official:bool ->
  output_dir:string ->
  midnight_abi:[> `Assoc of
                    (string *
                     [> `Assoc of
                          (string * [> `List of Yojson.Safe.t list ]) list
                      | `Null
                      | `String of string ])
                    list ] ->
  proof_artifacts_file:string ->
  replay_input_path:string option -> official_replay_input_validation_result
val official_proof_runner_command :
  runner_command:string ->
  midnight_abi:string ->
  proof_artifacts:string ->
  replay_input:string ->
  proof_output:string -> verification_output:string -> string
val verifier_result_json :
  status:string ->
  ?expected_circuit:string ->
  ?actual_circuit:string ->
  ?circuit_matches_replay:bool ->
  ?success_field:string ->
  ?success:bool ->
  ?contract_reject_code:string ->
  ?contract_reject_reason:string ->
  ?failure_codes:string list ->
  unit ->
  [> `Assoc of
       (string *
        [> `Bool of bool
         | `Int of int
         | `List of [> `String of string ] list
         | `Null
         | `String of string ])
       list ]
type verifier_success_alias =
    Missing_verifier_success_alias
  | Invalid_verifier_success_alias
  | Present_verifier_success_alias of bool
val verifier_success_alias :
  'a ->
  [> `Assoc of ('a * [> `Bool of bool ]) list ] -> verifier_success_alias
val verifier_success_alias_result :
  [> `Assoc of (string * [> `Bool of bool ]) list ] ->
  string option * bool option * string list
val verification_contract_reject_metadata :
  [> `Assoc of (string * [> `String of String.t ]) list ] ->
  (String.t * String.t option) option
val contract_reject_failure : string -> string
val is_contract_reject_failure : string -> bool
val verifier_result_from_output :
  expected_circuit:String.t ->
  verification_output:string ->
  verification_output_file_failures:String.t list ->
  [> `Assoc of
       (string *
        [> `Bool of bool
         | `Int of int
         | `List of [> `String of String.t ] list
         | `Null
         | `String of String.t ])
       list ] *
  string list
val proof_output_failure : section:string -> name:string -> string -> string
val proof_output_section_failure : string -> string -> string
val proof_output_row_name_failures :
  section:String.t ->
  [> `Assoc of (string * [> `String of string ]) list ] -> string list
val proof_output_contract_circuit :
  [> `Assoc of
       (string *
        [> `List of
             ([> `Assoc of (string * [> `String of string ]) list ] as 'a)
             list ])
       list ] ->
  string -> 'a option
val assoc_string_list_field :
  'a ->
  [> `Assoc of ('a * [> `List of [> `String of 'b ] list ]) list ] -> 'b list
val proof_output_contract_duplicate_ledger_write_targets :
  [> `Assoc of
       (string *
        [> `List of
             [> `Assoc of
                  (string * [> `List of [> `String of String.t ] list ]) list
             ] list ])
       list ] ->
  String.t list
val proof_output_contract_path_sensitive_ledger_write_targets :
  [> `Assoc of
       (string *
        [> `List of
             [> `Assoc of
                  (string * [> `List of [> `String of String.t ] list ]) list
             ] list ])
       list ] ->
  String.t list
val proof_output_contract_selected_branch_ledger_write_targets :
  [> `Assoc of
       (string *
        [> `List of
             [> `Assoc of
                  (string * [> `List of [> `String of String.t ] list ]) list
             ] list ])
       list ] ->
  String.t list
val duplicate_expected_ledger_write_failures :
  [> `Assoc of
       (string *
        [> `List of
             [> `Assoc of
                  (string * [> `List of [> `String of String.t ] list ]) list
             ] list ])
       list ] ->
  string list
val path_sensitive_expected_ledger_write_failures :
  [> `Assoc of
       (string *
        [> `List of
             [> `Assoc of
                  (string * [> `List of [> `String of String.t ] list ]) list
             ] list ])
       list ] ->
  string list
val proof_output_expected_semantic_value_digest :
  [> `Assoc of (string * [> `String of 'a ]) list ] -> 'a option
val proof_output_expected_semantic_value_digest_algorithm :
  [> `Assoc of (string * [> `String of 'a ]) list ] -> 'a option
type proof_output_semantic_value_match_status =
    Semantic_value_not_required
  | Semantic_value_algorithm_missing
  | Semantic_value_algorithm_unsupported
  | Semantic_value_observed_unavailable
  | Semantic_value_matched
  | Semantic_value_mismatched
val proof_output_semantic_value_match_status_json :
  proof_output_semantic_value_match_status -> string
val proof_output_semantic_value_failure_code :
  proof_output_semantic_value_match_status -> string option
val proof_output_semantic_value_match_status :
  [> `Assoc of (string * [> `String of String.t ]) list ] ->
  (String.t * 'a) option -> proof_output_semantic_value_match_status
val proof_output_semantic_value_digest_failures :
  section:String.t ->
  name:string ->
  [> `Assoc of
       (string *
        ([> `Assoc of (string * [> `Assoc of (string * 'a) list ]) list
          | `Bool of bool
          | `Int of int
          | `Null
          | `String of String.t ]
         as 'a))
       list ] ->
  ([> `Assoc of (string * 'b) list
    | `Bool of bool
    | `List of 'b list
    | `Null
    | `String of string ]
   as 'b) ->
  string list
val proof_output_semantic_value_digest_metadata_json :
  ?prefix:string ->
  section:String.t ->
  name:string ->
  [> `Assoc of
       (string *
        ([> `Assoc of (string * [> `Assoc of (string * 'a) list ]) list
          | `Bool of bool
          | `Int of int
          | `Null
          | `String of String.t ]
         as 'a))
       list ] ->
  ([> `Assoc of (string * 'b) list
    | `Bool of bool
    | `List of 'b list
    | `Null
    | `String of string ]
   as 'b) ->
  (string * [> `Bool of bool | `Null | `String of String.t ]) list
val proof_output_semantic_value_digest_metadata_json_opt :
  ?prefix:string ->
  section:String.t ->
  name:string ->
  [> `Assoc of
       (string *
        ([> `Assoc of (string * [> `Assoc of (string * 'a) list ]) list
          | `Bool of bool
          | `Int of int
          | `Null
          | `String of String.t ]
         as 'a))
       list ]
  option ->
  ([> `Assoc of (string * 'b) list
    | `Bool of bool
    | `List of 'b list
    | `Null
    | `String of string ]
   as 'b)
  option -> (string * [> `Bool of bool | `Null | `String of String.t ]) list
val proof_output_value_failures :
  section:String.t ->
  name:string ->
  [> `Assoc of
       (string *
        ([> `Assoc of (string * [> `Assoc of (string * 'a) list ]) list
          | `Bool of bool
          | `Int of int
          | `Null
          | `String of String.t ]
         as 'a))
       list ] ->
  ([> `Assoc of (string * 'b) list
    | `Bool of bool
    | `List of 'b list
    | `Null
    | `String of string ]
   as 'b) ->
  string list
val redacted_proof_output_row_json :
  section:String.t ->
  [> `Assoc of
       (string *
        ([> `Assoc of (string * [> `Assoc of (string * 'a) list ]) list
          | `Bool of bool
          | `Int of int
          | `List of [> `String of string ] list
          | `Null
          | `String of String.t ]
         as 'a))
       list ] ->
  ([> `Assoc of (string * 'b) list
    | `Bool of bool
    | `List of 'b list
    | `Null
    | `String of string ]
   as 'b) ->
  [> `Assoc of (string * 'a) list ]
val redacted_proof_output_return_value_json :
  [> `Assoc of
       (string *
        ([> `Assoc of (string * [> `Assoc of (string * 'a) list ]) list
          | `Bool of bool
          | `Int of int
          | `List of [> `String of string ] list
          | `Null
          | `String of String.t ]
         as 'a))
       list ] ->
  ([> `Assoc of (string * 'b) list
    | `Bool of bool
    | `List of 'b list
    | `Null
    | `String of string ]
   as 'b) ->
  [> `Assoc of (string * 'a) list ]
type proof_output_map_event_id =
    Missing_map_event_id
  | Invalid_map_event_id
  | Present_map_event_id of string
val proof_output_map_event_id :
  [> `Assoc of (string * [> `String of string ]) list ] ->
  proof_output_map_event_id
val proof_output_map_event_display_name :
  [> `Assoc of (string * [> `String of string ]) list ] -> string
val proof_output_map_event_key :
  [> `Assoc of (string * [> `String of string ]) list ] -> string option
val proof_output_map_event_id_failures :
  section:string ->
  [> `Assoc of (string * [> `String of string ]) list ] -> string list
val duplicate_proof_output_map_event_ids :
  section:string ->
  [> `Assoc of (string * [> `String of string ]) list ] list -> string list
val proof_output_map_write_boundary :
  [> `Assoc of ('a * [> `Assoc of 'b ]) list ] ->
  'a -> [> `Assoc of 'b ] option
val proof_output_map_write_payload :
  [> `Assoc of ('a * ([> `Null ] as 'b)) list ] -> 'a -> 'b option
val proof_output_map_write_payload_failures :
  section:String.t ->
  [> `Assoc of
       (string *
        [> `Assoc of
             (string *
              ([> `Assoc of (string * [> `Assoc of (string * 'a) list ]) list
                | `Bool of bool
                | `Int of int
                | `Null
                | `String of String.t ]
               as 'a))
             list
         | `String of string ])
       list ] ->
  [> `Assoc of
       (string *
        ([> `Assoc of (string * 'b) list
          | `Bool of bool
          | `List of 'b list
          | `Null
          | `String of string ]
         as 'b))
       list ] ->
  string list
val proof_output_map_write_map_name :
  [> `Assoc of (string * [> `String of string ]) list ] -> string
type proof_output_map_key_fingerprint =
    No_proof_output_map_key_fingerprint
  | Unfingerprintable_proof_output_map_key
  | Proof_output_map_key_fingerprint of string
val proof_output_map_write_key_fingerprint :
  section:String.t ->
  [> `Assoc of
       (string *
        [> `Assoc of
             (string *
              ([> `Assoc of (string * [> `Assoc of (string * 'a) list ]) list
                | `Bool of bool
                | `Int of int
                | `Null
                | `String of String.t ]
               as 'a))
             list
         | `String of string ])
       list ] ->
  [> `Assoc of
       (string *
        ([> `Assoc of (string * 'b) list
          | `Bool of bool
          | `List of 'b list
          | `Null
          | `String of string ]
         as 'b))
       list ] ->
  proof_output_map_key_fingerprint
val duplicate_proof_output_map_keys :
  section:String.t ->
  ([> `Assoc of
        (string *
         [> `Assoc of
              (string *
               ([> `Assoc of
                     (string * [> `Assoc of (string * 'a) list ]) list
                 | `Bool of bool
                 | `Int of int
                 | `Null
                 | `String of String.t ]
                as 'a))
              list
          | `String of String.t ])
        list ] *
   [> `Assoc of
        (string *
         ([> `Assoc of (string * 'b) list
           | `Bool of bool
           | `List of 'b list
           | `Null
           | `String of string ]
          as 'b))
        list ])
  list -> string list * String.t list
val redacted_proof_output_map_ledger_write_json :
  section:String.t ->
  [> `Assoc of
       (string *
        ([> `Assoc of
              (string *
               ([> `Assoc of
                     (string * [> `Assoc of (string * 'b) list ]) list
                 | `Bool of bool
                 | `Int of int
                 | `Null
                 | `String of String.t ]
                as 'b))
              list
          | `Bool of bool
          | `Int of int
          | `List of [> `String of string ] list
          | `Null
          | `String of String.t ]
         as 'a))
       list ] ->
  [> `Assoc of
       (string *
        ([> `Assoc of (string * 'c) list
          | `Bool of bool
          | `List of 'c list
          | `Null
          | `String of string ]
         as 'c))
       list ] ->
  [> `Assoc of (string * 'a) list ]
val proof_output_map_ledger_write_section_validation :
  section:String.t ->
  expected_rows:[> `Assoc of
                     (string *
                      ([> `Assoc of
                            (string *
                             ([> `Assoc of
                                   (string *
                                    [> `Assoc of (string * 'b) list ])
                                   list
                               | `Bool of bool
                               | `Int of int
                               | `Null
                               | `String of String.t ]
                              as 'b))
                            list
                        | `Bool of bool
                        | `Int of int
                        | `List of [> `String of string ] list
                        | `Null
                        | `String of String.t ]
                       as 'a))
                     list ]
                list ->
  [> `Assoc of
       (string *
        ([> `Assoc of (string * 'c) list
          | `Bool of bool
          | `List of 'c list
          | `Null
          | `String of string ]
         as 'c))
       list ]
  list ->
  string list * String.t list * [> `Assoc of (string * 'a) list ] list
val proof_output_section_validation :
  section:String.t ->
  expected_rows:[> `Assoc of
                     (string *
                      ([> `Assoc of
                            (string * [> `Assoc of (string * 'a) list ]) list
                        | `Bool of bool
                        | `Int of int
                        | `List of [> `String of string ] list
                        | `Null
                        | `String of String.t ]
                       as 'a))
                     list ]
                list ->
  ([> `Assoc of (string * 'b) list
    | `Bool of bool
    | `List of 'b list
    | `Null
    | `String of string ]
   as 'b)
  list -> string list * [> `Assoc of (string * 'a) list ] list
val proof_output_return_value_boundary :
  ([> `Assoc of (string * [> `Assoc of 'b | `Null ]) list as 'b ] as 'a) ->
  'a
val proof_output_return_value_validation :
  expected_return_value:[> `Assoc of
                             (string *
                              ([> `Assoc of 'a
                                | `Bool of bool
                                | `Int of int
                                | `List of [> `String of string ] list
                                | `Null
                                | `String of String.t ]
                               as 'b))
                             list as 'a ]
                        option ->
  [> `Assoc of
       (string *
        [> `Assoc of
             (string *
              ([> `Assoc of 'c
                | `Bool of bool
                | `List of 'd list
                | `Null
                | `String of string ]
               as 'd))
             list as 'c
         | `Null ])
       list ] ->
  string list * int * [> `Assoc of (string * 'b) list | `Null ]
val proof_output_validation_json :
  expected_circuit:string ->
  output_contract:[> `Assoc of
                       (string *
                        [> `List of
                             [> `Assoc of
                                  (string *
                                   ([> `Assoc of
                                         (string *
                                          [> `Assoc of 'b
                                           | `Bool of bool
                                           | `Int of int
                                           | `List of
                                               [> `String of string ] list
                                           | `Null
                                           | `String of String.t ])
                                         list as 'b
                                     | `Bool of bool
                                     | `Int of int
                                     | `List of
                                         [> `Assoc of
                                              (string *
                                               ([> `Assoc of
                                                     (string *
                                                      [> `Assoc of
                                                           (string * 'c) list
                                                       | `Bool of bool
                                                       | `Int of int
                                                       | `Null
                                                       | `String of String.t
                                                      ])
                                                     list
                                                 | `Bool of bool
                                                 | `Int of int
                                                 | `List of
                                                     [> `String of string ]
                                                     list
                                                 | `Null
                                                 | `String of String.t ]
                                                as 'c))
                                              list
                                          | `String of String.t ]
                                         list
                                     | `Null
                                     | `String of string ]
                                    as 'a))
                                  list ]
                             list ])
                       list ] ->
  proof_output:string ->
  proof_output_file_failures:String.t list ->
  [> `Assoc of (string * 'a) list ] * string list
val official_proof_runner_contract_result :
  ?proof_artifacts_file:string ->
  ?preflight_version_probe_result:captured_command_result ->
  requested_official:bool ->
  output_dir:string ->
  official_proof_runner_config:official_proof_runner_config ->
  official_proof_tool_lifecycle:official_proof_tool_lifecycle_result option ->
  midnight_abi:[> `Assoc of (string * Yojson.Safe.t) list ] ->
  unit -> official_proof_runner_contract_result
val json_string_byte_length :
  'a ->
  [> `Assoc of ('a * [> `Null | `String of string ]) list ] ->
  [> `Int of int | `Null ]
val json_string_digest :
  'a ->
  [> `Assoc of ('a * [> `Null | `String of string ]) list ] ->
  [> `Null | `String of string ]
val json_string_digest_algorithm :
  'a ->
  [> `Assoc of ('a * [> `Null | `String of 'b ]) list ] ->
  [> `Null | `String of string ]
val json_string_present :
  'a ->
  [> `Assoc of ('a * [> `Null | `String of 'b ]) list ] -> [> `Bool of bool ]
val json_value_present : [> `Null ] -> bool
val json_value_digest : Yojson.Safe.t -> [> `Null | `String of string ]
val json_value_digest_algorithm :
  [> `Null ] -> [> `Null | `String of string ]
val command_summary_json :
  kind:string ->
  ?plan:Yojson.Safe.t ->
  [> `Assoc of (string * Yojson.Safe.t) list ] ->
  [> `Assoc of (string * Yojson.Safe.t) list ]
val absolute_file_status_from_json_path :
  'a ->
  [> `Assoc of ('a * [> `Null | `String of string ]) list ] ->
  [> `Assoc of
       (string * [> `Bool of bool | `Int of int | `Null | `String of string ])
       list
   | `Null ]
val absolute_file_sha256_status_from_json_path :
  'a ->
  [> `Assoc of ('a * [> `Null | `String of string ]) list ] ->
  [> `Assoc of
       (string * [> `Bool of bool | `Int of int | `Null | `String of string ])
       list
   | `Null ]
val proof_runner_phase_from_failure : String.t -> string option
val verifier_output_failure_phase : string -> string option
val proof_runner_prefixed_failure_kinds : (string * string * string) list
val proof_runner_prefixed_failure_parts :
  string -> (string * string * string option * string option) option
val proof_runner_stable_failure_code : string -> string
val official_proof_runner_machine_phase :
  status:string -> failures:String.t list -> string
val official_proof_runner_machine_code :
  status:string -> succeeded:bool -> failures:string list -> string
val official_proof_runner_replay_outcome :
  status:String.t -> invoked:bool -> succeeded:bool -> string
val proof_runner_failure_parts :
  status:string ->
  String.t -> String.t * string * string option * string option
val official_proof_runner_machine_message : string -> string
val official_proof_runner_machine_diagnostics :
  contract_name:String.t ->
  backend_mode:backend_mode ->
  status:String.t ->
  outcome:String.t ->
  runner_json:[> `Assoc of
                   (string * ([> `Null | `String of String.t ] as 'a)) list ] ->
  String.t list ->
  [> `Assoc of
       (string *
        [> `Assoc of (string * 'a) list
         | `Bool of bool
         | `Null
         | `String of String.t ])
       list ]
  list
val official_proof_runner_machine_summary_json :
  contract_name:String.t ->
  backend_mode:backend_mode ->
  official_proof_runner_contract_result ->
  [> `Assoc of
       (string *
        [> `Assoc of (string * Yojson.Safe.t) list
         | `Int of int
         | `List of
             [> `Assoc of
                  (string *
                   [> `Assoc of (string * Yojson.Safe.t) list
                    | `Bool of bool
                    | `Null
                    | `String of String.t ])
                  list ]
             list
         | `String of string ])
       list ]
type official_proof_runner_digest_binding = {
  proof_runner_digest_replay_input : string option;
  proof_runner_digest_trusted_artifacts : string list;
  proof_runner_digest_trusted_artifact_statuses : Yojson.Safe.t list;
  proof_runner_digest_trusted_artifact_digest_count : int;
  proof_runner_digest_status : string;
  proof_runner_digest_proof_output : Yojson.Safe.t;
  proof_runner_digest_verification_output : Yojson.Safe.t;
  proof_runner_digest_missing_fields : string list;
  proof_runner_digest_complete : bool;
}
val official_proof_runner_digest_value_from_status :
  [> `Assoc of
       (string * ([> `List of ([> `Null ] as 'b) list | `Null ] as 'a)) list
   | `List of [> `Assoc of (string * 'b) list ] list ] ->
  'a
val official_proof_runner_digest_json_present :
  ([> `List of 'a list | `String of string ] as 'a) -> bool
val official_proof_runner_digest_binding :
  output_dir:string ->
  [> `Assoc of
       (string *
        [> `Assoc of (string * Yojson.Safe.t) list
         | `List of
             [> `Assoc of (string * Yojson.Safe.t) list | `String of string ]
             list
         | `Null
         | `String of string ])
       list ] ->
  official_proof_runner_digest_binding
val official_proof_runner_replay_artifact_json :
  contract_name:String.t ->
  backend_mode:backend_mode ->
  output_dir:string ->
  ?official_direct_success:bool ->
  official_proof_runner_contract_result ->
  [> `Assoc of (string * Yojson.Safe.t) list ]
val official_proof_runner_replay_artifact :
  contract_name:String.t ->
  backend_mode:backend_mode ->
  output_dir:string ->
  ?official_direct_success:bool ->
  official_proof_runner_contract_result -> string
val contract_info_metadata_mismatches :
  output_dir:string ->
  expected_names:string list -> generated_artifacts -> string list
val identifiers_in_compact : string -> string list
val expression_references_ledger :
  (string, 'a) Hashtbl.t -> Midnight_ir.expression -> bool
val ledger_references_in_expression :
  (string, 'a) Hashtbl.t ->
  Midnight_ir.expression -> string list
val statement_references_ledger :
  (string, 'a) Hashtbl.t -> Midnight_ir.statement -> bool
val names_for_storage :
  Midnight_ir.storage_class ->
  Midnight_ir.t -> (string, unit) Hashtbl.t
val proof_circuits : Midnight_ir.t -> string list
val requires_proof_artifacts : Midnight_ir.t -> bool
type proof_io = {
  ledger_reads : string list;
  ledger_writes : string list;
  witness_callbacks : string list;
}
val empty_proof_io : proof_io
val merge_proof_io : proof_io -> proof_io -> proof_io
val ledger_write_for_expr :
  (string, 'a) Hashtbl.t ->
  Midnight_ir.expression -> string list
val proof_io_of_expr :
  (string, 'a) Hashtbl.t -> Midnight_ir.expression -> proof_io
val proof_io_of_statement :
  (string, 'a) Hashtbl.t -> Midnight_ir.statement -> proof_io
val proof_io_of_body :
  (string, 'a) Hashtbl.t ->
  Midnight_ir.statement list -> proof_io
val find_compact_row :
  ([> `Assoc of (string * [> `String of String.t ]) list ] as 'a) list ->
  String.t -> 'a option
val boundary_list_field :
  [> `Assoc of ('a * [> `List of 'b list ]) list ] option -> 'a -> 'b list
val return_values_of_circuit :
  Midnight_ir.circuit ->
  Midnight_ir.expression list
val consistent_static_return_occurs_count :
  Midnight_ir.t ->
  Midnight_ir.circuit -> Cabol_common.Ast.integer option
val proof_return_boundary_json :
  ?occurs_count:int ->
  String.t ->
  [> `Assoc of
       (string *
        [> `Bool of bool | `Int of int | `Null | `String of String.t ])
       list ]
val optional_boundary_fields :
  'a list -> [> `Assoc of ('a * ([> `Null ] as 'b)) list ] -> ('a * 'b) list
val local_proof_boundary_name_fields :
  [> `Assoc of (string * ([> `Null ] as 'a)) list ] -> (string * 'a) list
val local_proof_input_row :
  input_kind:'a ->
  failure_phase:'a ->
  ([> `Assoc of (string * 'b) list | `Bool of bool | `Null | `String of 'a ]
   as 'b) ->
  [> `Assoc of (string * 'b) list ]
val local_proof_witness_return_row :
  ([> `Assoc of (string * 'a) list
    | `Bool of bool
    | `Null
    | `String of String.t ]
   as 'a) ->
  [> `Assoc of (string * 'a) list ]
val local_proof_output_row :
  output_kind:string ->
  ([> `Assoc of (string * 'a) list | `Null | `String of string ] as 'a) ->
  [> `Assoc of (string * 'a) list ]
val local_proof_return_output_json :
  String.t ->
  ([> `Bool of bool | `Int of int | `Null | `String of String.t ] as 'a) ->
  [> `Assoc of (string * 'a) list ]
val local_proof_inputs_json :
  ?map_lookup_evidence:([> `Assoc of
                             (string *
                              ([> `Assoc of (string * 'b) list
                                | `Bool of bool
                                | `Null
                                | `String of String.t ]
                               as 'b))
                             list ]
                        as 'a)
                       list ->
  'b list ->
  'b list ->
  'b list ->
  [> `Assoc of (string * [> `Int of int | `List of 'a list ]) list ]
val local_proof_outputs_json :
  ?ledger_write_events:([> `Assoc of
                             (string *
                              ([> `Assoc of (string * 'b) list
                                | `Null
                                | `String of string ]
                               as 'b))
                             list ]
                        as 'a)
                       list ->
  String.t ->
  ([> `Bool of bool | `Int of int | `Null | `String of String.t ] as 'c) ->
  'b list ->
  [> `Assoc of
       (string *
        [> `Assoc of (string * 'c) list | `Int of int | `List of 'a list ])
       list ]
val proof_plan_circuit_json :
  Midnight_ir.t ->
  (string, 'a) Hashtbl.t ->
  String.t list ->
  [> `Assoc of
       (string *
        ([> `Assoc of
              (string *
               [> `Assoc of
                    (string *
                     [> `Assoc of
                          (string *
                           [> `Bool of bool
                            | `Int of Cabol_common.Ast.integer
                            | `Null
                            | `String of String.t ])
                          list
                      | `Bool of bool
                      | `Int of int
                      | `Null
                      | `String of String.t ])
                    list
                | `Bool of bool
                | `Int of Cabol_common.Ast.integer
                | `List of
                    ([> `Assoc of (string * 'c) list
                      | `Bool of bool
                      | `Null
                      | `String of String.t ]
                     as 'c)
                    list
                | `Null
                | `String of String.t ])
              list
          | `Bool of bool
          | `Int of int
          | `List of 'c list
          | `Null
          | `String of Cabol_common.Ast.identifier ]
         as 'b))
       list ]
  option ->
  Midnight_ir.circuit -> [> `Assoc of (string * 'b) list ]
val proof_plan_circuit_rows :
  Midnight_ir.t ->
  [> `Assoc of
       (string *
        [> `Assoc of
             (string *
              [> `Assoc of
                   (string *
                    [> `Assoc of
                         (string *
                          [> `Bool of bool
                           | `Int of Cabol_common.Ast.integer
                           | `Null
                           | `String of String.t ])
                         list
                     | `Bool of bool
                     | `Int of int
                     | `Null
                     | `String of String.t ])
                   list
               | `Bool of bool
               | `Int of Cabol_common.Ast.integer
               | `List of Yojson.Safe.t list
               | `Null
               | `String of String.t ])
             list
         | `Bool of bool
         | `Int of Cabol_common.Ast.integer
         | `List of Yojson.Safe.t list
         | `Null
         | `String of Cabol_common.Ast.identifier ])
       list ]
  list
val proof_surface_summary_json :
  [> `Assoc of (string * [> `String of String.t ]) list ] list ->
  [> `Assoc of (string * [> `List of [> `String of String.t ] list ]) list ]
val aggregate_proof_surface :
  [> `Assoc of (string * [> `String of string ]) list ] list -> string
val proof_plan_json_of_rows :
  proof_circuit_names:'a list ->
  ([> `Assoc of (string * [> `String of String.t ]) list | `String of 'a ]
   as 'b)
  list ->
  [> `Assoc of
       (string *
        [> `Assoc of
             (string * [> `List of [> `String of String.t ] list ]) list
         | `Int of int
         | `List of 'b list ])
       list ]
val proof_plan_json :
  Midnight_ir.t ->
  [> `Assoc of
       (string *
        [> `Assoc of
             (string * [> `List of [> `String of String.t ] list ]) list
         | `Int of int
         | `List of
             [> `Assoc of
                  (string *
                   [> `Assoc of
                        (string *
                         [> `Assoc of
                              (string *
                               [> `Assoc of
                                    (string *
                                     [> `Bool of bool
                                      | `Int of Cabol_common.Ast.integer
                                      | `Null
                                      | `String of String.t ])
                                    list
                                | `Bool of bool
                                | `Int of int
                                | `Null
                                | `String of String.t ])
                              list
                          | `Bool of bool
                          | `Int of Cabol_common.Ast.integer
                          | `List of Yojson.Safe.t list
                          | `Null
                          | `String of String.t ])
                        list
                    | `Bool of bool
                    | `Int of Cabol_common.Ast.integer
                    | `List of Yojson.Safe.t list
                    | `Null
                    | `String of String.t ])
                  list
              | `String of string ]
             list ])
       list ]
val input_adapter_contract_circuit_json :
  [> `Assoc of
       (string *
        ([> `Assoc of (string * 'a) list | `List of 'b list | `Null ] as 'a))
       list ] ->
  [> `Assoc of (string * 'a) list ]
val input_adapter_contract_json :
  [> `Assoc of
       (string *
        ([> `Assoc of (string * 'a) list | `List of 'b list | `Null ] as 'a))
       list ]
  list ->
  [> `Assoc of
       (string *
        [> `Assoc of (string * [> `String of string ]) list
         | `Int of int
         | `List of [> `Assoc of (string * 'a) list ] list
         | `String of string ])
       list ]
val source_span_json :
  'a ->
  Cabol_common.Ast.loc ->
  [> `Assoc of
       (string *
        [> `Assoc of (string * [> `Int of int | `String of string ]) list
         | `String of 'a ])
       list ]
val statement_source_spans :
  Midnight_ir.statement ->
  [> `Assoc of
       (string *
        [> `Assoc of (string * [> `Int of int | `String of string ]) list
         | `String of string ])
       list ]
  list
val contract_reject_human_message : string -> string option -> string
val contract_reject_machine_diagnostic :
  contract_name:Cabol_common.Ast.identifier ->
  backend_mode:backend_mode ->
  circuit:Midnight_ir.circuit ->
  code:Cabol_common.Ast.identifier ->
  reason:Cabol_common.Ast.identifier option ->
  loc:Cabol_common.Ast.loc ->
  [> `Assoc of
       (string *
        [> `Assoc of
             (string *
              [> `Assoc of
                   (string * [> `Int of int | `String of string ]) list
               | `Int of int
               | `String of Cabol_common.Ast.identifier ])
             list
         | `Bool of bool
         | `Null
         | `String of Cabol_common.Ast.identifier ])
       list ]
val contract_reject_machine_diagnostic_rows :
  contract_name:Cabol_common.Ast.identifier ->
  backend_mode:backend_mode ->
  circuit:Midnight_ir.circuit ->
  Midnight_ir.statement ->
  [> `Assoc of
       (string *
        [> `Assoc of
             (string *
              [> `Assoc of
                   (string * [> `Int of int | `String of string ]) list
               | `Int of int
               | `String of Cabol_common.Ast.identifier ])
             list
         | `Bool of bool
         | `Null
         | `String of Cabol_common.Ast.identifier ])
       list ]
  list
val contract_interface_circuit_machine_diagnostics :
  contract_name:Cabol_common.Ast.identifier ->
  backend_mode:backend_mode ->
  Midnight_ir.circuit ->
  [> `Assoc of
       (string *
        [> `Assoc of
             (string *
              [> `Assoc of
                   (string * [> `Int of int | `String of string ]) list
               | `Int of int
               | `String of Cabol_common.Ast.identifier ])
             list
         | `Bool of bool
         | `Null
         | `String of Cabol_common.Ast.identifier ])
       list ]
  list
val rejection_interface_rows :
  contract_name:Cabol_common.Ast.identifier ->
  backend_mode:backend_mode ->
  circuit:Midnight_ir.circuit ->
  Midnight_ir.statement ->
  [> `Assoc of
       (string *
        [> `Assoc of (string * [> `Int of int | `String of string ]) list
         | `Int of int
         | `List of
             [> `Assoc of
                  (string *
                   [> `Assoc of
                        (string *
                         [> `Assoc of
                              (string * [> `Int of int | `String of string ])
                              list
                          | `Int of int
                          | `String of Cabol_common.Ast.identifier ])
                        list
                    | `Bool of bool
                    | `Null
                    | `String of Cabol_common.Ast.identifier ])
                  list ]
             list
         | `Null
         | `String of string ])
       list ]
  list
val return_statement_interface_rows :
  Midnight_ir.statement ->
  [> `Assoc of
       (string *
        [> `Assoc of (string * [> `Int of int | `String of string ]) list
         | `String of string ])
       list ]
  list
val return_convention : String.t -> string
val return_interface_json :
  Midnight_ir.circuit ->
  [> `Assoc of
       (string *
        ([> `List of
              [> `Assoc of
                   (string *
                    [> `Assoc of
                         (string * [> `Int of int | `String of string ]) list
                     | `String of string ])
                   list ]
              list
          | `Null
          | `String of string ]
         as 'a))
       list ] ->
  [> `Assoc of (string * 'a) list ]
val contract_interface_circuit_json :
  contract_name:Cabol_common.Ast.identifier ->
  backend_mode:backend_mode ->
  Midnight_ir.circuit ->
  [> `Assoc of
       (string *
        ([> `Assoc of (string * 'a) list
          | `Int of int
          | `List of
              ([> `Assoc of (string * 'b) list
                | `Bool of bool
                | `Int of int
                | `List of
                    [> `Assoc of
                         (string *
                          [> `Assoc of
                               (string *
                                [> `Assoc of
                                     (string *
                                      [> `Int of int | `String of string ])
                                     list
                                 | `Int of int
                                 | `String of Cabol_common.Ast.identifier ])
                               list
                           | `Bool of bool
                           | `Null
                           | `String of Cabol_common.Ast.identifier ])
                         list ]
                    list
                | `Null
                | `String of String.t ]
               as 'b)
              list
          | `Null
          | `String of Cabol_common.Ast.identifier ]
         as 'a))
       list ] ->
  [> `Assoc of (string * 'a) list ]
val contract_interface_json :
  backend_mode:backend_mode ->
  Midnight_ir.t ->
  [> `Assoc of
       (string *
        ([> `Assoc of (string * 'a) list
          | `Bool of bool
          | `Int of int
          | `List of
              ([> `Assoc of (string * 'b) list
                | `Bool of bool
                | `Int of int
                | `List of
                    [> `Assoc of
                         (string *
                          [> `Assoc of
                               (string *
                                [> `Assoc of
                                     (string *
                                      [> `Int of int | `String of string ])
                                     list
                                 | `Int of int
                                 | `String of Cabol_common.Ast.identifier ])
                               list
                           | `Bool of bool
                           | `Null
                           | `String of Cabol_common.Ast.identifier ])
                         list ]
                    list
                | `Null
                | `String of String.t ]
               as 'b)
              list
          | `Null
          | `String of Cabol_common.Ast.identifier ]
         as 'a))
       list ]
  list ->
  [> `Assoc of
       (string *
        [> `Assoc of
             (string * [> `List of [> `String of String.t ] list ]) list
         | `Bool of bool
         | `Int of int
         | `List of [> `Assoc of (string * 'a) list ] list
         | `String of Cabol_common.Ast.identifier ])
       list ]
val declaration_abi_json :
  Midnight_ir.declaration ->
  [> `Assoc of
       (string *
        [> `Assoc of
             (string *
              [> `Assoc of
                   (string *
                    [> `Bool of bool
                     | `Int of int
                     | `Null
                     | `String of string ])
                   list
               | `String of string ])
             list
         | `Bool of bool
         | `Int of int
         | `List of [> `String of Cabol_common.Ast.identifier ] list
         | `Null
         | `String of Cabol_common.Ast.identifier ])
       list ]
val host_calls_of_statement :
  Midnight_ir.statement ->
  (string * string * Midnight_ir.expression list *
   string list * Midnight_ir.expression option *
   Cabol_common.Ast.loc)
  list
val expression_type :
  Midnight_ir.t ->
  Midnight_ir.expression -> string
val expression_usage :
  Midnight_ir.t ->
  Midnight_ir.expression -> Cabol_common.Ast.usage option
val expression_abi_json :
  ?compact_type:String.t ->
  Midnight_ir.t ->
  Midnight_ir.expression ->
  [> `Assoc of
       (string *
        [> `Bool of bool | `Int of int | `Null | `String of String.t ])
       list ]
val expression_abi_jsons :
  Midnight_ir.t ->
  Midnight_ir.expression list ->
  String.t list ->
  [> `Assoc of
       (string *
        [> `Bool of bool | `Int of int | `Null | `String of String.t ])
       list ]
  list
val return_occurs_count_abi_fields :
  Midnight_ir.t ->
  Midnight_ir.circuit ->
  (string * [> `Int of Cabol_common.Ast.integer ]) list
val entry_abi_json :
  Midnight_ir.t ->
  Midnight_ir.circuit ->
  [> `Assoc of
       (string *
        [> `Bool of bool
         | `Int of Cabol_common.Ast.integer
         | `List of
             [> `Assoc of
                  (string *
                   [> `Assoc of
                        (string *
                         [> `Assoc of
                              (string *
                               [> `Bool of bool
                                | `Int of int
                                | `Null
                                | `String of string ])
                              list
                          | `String of string ])
                        list
                    | `Bool of bool
                    | `Int of int
                    | `List of
                        [> `String of Cabol_common.Ast.identifier ] list
                    | `Null
                    | `String of Cabol_common.Ast.identifier ])
                  list ]
             list
         | `Null
         | `String of Cabol_common.Ast.identifier ])
       list ]
val witness_callback_abi_json :
  Midnight_ir.t ->
  string * string * Midnight_ir.expression list *
  String.t list * Midnight_ir.expression option * 'a ->
  [> `Assoc of
       (string *
        [> `Assoc of
             (string *
              [> `Bool of bool | `Int of int | `Null | `String of String.t ])
             list
         | `Bool of bool
         | `Int of int
         | `List of
             [> `Assoc of
                  (string *
                   [> `Bool of bool
                    | `Int of int
                    | `Null
                    | `String of String.t ])
                  list ]
             list
         | `Null
         | `String of string ])
       list ]
val unique_witness_calls :
  ('a * 'b * 'c * 'd * 'e * 'f) list -> ('a * 'b * 'c * 'd * 'e * 'f) list
val abi_manifest_json :
  Midnight_ir.t ->
  [> `Assoc of
       (string *
        [> `Int of int
         | `List of
             [> `Assoc of
                  (string *
                   [> `Assoc of
                        (string *
                         [> `Assoc of
                              (string *
                               [> `Bool of bool
                                | `Int of int
                                | `Null
                                | `String of string ])
                              list
                          | `Bool of bool
                          | `Int of int
                          | `Null
                          | `String of String.t ])
                        list
                    | `Bool of bool
                    | `Int of Cabol_common.Ast.integer
                    | `List of
                        [> `Assoc of
                             (string *
                              [> `Assoc of
                                   (string *
                                    [> `Assoc of
                                         (string *
                                          [> `Bool of bool
                                           | `Int of int
                                           | `Null
                                           | `String of string ])
                                         list
                                     | `String of string ])
                                   list
                               | `Bool of bool
                               | `Int of int
                               | `List of
                                   [> `String of Cabol_common.Ast.identifier
                                   ] list
                               | `Null
                               | `String of Cabol_common.Ast.identifier ])
                             list
                         | `String of Cabol_common.Ast.identifier ]
                        list
                    | `Null
                    | `String of Cabol_common.Ast.identifier ])
                  list ]
             list
         | `String of string ])
       list ]
val midnight_abi_json :
  backend_mode:backend_mode ->
  Midnight_ir.t ->
  [> `Assoc of
       (string *
        [> `Assoc of
             (string *
              [> `Assoc of
                   (string *
                    [> `List of [> `String of String.t ] list
                     | `String of string ])
                   list
               | `Bool of bool
               | `Int of int
               | `List of
                   [> `Assoc of
                        (string *
                         ([> `Assoc of (string * 'a) list
                           | `Bool of bool
                           | `Int of Cabol_common.Ast.integer
                           | `List of Yojson.Safe.t list
                           | `Null
                           | `String of Cabol_common.Ast.identifier ]
                          as 'a))
                        list
                    | `String of String.t ]
                   list
               | `String of Cabol_common.Ast.identifier ])
             list
         | `Bool of bool
         | `Int of int
         | `Null
         | `String of Cabol_common.Ast.identifier ])
       list ]
val midnight_abi :
  backend_mode:backend_mode -> Midnight_ir.t -> string
val toolchain_manifest :
  ?tool:'a ->
  ?command:'a ->
  ?exit_code:'b ->
  ?generated:([> `Int of 'b | `String of 'a ] as 'c) ->
  ?version_probes:'c -> status:'a -> 'a -> [> `Assoc of (string * 'c) list ]
val toolchain_report :
  ?tool:string ->
  ?command:string ->
  ?exit_code:int ->
  ?generated:Yojson.Safe.t ->
  ?version_probes:Yojson.Safe.t ->
  ?diagnostic:Midnight_ir.diagnostic ->
  status:string -> string -> toolchain_report
val compact_success_diagnostic :
  string -> Midnight_ir.diagnostic
val compactc_success_diagnostic :
  string -> Midnight_ir.diagnostic
val toolchain_failure_diagnostic :
  string -> Midnight_ir.diagnostic
val process_exit_code : Unix.process_status -> int option
val process_status_name : string -> Unix.process_status -> string
val read_channel : in_channel -> string
val version_probe_json :
  string ->
  [> `Assoc of (string * [> `Int of int | `Null | `String of string ]) list ]
val toolchain_version_probes_json :
  tool:string ->
  string ->
  [> `Assoc of
       (string *
        [> `Assoc of
             (string * [> `Int of int | `Null | `String of string ]) list ])
       list ]
val parse_version_components : string -> int list option
val compare_version_components : int list -> int list -> int
val successful_probe_value :
  'a ->
  [> `Assoc of
       ('a * [> `Assoc of (string * [> `String of string ]) list ]) list ] ->
  string option
val compact_language_compatibility_problem :
  [> `Assoc of
       (string * [> `Assoc of (string * [> `String of string ]) list ]) list
  ] -> string option
val failed_toolchain_report :
  tool:string ->
  command:string ->
  ?exit_code:int ->
  output_dir:string ->
  ?version_probes:Yojson.Safe.t -> string -> toolchain_report
val preflight_toolchain_report :
  tool:string ->
  command:string ->
  output_dir:string ->
  version_probes:Yojson.Safe.t -> toolchain_report option
val successful_toolchain_report :
  tool:string ->
  command:string ->
  output_dir:string ->
  exit_code:int ->
  proof_circuits:string list ->
  contract_info_names:string list ->
  version_probes:Yojson.Safe.t ->
  success_message:string ->
  success_diagnostic:(string -> Midnight_ir.diagnostic) ->
  toolchain_report
val compact_success_message :
  tool_name:string -> requires_proof_artifacts:bool -> string
val run_compact_command :
  exe:string ->
  compact_file:string ->
  output_dir:string ->
  proof_circuits:string list ->
  contract_info_names:string list -> toolchain_report
val run_compactc_command :
  exe:string ->
  compact_file:string ->
  output_dir:string ->
  proof_circuits:string list ->
  contract_info_names:string list -> toolchain_report
val selected_toolchain_command :
  compact_tool:string option ->
  compactc_tool:string option ->
  [> `Compact of string | `Compactc of string ] option
val run_toolchain :
  compact_tool:string option ->
  compactc_tool:string option ->
  compact_file:string ->
  output_dir:string ->
  proof_circuits:string list ->
  contract_info_names:string list -> toolchain_report
val diagnostic_machine_phase :
  Midnight_ir.diagnostic -> string
val diagnostic_machine_rows :
  contract_name:string ->
  backend_mode:backend_mode ->
  Midnight_ir.diagnostic list ->
  [> `Assoc of
       (string *
        [> `Assoc of
             (string *
              [> `Assoc of
                   (string * [> `Int of int | `String of string ]) list
               | `Int of int
               | `String of string ])
             list
         | `String of string ])
       list ]
  list
val diagnostics_json :
  contract_name:string ->
  backend_mode:backend_mode ->
  Midnight_ir.diagnostic list -> string
val diagnostics_have_errors :
  Midnight_ir.diagnostic list -> bool
val skipped_for_ir_errors : Midnight_ir.diagnostic
val skipped_for_ir_errors_report : toolchain_report
val not_requested_report : toolchain_report
val experimental_handoff_toolchain_report : toolchain_report
val official_direct_unavailable_message : string
val official_direct_unavailable_diagnostic :
  Midnight_ir.diagnostic
val official_direct_toolchain_report : toolchain_report
val official_direct_success_message : string
val official_direct_success_diagnostic :
  Midnight_ir.diagnostic
val official_direct_success_toolchain_report : toolchain_report
val backend_mode_diagnostics :
  backend_mode -> Midnight_ir.diagnostic list
val diagnostic_of_validation_error :
  Frontend_validator.validation_error ->
  Midnight_ir.diagnostic
val frontend_validation_diagnostics :
  Cabol_common.Ast.program -> Midnight_ir.diagnostic list
val count_diagnostics :
  Midnight_ir.severity ->
  Midnight_ir.diagnostic list -> int
val backend_mode_to_yojson :
  ?official_direct_success:bool ->
  backend_mode ->
  [> `Assoc of (string * [> `Bool of bool | `String of string ]) list ]
val backend_mode_consistency_json :
  official_direct_success:bool ->
  backend_mode:backend_mode ->
  raw_zkir_emitted:bool ->
  [> `Assoc of
       (string *
        [> `Bool of bool
         | `Int of int
         | `List of [> `String of string ] list
         | `Null
         | `String of string ])
       list ]
val official_direct_backend_readiness_json :
  ?official_proof_tool_lifecycle:official_proof_tool_lifecycle_result ->
  ?official_proof_runner_status:string ->
  ?official_proof_runner_failures:string list ->
  ?official_direct_success:bool ->
  backend_mode:backend_mode ->
  [> `Assoc of
       (string *
        ([> `Assoc of
              (string *
               [> `Assoc of
                    (string *
                     [> `Assoc of (string * [> `String of string ]) list
                      | `Int of int
                      | `List of
                          [> `Assoc of
                               (string *
                                [> `List of [> `String of string ] list
                                 | `String of string ])
                               list
                           | `String of string ]
                          list
                      | `String of string ])
                    list
                | `Int of int
                | `List of
                    [> `Assoc of
                         (string *
                          [> `List of [> `String of string ] list
                           | `String of string ])
                         list
                     | `String of string ]
                    list
                | `String of string ])
              list
          | `Bool of bool
          | `Int of int
          | `List of [> `String of string ] list
          | `Null
          | `String of string ]
         as 'a))
       list ] ->
  [> `Assoc of (string * 'a) list ]
val artifact_manifest_json :
  ir:Midnight_ir.t ->
  output_dir:string ->
  toolchain:toolchain_report ->
  backend_mode:backend_mode ->
  official_proof_tool_config:official_proof_tool_config ->
  official_serializer_tool_config:official_serializer_tool_config ->
  official_serializer_external_validation:Yojson.Safe.t ->
  official_serializer_promotion:official_serializer_promotion_result ->
  official_proof_tool_lifecycle:official_proof_tool_lifecycle_result option ->
  official_proof_runner_contract:official_proof_runner_contract_result ->
  official_direct_success:bool ->
  direct_zkir_rendered_artifacts:direct_zkir_rendered_artifacts ->
  direct_zkir_sidecar_files:direct_zkir_sidecar_files ->
  Midnight_ir.diagnostic list ->
  [> `Assoc of (string * Yojson.Safe.t) list ]
val artifact_manifest :
  ir:Midnight_ir.t ->
  output_dir:string ->
  toolchain:toolchain_report ->
  backend_mode:backend_mode ->
  official_proof_tool_config:official_proof_tool_config ->
  official_serializer_tool_config:official_serializer_tool_config ->
  official_serializer_external_validation:Yojson.Safe.t ->
  official_serializer_promotion:official_serializer_promotion_result ->
  official_proof_tool_lifecycle:official_proof_tool_lifecycle_result option ->
  official_proof_runner_contract:official_proof_runner_contract_result ->
  official_direct_success:bool ->
  direct_zkir_rendered_artifacts:direct_zkir_rendered_artifacts ->
  direct_zkir_sidecar_files:direct_zkir_sidecar_files ->
  Midnight_ir.diagnostic list -> string
val proof_artifact_index_json :
  ir:Midnight_ir.t ->
  output_dir:string ->
  toolchain:toolchain_report ->
  backend_mode:backend_mode ->
  official_proof_tool_config:official_proof_tool_config ->
  official_serializer_tool_config:official_serializer_tool_config ->
  official_serializer_pin:Direct_zkir_emit.official_serializer_pin
                          option ->
  official_serializer_external_validation:Yojson.Safe.t ->
  official_serializer_promotion:official_serializer_promotion_result ->
  official_proof_tool_lifecycle:official_proof_tool_lifecycle_result option ->
  official_proof_runner_contract:official_proof_runner_contract_result ->
  official_direct_success:bool ->
  direct_zkir_rendered_artifacts:direct_zkir_rendered_artifacts ->
  direct_zkir_sidecar_files:direct_zkir_sidecar_files ->
  [> `Assoc of (string * Yojson.Safe.t) list ]
val proof_artifact_index :
  ir:Midnight_ir.t ->
  output_dir:string ->
  toolchain:toolchain_report ->
  backend_mode:backend_mode ->
  official_proof_tool_config:official_proof_tool_config ->
  official_serializer_tool_config:official_serializer_tool_config ->
  official_serializer_pin:Direct_zkir_emit.official_serializer_pin
                          option ->
  official_serializer_external_validation:Yojson.Safe.t ->
  official_serializer_promotion:official_serializer_promotion_result ->
  official_proof_tool_lifecycle:official_proof_tool_lifecycle_result option ->
  official_proof_runner_contract:official_proof_runner_contract_result ->
  official_direct_success:bool ->
  direct_zkir_rendered_artifacts:direct_zkir_rendered_artifacts ->
  direct_zkir_sidecar_files:direct_zkir_sidecar_files -> string
val compile_ir_to_directory :
  ?invoke_toolchain:bool ->
  ?backend_mode:backend_mode ->
  ?compact_tool:string ->
  ?compactc_tool:string ->
  ?managed_reference_root:String.t ->
  ?official_proof_tool_config:official_proof_tool_config ->
  ?official_proof_runner_config:official_proof_runner_config ->
  ?official_serializer_tool_config:official_serializer_tool_config ->
  ?official_serializer_pin:Direct_zkir_emit.official_serializer_pin ->
  output_dir:String.t -> Midnight_ir.t -> compile_result
val compile_to_directory :
  ?invoke_toolchain:bool ->
  ?backend_mode:backend_mode ->
  ?compact_tool:string ->
  ?compactc_tool:string ->
  ?managed_reference_root:String.t ->
  ?official_proof_tool_config:official_proof_tool_config ->
  ?official_proof_runner_config:official_proof_runner_config ->
  ?official_serializer_tool_config:official_serializer_tool_config ->
  ?official_serializer_pin:Direct_zkir_emit.official_serializer_pin ->
  output_dir:String.t -> Cabol_common.Ast.program -> compile_result
val has_errors : compile_result -> bool
