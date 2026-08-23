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
val pre_release_channel : string
val pre_release_ledger : string
val pre_release_zkir_crate_version : string
val pre_release_observed_in : string
val pre_release_selection_status : string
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
