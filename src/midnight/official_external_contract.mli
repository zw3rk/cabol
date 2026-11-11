(** Frozen public identifiers for the selected official Midnight toolchain.

    The values and their inferred JSON types are kept explicit so adding this
    interface does not narrow the installed API. *)

val target : string
val decision_format : string
val decision_status : string
val selected_channel : string
val selected_ledger : string
val selected_ledger_package : string
val selected_ledger_package_version : string
val selected_runtime_family : string
val selected_source_repository : string
val selected_source_uri : string
val selected_source_repository_ref : string
val selected_content_digest : string
val selected_zkir_crate : string
val selected_zkir_crate_version : string
val selected_ir_source_format : string
val selected_instruction_set_version : string
val selected_serializer_contract : string
val selected_serializer_contract_version : string
val selected_proof_tool_contract : string
val selected_proof_runner_contract : string
val selected_proof_contract_version : string
val selected_serializer_binary_tool_name : string
val selected_proof_tool_binary_tool_name : string
val selected_proof_runner_binary_tool_name : string
type era = V2_ledger8 | V3_ledger9
val pre_release_channel : string
val pre_release_ledger : string
val pre_release_zkir_crate_version : string
val pre_release_observed_in : string
val pre_release_selection_status : string
val v9_selected_zkir_crate_version : string
val v9_selected_zkir_crate_versions : string list
val v9_ledger_package : string
val v9_ledger_package_version : string
val v9_ledger_package_versions : string list
val v9_runtime_family : string
val v9_runtime_version : string
val v9_ir_source_format : string
val v9_ir_source_tag : string
val v9_ir_instruction_tag : string
val v9_compact_version : string
val v9_era_descriptor_json : Yojson.Safe.t
val pre_release_observation_json : Yojson.Safe.t
val era_descriptor_json : era -> Yojson.Safe.t
val supported_zkir_versions : string list
val supported_ledger_versions : string list
val default_zkir_version : string
val default_ledger_version : string
val string_of_era : era -> string
val era_of_zkir_version : string -> era option
val era_of_ledger_version : string -> era option
val is_supported_zkir_version : string -> bool
val is_supported_ledger_version : string -> bool
val v8_tags : string list
val v9_tags : string list
val tags_for_era : era -> string list
val ir_source_tag_for_era : era -> string
val ir_instruction_tag_for_era : era -> string
val eras_compatible : string -> string -> bool
val check_compatible : zkir_version:string -> ledger_version:string -> (era, string) result
type version_selection = {
  sel_zkir_version : string;
  sel_ledger_version : string;
  sel_ir_major : int;
}
val default_version_selection : version_selection
val canonical_zkir_version : string -> string
val canonical_ledger_version : string -> string
val resolve_version_selection :
  ?zkir_version:string ->
  ?ledger_version:string ->
  ?ir_major:int ->
  unit ->
  (version_selection, string) result
val version_selection_of_env :
  ?getenv:(string -> string option) ->
  ?zkir_version:string ->
  ?ledger_version:string ->
  ?ir_major:int ->
  unit ->
  (version_selection, string) result
val version_selection_of_env_exn :
  ?getenv:(string -> string option) ->
  ?zkir_version:string ->
  ?ledger_version:string ->
  ?ir_major:int ->
  unit ->
  version_selection
val retarget_policy : string
val official_success_policy : string
val string_list_json : 'a list -> [> `List of [> `String of 'a ] list ]
val selected_contract_evidence_status : string
val selected_evidence_common_fields : (string * [> `String of string ]) list

val selected_ledger_package_evidence_json :
  [> `Assoc of (string * [> `String of string ]) list ]

val selected_serializer_evidence_json :
  [> `Assoc of
       (string *
        [> `List of [> `String of string ] list | `String of string ])
       list ]

val selected_proof_tool_evidence_json :
  [> `Assoc of
       (string *
        [> `List of [> `String of string ] list | `String of string ])
       list ]

val selected_proof_runner_evidence_json :
  [> `Assoc of
       (string *
        [> `List of [> `String of string ] list | `String of string ])
       list ]

val selected_contract_evidence_json :
  [> `List of
       [> `Assoc of
            (string *
             [> `List of [> `String of string ] list | `String of string ])
            list ]
       list ]

val observed_not_selected_evidence_json :
  [> `List of [> `Assoc of (string * [> `String of string ]) list ] list ]

val decision_json :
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

(** MZK-J-01 (S4 freeze): versioned replay-input + verifier-output schema
    contract. CABOL-defined (authority ["cabol"]). *)
val replay_schema_authority : string
val replay_schema_version : int
val replay_input_schema_format : string
val replay_input_bundle_schema_format : string
val replay_input_schema_version : int
val replay_input_required_top_level_fields : string list
val replay_input_required_sections : string list
val replay_input_digest_fields : string list
val verifier_result_schema_format : string
val verifier_result_schema_version : int
val verifier_result_statuses : string list
val verifier_success_fields : string list
val proof_runner_replay_artifact_schema_format : string
val proof_runner_replay_artifact_schema_version : int
val command_summary_schema_format : string
val command_summary_schema_version : int
val semantic_value_digest_algorithm : string
val semantic_value_digest_match_statuses : string list
val digest_binding_algorithm : string
val digest_binding_fields : string list
val replay_schema_freeze_json : Yojson.Safe.t
