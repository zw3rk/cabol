(** Exact compatibility interface for the installed Midnight module.

    This preserves the complete former inferred surface. *)

val string_list_json : 'a list -> [> `List of [> `String of 'a ] list ]
val assoc : 'a -> [> `Assoc of ('a * 'b) list ] -> 'b option
val assoc_string :
  'a -> [> `Assoc of ('a * [> `String of 'b ]) list ] -> 'b option
val assoc_bool :
  'a -> [> `Assoc of ('a * [> `Bool of 'b ]) list ] -> 'b option
val assoc_int : 'a -> [> `Assoc of ('a * [> `Int of 'b ]) list ] -> 'b option
val assoc_list :
  'a -> [> `Assoc of ('a * [> `List of 'b list ]) list ] -> 'b list
val assoc_string_list :
  'a ->
  [> `Assoc of ('a * [> `List of [> `String of 'b ] list ]) list ] -> 'b list
val bool_field_or_false :
  'a -> [> `Assoc of ('a * [> `Bool of bool ]) list ] -> bool
val opt_string_field : 'a -> 'b option -> ('a * [> `String of 'b ]) list
val opt_json_field : 'a -> 'b option -> ('a * 'b) list
val artifact_size : output_dir:string -> string -> int option
val artifact_digest : output_dir:string -> string -> string option
val artifact_status_json :
  output_dir:string ->
  string ->
  [> `Assoc of
       (string * [> `Bool of bool | `Int of int | `Null | `String of string ])
       list ]
val artifact_nonempty : output_dir:string -> string -> bool
val circuit_path : string -> string -> string
val runtime_reference_paths : string list
val runtime_references_available : output_dir:string -> bool
val proof_reference_json :
  managed_reference_root:string ->
  string ->
  [> `Assoc of
       (string *
        [> `Assoc of
             (string *
              [> `Bool of bool | `Int of int | `Null | `String of string ])
             list
         | `Bool of bool
         | `String of string ])
       list ]
val runtime_reference_json :
  managed_reference_root:string ->
  reference_kind:string ->
  [> `Assoc of
       (string *
        [> `Assoc of
             (string *
              [> `Bool of bool | `Int of int | `Null | `String of string ])
             list
         | `Bool of bool
         | `String of string ])
       list ]
val managed_reference_json :
  managed_reference_root:string ->
  proof_circuits:String.t list ->
  runtime_reference_kind:string ->
  String.t ->
  [> `Assoc of
       (string *
        [> `Assoc of
             (string *
              [> `Bool of bool | `Int of int | `Null | `String of string ])
             list
         | `Bool of bool
         | `String of string ])
       list ]
val build_lookup :
  ([> `Assoc of (string * [> `String of 'b ]) list ] as 'a) list ->
  ('b, 'a) Hashtbl.t
val find_lookup : ('a, 'b) Hashtbl.t -> 'a -> 'b option
val build_file_digest_lookup :
  ('a * 'b * string) list -> ('b, string) Hashtbl.t
val build_file_content_lookup : ('a * 'b * 'c) list -> ('b, 'c) Hashtbl.t
val find_file_digest : ('a, 'b) Hashtbl.t -> 'a option -> 'b option
val find_file_content : ('a, 'b) Hashtbl.t option -> 'a option -> 'b option
val in_memory_artifact_status_json :
  string ->
  string ->
  [> `Assoc of
       (string * [> `Bool of bool | `Int of int | `String of string ]) list ]
val sidecar_status_json :
  ?sidecar_content_lookup:(string, string) Hashtbl.t ->
  output_dir:string ->
  string ->
  [> `Assoc of
       (string * [> `Bool of bool | `Int of int | `Null | `String of string ])
       list ]
val operation_count :
  [> `Assoc of (string * [> `List of 'a list ]) list ] -> int
val expression_count :
  [> `Assoc of (string * [> `List of 'a list ]) list ] -> int
val readiness_json :
  [> `Assoc of
       (string *
        [> `Assoc of (string * [> `Bool of bool | `List of 'a list ]) list
         | `List of 'b list ])
       list ] ->
  [> `Assoc of
       (string * [> `Bool of bool | `Int of int | `List of 'a list ]) list ]
val draft_ready :
  [> `Assoc of (string * [> `Bool of bool ]) list ] option -> bool
val wire_program_ready :
  [> `Assoc of (string * [> `Bool of bool ]) list ] option -> bool
val wire_validation_blocked_statuses : string list
val wire_program_validation_status :
  [> `Assoc of
       (string *
        [> `Assoc of (string * [> `String of string ]) list | `Bool of bool ])
       list ]
  option -> string
val raw_preview_ready :
  [> `Assoc of (string * [> `Bool of bool ]) list ] option -> bool
val raw_encoder_ready :
  [> `Assoc of (string * [> `Bool of bool ]) list ] option -> bool
val raw_encoder_payloads_complete :
  [> `Assoc of
       (string * [> `Assoc of (string * [> `Bool of bool ]) list ]) list ]
  option -> bool
val raw_text_candidate_ready :
  [> `Assoc of (string * [> `Bool of bool ]) list ] option -> bool
val raw_artifact_ready :
  [> `Assoc of (string * [> `Bool of bool ]) list ] option -> bool
val raw_artifact_field :
  'a -> [> `Assoc of ('a * ([> `Null ] as 'b)) list ] option -> 'b
val raw_artifact_validation_bool :
  'a ->
  [> `Assoc of (string * [> `Assoc of ('a * [> `Bool of bool ]) list ]) list
  ] option -> bool
val raw_artifact_list_count :
  'a -> [> `Assoc of ('a * [> `List of 'b list ]) list ] option -> int
val raw_artifact_nested_list_count :
  'a ->
  'b ->
  [> `Assoc of ('a * [> `Assoc of ('b * [> `List of 'c list ]) list ]) list ]
  option -> int
val raw_artifact_public_input_boundary_count :
  [> `Assoc of (string * [> `List of 'a list ]) list ] option -> int
val raw_artifact_ledger_read_boundary_count :
  [> `Assoc of (string * [> `List of 'a list ]) list ] option -> int
val raw_artifact_ledger_write_boundary_count :
  [> `Assoc of (string * [> `List of 'a list ]) list ] option -> int
val raw_artifact_witness_callback_count :
  [> `Assoc of (string * [> `List of 'a list ]) list ] option -> int
val raw_artifact_witness_callback_argument_wire_count :
  [> `Assoc of (string * [> `List of 'a list ]) list ] option -> int
val raw_artifact_witness_callback_return_wire_count :
  [> `Assoc of (string * [> `List of 'a list ]) list ] option -> int
val raw_artifact_witness_storage_wire_count :
  [> `Assoc of (string * [> `List of 'a list ]) list ] option -> int
val raw_artifact_local_proof_entry_argument_count :
  [> `Assoc of
       (string * [> `Assoc of (string * [> `List of 'a list ]) list ]) list ]
  option -> int
val raw_artifact_local_proof_ledger_snapshot_count :
  [> `Assoc of
       (string * [> `Assoc of (string * [> `List of 'a list ]) list ]) list ]
  option -> int
val raw_artifact_local_proof_witness_return_count :
  [> `Assoc of
       (string * [> `Assoc of (string * [> `List of 'a list ]) list ]) list ]
  option -> int
val raw_artifact_local_proof_ledger_write_count :
  [> `Assoc of
       (string * [> `Assoc of (string * [> `List of 'a list ]) list ]) list ]
  option -> int
val raw_artifact_local_proof_return_value_present :
  [> `Assoc of
       (string *
        [> `Assoc of
             (string * [> `Assoc of (string * [> `Bool of bool ]) list ])
             list ])
       list ]
  option -> bool
val raw_artifact_return_boundary_present :
  [> `Assoc of (string * [> `Assoc of 'a ]) list ] option -> bool
val raw_artifact_count :
  count_field:'a ->
  list_field:'a ->
  [> `Assoc of ('a * [> `Int of int | `List of 'b list ]) list ] option ->
  int
val raw_preview_sidecar_status :
  ?sidecar_content_lookup:(string, string) Hashtbl.t ->
  output_dir:string ->
  [> `Assoc of (string * [> `String of string ]) list ] option ->
  [> `Assoc of
       (string * [> `Bool of bool | `Int of int | `Null | `String of string ])
       list ]
  option
val raw_preview_map_sidecar_status :
  ?sidecar_content_lookup:(string, string) Hashtbl.t ->
  output_dir:string ->
  [> `Assoc of (string * [> `String of string ]) list ] option ->
  [> `Assoc of
       (string * [> `Bool of bool | `Int of int | `Null | `String of string ])
       list ]
  option
val raw_preview_program_sidecar_status :
  ?sidecar_content_lookup:(string, string) Hashtbl.t ->
  output_dir:string ->
  [> `Assoc of (string * [> `String of string ]) list ] option ->
  [> `Assoc of
       (string * [> `Bool of bool | `Int of int | `Null | `String of string ])
       list ]
  option
val raw_encoder_sidecar_status :
  ?sidecar_content_lookup:(string, string) Hashtbl.t ->
  output_dir:string ->
  [> `Assoc of (string * [> `String of string ]) list ] option ->
  [> `Assoc of
       (string * [> `Bool of bool | `Int of int | `Null | `String of string ])
       list ]
  option
val raw_text_candidate_sidecar_status :
  ?sidecar_content_lookup:(string, string) Hashtbl.t ->
  output_dir:string ->
  [> `Assoc of (string * [> `String of string ]) list ] option ->
  [> `Assoc of
       (string * [> `Bool of bool | `Int of int | `Null | `String of string ])
       list ]
  option
val raw_text_candidate_map_sidecar_status :
  ?sidecar_content_lookup:(string, string) Hashtbl.t ->
  output_dir:string ->
  [> `Assoc of (string * [> `String of string ]) list ] option ->
  [> `Assoc of
       (string * [> `Bool of bool | `Int of int | `Null | `String of string ])
       list ]
  option
val raw_artifact_sidecar_status :
  ?sidecar_content_lookup:(string, string) Hashtbl.t ->
  output_dir:string ->
  [> `Assoc of (string * [> `String of string ]) list ] option ->
  [> `Assoc of
       (string * [> `Bool of bool | `Int of int | `Null | `String of string ])
       list ]
  option
val raw_artifact_map_sidecar_status :
  ?sidecar_content_lookup:(string, string) Hashtbl.t ->
  output_dir:string ->
  [> `Assoc of (string * [> `String of string ]) list ] option ->
  [> `Assoc of
       (string * [> `Bool of bool | `Int of int | `Null | `String of string ])
       list ]
  option
val opt_assoc_string :
  'a -> [> `Assoc of ('a * [> `String of 'b ]) list ] option -> 'b option
val json_or_null : 'a option -> [> `Null | `String of 'a ]
val bool_json_or_null : 'a option -> [> `Bool of 'a | `Null ]
val assoc_obj :
  'a ->
  [> `Assoc of ('a * [> `Assoc of 'b ]) list ] -> [> `Assoc of 'b ] option
val reference_kind :
  [> `Assoc of (string * [> `String of string ]) list ] -> string
val boundary_has_witness_callbacks :
  [> `Assoc of (string * [> `List of 'a list ]) list ] option -> bool
val runtime_reference_kind_for_boundary :
  [> `Assoc of (string * [> `List of 'a list ]) list ] option -> string
type managed_reference_provenance = {
  provenance : string;
  trust_status : string;
  release_eligible : bool;
  release_blocker : string;
}
val managed_reference_provenance :
  output_dir:String.t ->
  managed_reference_root:String.t ->
  [> `Assoc of (string * [> `String of String.t ]) list ] ->
  managed_reference_provenance
val managed_reference_provenance_json :
  managed_reference_provenance ->
  [> `Assoc of (string * [> `Bool of bool | `String of string ]) list ]
val nested_content_digest :
  'a ->
  [> `Assoc of ('a * [> `Assoc of (string * [> `String of 'b ]) list ]) list
  ] -> 'b option
val comparison_result :
  required_for_proof:bool ->
  byte_comparison_available:bool ->
  runtime_comparison_available:bool ->
  direct_raw_artifact_matches_managed_text_zkir:bool option -> string
val comparison_machine_code_and_message :
  comparison_state:string ->
  comparison_result:string -> (string * string) option
val comparison_machine_diagnostics :
  ?extra_location_fields:(string *
                          ([> `Bool of 'b | `Null | `String of string ] as 'a))
                         list ->
  compact_name:string ->
  source_name:'a ->
  comparison_state:string ->
  comparison_result:string ->
  comparison_kind:string ->
  direct_artifact_kind:string ->
  managed_reference_kind:string ->
  required_for_proof:'b ->
  direct_digest:string option ->
  managed_digest:string option ->
  unit ->
  [> `Assoc of
       (string * [> `Assoc of (string * 'a) list | `String of string ]) list
  ] list
val sidecar_matches_digest :
  digest_field:'a ->
  [> `Assoc of ('a * [> `String of String.t ]) list ] option ->
  [> `Assoc of (string * [> `String of String.t ]) list ] option -> bool
val digest_matches_sidecar :
  String.t option ->
  [> `Assoc of (string * [> `String of String.t ]) list ] option -> bool
val reference_available :
  [> `Assoc of (string * [> `Bool of bool ]) list ] -> bool
val instruction_mapping_rows :
  ([> `Assoc of (string * [> `String of string ]) list ] as 'a) list ->
  'a list
val payload_digest_pair :
  [> `Assoc of (string * [> `String of String.t ]) list ] ->
  (String.t * String.t) option
val payload_digest_sequence :
  [> `Assoc of (string * [> `String of String.t ]) list ] list ->
  (String.t * String.t) list
val payload_digest_sequence_json :
  ('a * 'b) list -> [> `List of [> `String of 'a ] list ]
val payload_digests_complete :
  [> `Assoc of (string * [> `String of String.t ]) list ] list -> bool
val payload_digest_matches_payload :
  [> `Assoc of
       (string *
        [> `Assoc of (string * Yojson.Safe.t) list | `String of String.t ])
       list ] ->
  bool
val payload_digests_match_payloads :
  [> `Assoc of
       (string *
        [> `Assoc of (string * Yojson.Safe.t) list | `String of String.t ])
       list ]
  list -> bool
val payload_digest_sequences_match : 'a list list -> bool
val source_instruction_ref_fingerprint :
  [> `Assoc of
       (string * [> `Assoc of (string * [> `String of String.t ]) list ])
       list ] ->
  (String.t * String.t * String.t * String.t) option
val wire_program_source_instruction_fingerprint :
  source_wire_program:String.t ->
  [> `Assoc of
       (string *
        [> `Assoc of (string * Yojson.Safe.t) list | `String of String.t ])
       list ] ->
  (String.t * String.t * String.t * String.t) option
val source_instruction_ref_sequence :
  [> `Assoc of
       (string * [> `Assoc of (string * [> `String of String.t ]) list ])
       list ]
  list -> (String.t * String.t * String.t * String.t) list
val wire_program_source_instruction_ref_sequence :
  source_wire_program:String.t ->
  [> `Assoc of
       (string *
        [> `Assoc of (string * Yojson.Safe.t) list | `String of String.t ])
       list ]
  list -> (String.t * String.t * String.t * String.t) list
val source_instruction_ref_sequence_json :
  ('a * 'a * 'a * 'a) list ->
  [> `List of [> `Assoc of (string * [> `String of 'a ]) list ] list ]
val source_instruction_refs_complete :
  [> `Assoc of
       (string * [> `Assoc of (string * [> `String of String.t ]) list ])
       list ]
  list -> bool
val source_instruction_ref_sequences_match : 'a list list -> bool
val comparison_state :
  eligible:bool ->
  draft_ready:bool ->
  wire_program_ready:bool ->
  wire_program_validation_status:string ->
  raw_preview_ready:bool ->
  raw_encoder_ready:bool ->
  raw_text_candidate_ready:bool ->
  raw_artifact_ready:bool ->
  direct_sidecars_match_digests:bool ->
  direct_payload_digest_integrity:bool ->
  direct_source_instruction_ref_integrity:bool ->
  reference_available:bool -> required_for_proof:bool -> string
val eligible_circuit_json :
  output_dir:string ->
  managed_reference_root:String.t ->
  managed_reference_provenance:managed_reference_provenance ->
  proof_circuits:String.t list ->
  source_wire_program:String.t ->
  draft_lookup:(String.t, Yojson.Safe.t) Hashtbl.t ->
  boundary_lookup:(String.t, Yojson.Safe.t) Hashtbl.t ->
  wire_program_lookup:(String.t, Yojson.Safe.t) Hashtbl.t ->
  encoder_input_lookup:(String.t, Yojson.Safe.t) Hashtbl.t ->
  raw_preview_lookup:(String.t, Yojson.Safe.t) Hashtbl.t ->
  raw_encoder_lookup:(String.t, Yojson.Safe.t) Hashtbl.t ->
  raw_text_candidate_lookup:(String.t, Yojson.Safe.t) Hashtbl.t ->
  raw_artifact_lookup:(String.t, Yojson.Safe.t) Hashtbl.t ->
  raw_preview_map_digest_lookup:(String.t, String.t) Hashtbl.t ->
  raw_preview_program_digest_lookup:(String.t, String.t) Hashtbl.t ->
  raw_encoder_digest_lookup:(String.t, String.t) Hashtbl.t ->
  raw_text_candidate_map_digest_lookup:(String.t, String.t) Hashtbl.t ->
  raw_artifact_digest_lookup:(String.t, String.t) Hashtbl.t ->
  raw_artifact_map_digest_lookup:(String.t, String.t) Hashtbl.t ->
  ?sidecar_content_lookup:(String.t, string) Hashtbl.t ->
  [> `Assoc of (string * Yojson.Safe.t) list ] ->
  [> `Assoc of (string * Yojson.Safe.t) list ]
val skipped_circuit_json :
  proof_circuits:String.t list ->
  boundary_lookup:(String.t,
                   [> `Assoc of (string * 'a) list
                    | `Bool of bool
                    | `Int of int
                    | `List of
                        [> `Assoc of
                             (string *
                              [> `Assoc of (string * 'a) list
                               | `String of string ])
                             list ]
                        list
                    | `Null
                    | `String of String.t ]
                   as 'a)
                  Hashtbl.t ->
  draft_skipped_lookup:(String.t, [> `Assoc of (string * 'a) list ])
                       Hashtbl.t ->
  wire_skipped_lookup:(String.t, [> `Assoc of (string * 'a) list ]) Hashtbl.t ->
  encoder_skipped_lookup:(String.t, [> `Assoc of (string * 'a) list ])
                         Hashtbl.t ->
  raw_preview_skipped_lookup:(String.t, [> `Assoc of (string * 'a) list ])
                             Hashtbl.t ->
  raw_encoder_skipped_lookup:(String.t, [> `Assoc of (string * 'a) list ])
                             Hashtbl.t ->
  raw_text_candidate_skipped_lookup:(String.t,
                                     [> `Assoc of (string * 'a) list ])
                                    Hashtbl.t ->
  raw_artifact_skipped_lookup:(String.t, [> `Assoc of (string * 'a) list ])
                              Hashtbl.t ->
  [> `Assoc of (string * 'a) list ] -> [> `Assoc of (string * 'a) list ]
val top_status :
  [> `Assoc of (string * [> `String of String.t ]) list ] list ->
  'a list -> String.t
val row_bool_field :
  'a -> [> `Assoc of ('a * [> `Bool of bool ]) list ] -> bool
val row_string_field :
  'a -> [> `Assoc of ('a * [> `String of 'b ]) list ] -> 'b option
val row_int_field : 'a -> [> `Assoc of ('a * [> `Int of int ]) list ] -> int
val row_list_field :
  'a -> [> `Assoc of ('a * [> `List of 'b list ]) list ] -> 'b list
val count_rows : ('a -> bool) -> 'a list -> int
val sum_row_int :
  'a -> [> `Assoc of ('a * [> `Int of int ]) list ] list -> int
val concat_row_lists :
  'a -> [> `Assoc of ('a * [> `List of 'b list ]) list ] list -> 'b list
val comparison_summary_json :
  [> `Assoc of
       (string * [> `Bool of bool | `Int of int | `String of String.t ]) list
  ] list -> [> `Assoc of (string * [> `Int of int ]) list ]
val to_yojson_from_artifacts :
  ?managed_reference_root:String.t ->
  source_plan:String.t ->
  source_boundary:String.t ->
  source_draft:String.t ->
  output_dir:String.t ->
  source_wire_program:String.t ->
  source_encoder_input:String.t ->
  source_raw_preview:String.t ->
  source_raw_encoder:String.t ->
  source_raw_text_candidate:String.t ->
  source_raw_artifact:String.t ->
  toolchain_manifest:([> `Assoc of
                           (string *
                            [> `Bool of bool
                             | `Int of int
                             | `String of String.t ])
                           list
                       | `Bool of bool
                       | `Int of int
                       | `List of Yojson.Safe.t list
                       | `Null
                       | `String of String.t ]
                      as 'a) ->
  proof_circuits:String.t list ->
  plan:[> `Assoc of (string * 'a) list ] ->
  boundary:[> `Assoc of (string * [> `List of Yojson.Safe.t list ]) list ] ->
  draft:[> `Assoc of (string * [> `List of Yojson.Safe.t list ]) list ] ->
  wire_program:[> `Assoc of (string * [> `List of Yojson.Safe.t list ]) list
               ] ->
  encoder_input:[> `Assoc of (string * [> `List of Yojson.Safe.t list ]) list
                ] ->
  raw_preview:[> `Assoc of (string * 'a) list ] ->
  raw_preview_map_files:('b * String.t * string) list ->
  raw_preview_program_files:('c * String.t * string) list ->
  raw_encoder:[> `Assoc of (string * 'a) list ] ->
  raw_encoder_files:('d * String.t * string) list ->
  raw_text_candidate:[> `Assoc of (string * 'a) list ] ->
  raw_text_candidate_map_files:('e * String.t * string) list ->
  raw_artifact:[> `Assoc of (string * 'a) list ] ->
  raw_artifact_files:('f * String.t * string) list ->
  raw_artifact_map_files:('g * String.t * string) list ->
  unit -> [> `Assoc of (string * 'a) list ]
val to_yojson :
  ?source_plan:Cabol_common.Ast.identifier ->
  ?source_boundary:Cabol_common.Ast.identifier ->
  ?source_draft:Cabol_common.Ast.identifier ->
  output_dir:String.t ->
  ?managed_reference_root:String.t ->
  ?source_wire_program:Cabol_common.Ast.identifier ->
  ?source_encoder_input:Cabol_common.Ast.identifier ->
  ?source_raw_preview:Cabol_common.Ast.identifier ->
  ?source_raw_encoder:Cabol_common.Ast.identifier ->
  ?source_raw_text_candidate:Cabol_common.Ast.identifier ->
  ?source_raw_artifact:String.t ->
  ?sidecar_status_mode:[< `Filesystem | `In_memory > `Filesystem ] ->
  toolchain_manifest:([> `Assoc of
                           (string *
                            [> `Bool of bool
                             | `Int of int
                             | `List of [> `String of string ] list
                             | `Null
                             | `String of String.t ])
                           list
                       | `Bool of bool
                       | `Int of int
                       | `List of Yojson.Safe.t list
                       | `Null
                       | `String of String.t ]
                      as 'a) ->
  proof_circuits:String.t list ->
  Midnight_ir.t -> [> `Assoc of (string * 'a) list ]
val render :
  ?source_plan:Cabol_common.Ast.identifier ->
  ?source_boundary:Cabol_common.Ast.identifier ->
  ?source_draft:Cabol_common.Ast.identifier ->
  output_dir:String.t ->
  ?managed_reference_root:String.t ->
  toolchain_manifest:Yojson.Safe.t ->
  ?source_wire_program:Cabol_common.Ast.identifier ->
  ?source_encoder_input:Cabol_common.Ast.identifier ->
  ?source_raw_preview:Cabol_common.Ast.identifier ->
  ?source_raw_encoder:Cabol_common.Ast.identifier ->
  ?source_raw_text_candidate:Cabol_common.Ast.identifier ->
  ?source_raw_artifact:String.t ->
  ?sidecar_status_mode:[< `Filesystem | `In_memory > `Filesystem ] ->
  proof_circuits:String.t list -> Midnight_ir.t -> string
