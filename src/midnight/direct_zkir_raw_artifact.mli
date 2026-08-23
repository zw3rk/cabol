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
val build_lookup :
  ([> `Assoc of (string * [> `String of 'b ]) list ] as 'a) list ->
  ('b, 'a) Hashtbl.t
val validation_bool :
  'a -> [> `Assoc of ('a * [> `Bool of bool ]) list ] -> bool
val json_or_null : 'a option -> [> `Null | `String of 'a ]
val opt_json_field : 'a -> 'b option -> ('a * 'b) list
val direct_raw_artifact_path : string -> string
val direct_raw_artifact_map_path : string -> string
val digest_json :
  string -> [> `Null | `String of string ] * [> `Null | `String of string ]
val line_count : string -> int
val raw_text_candidate_ready :
  [> `Assoc of
       (string *
        [> `Assoc of (string * [> `Bool of bool ]) list | `Bool of bool ])
       list ] ->
  bool
val candidate_map_lookup_from_files :
  ('a * 'b * string) list -> ('b, string * Yojson.Safe.t list) Hashtbl.t
val candidate_map_info :
  ('a, 'b * 'c) Hashtbl.t ->
  [> `Assoc of (string * [> `String of 'a ]) list ] ->
  ('b * 'c * string) option
val derived_candidate_map_info :
  source_plan:string ->
  source_draft:string ->
  source_wire_program:string ->
  source_encoder_input:string ->
  source_raw_preview:string ->
  source_raw_encoder:string ->
  string ->
  [> `Assoc of (string * Yojson.Safe.t) list ] ->
  (string * Yojson.Safe.t list * string) option
val candidate_map_info_for_row :
  source_plan:string ->
  source_draft:string ->
  source_wire_program:string ->
  source_encoder_input:string ->
  source_raw_preview:string ->
  source_raw_encoder:string ->
  contract:string ->
  blocked_for_direct_raw_artifact:bool ->
  (string, string * Yojson.Safe.t list) Hashtbl.t ->
  [> `Assoc of (string * Yojson.Safe.t) list ] ->
  (string * Yojson.Safe.t list * string) option
val line_mapping_numbers :
  [> `Assoc of (string * [> `Int of 'a ]) list ] list -> 'a list
val expected_line_numbers : int -> int list
val expected_line_kind : line_count:int -> int -> string option
val has_field : 'a -> [> `Assoc of ('a * 'b) list ] -> bool
val find_boundary : ('a, 'b) Hashtbl.t -> 'a option -> 'b option
val public_input_boundaries :
  [> `Assoc of (string * [> `List of 'a list ]) list ] option -> 'a list
val boundary_list :
  'a -> [> `Assoc of ('a * [> `List of 'b list ]) list ] option -> 'b list
val boundary_field :
  'a -> [> `Assoc of ('a * ([> `Null ] as 'b)) list ] option -> 'b
val ledger_read_boundaries :
  [> `Assoc of (string * [> `List of 'a list ]) list ] option -> 'a list
val ledger_write_boundaries :
  [> `Assoc of (string * [> `List of 'a list ]) list ] option -> 'a list
val witness_callbacks :
  [> `Assoc of (string * [> `List of 'a list ]) list ] option -> 'a list
val local_proof_inputs :
  [> `Assoc of (string * ([> `Null ] as 'a)) list ] option -> 'a
val local_proof_outputs :
  [> `Assoc of (string * ([> `Null ] as 'a)) list ] option -> 'a
val boundary_has_public_inputs_field :
  [> `Assoc of (string * 'a) list ] option -> bool
val boundary_has_ledger_read_boundaries_field :
  [> `Assoc of (string * 'a) list ] option -> bool
val boundary_has_ledger_write_boundaries_field :
  [> `Assoc of (string * 'a) list ] option -> bool
val boundary_has_witness_callbacks_field :
  [> `Assoc of (string * 'a) list ] option -> bool
val boundary_has_proof_surface_fields :
  [> `Assoc of (string * 'a) list ] option -> bool
val boundary_has_local_proof_inputs_field :
  [> `Assoc of (string * 'a) list ] option -> bool
val boundary_has_local_proof_outputs_field :
  [> `Assoc of (string * 'a) list ] option -> bool
val return_boundary_json :
  [> `Assoc of (string * ([> `Null | `String of string ] as 'a)) list ]
  option -> [> `Assoc of (string * 'a) list | `Null ]
val boundary_has_return_metadata :
  [> `Assoc of (string * 'a) list ] option -> bool
val mapping_row_label :
  'a ->
  [> `Assoc of (string * ([> `Int of 'a | `Null ] as 'b)) list ] ->
  [> `Assoc of (string * 'b) list ]
val missing_line_mapping_field_rows :
  [> `Assoc of (string * ([> `Int of int | `Null ] as 'a)) list ] list ->
  [> `Assoc of
       (string *
        [> `Assoc of (string * 'a) list | `Int of int | `String of string ])
       list ]
  list
val mismatched_line_mapping_kind_rows :
  line_count:int ->
  [> `Assoc of (string * [> `Int of int | `String of String.t ]) list ] list ->
  [> `Assoc of (string * [> `Int of int | `Null | `String of String.t ]) list
  ] list
val required_instruction_mapping_fields : string list
val missing_instruction_mapping_field_rows :
  [> `Assoc of
       (string * ([> `Int of int | `Null | `String of string ] as 'a)) list ]
  list -> [> `Assoc of (string * 'a) list ] list
val required_source_instruction_ref_fields : string list
val missing_source_instruction_ref_field_rows :
  [> `Assoc of
       (string *
        ([> `Assoc of (string * 'b) list
          | `Int of int
          | `Null
          | `String of string ]
         as 'a))
       list ]
  list -> [> `Assoc of (string * 'a) list ] list
val line_mappings_cover_text :
  text:string -> [> `Assoc of (string * [> `Int of int ]) list ] list -> bool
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
val payload_digest_payload_match_rows :
  ([> `Assoc of
        (string *
         [> `Assoc of (string * Yojson.Safe.t) list | `String of String.t ])
        list ]
   as 'a)
  list -> 'a list
val payload_digests_match_payloads :
  [> `Assoc of
       (string *
        [> `Assoc of (string * Yojson.Safe.t) list | `String of String.t ])
       list ]
  list -> bool
val source_instruction_ref_fingerprint :
  [> `Assoc of
       (string * [> `Assoc of (string * [> `String of String.t ]) list ])
       list ] ->
  (String.t * String.t * String.t * String.t) option
val source_instruction_ref_sequence :
  [> `Assoc of
       (string * [> `Assoc of (string * [> `String of String.t ]) list ])
       list ]
  list -> (String.t * String.t * String.t * String.t) list
val wire_program_source_instruction_fingerprint :
  source_wire_program:String.t ->
  [> `Assoc of
       (string *
        [> `Assoc of (string * Yojson.Safe.t) list | `String of String.t ])
       list ] ->
  (String.t * String.t * String.t * String.t) option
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
val raw_artifact_validation_json_with_handoff_refs :
  require_wire_program_source_instruction_refs:bool ->
  wire_program_source_instruction_refs:(String.t * String.t * String.t *
                                        String.t)
                                       list ->
  require_raw_encoder_payload_digests:bool ->
  raw_encoder_payload_digests:(String.t * String.t) list ->
  boundary_metadata_present:bool ->
  raw_text_candidate_ready:bool ->
  candidate_digest:String.t option ->
  artifact_digest:String.t option ->
  text:string ->
  candidate_map_present:bool ->
  candidate_line_mappings:[> `Assoc of (String.t * Yojson.Safe.t) list ] list ->
  [> `Assoc of
       (string *
        [> `Bool of bool
         | `Int of int
         | `List of
             [> `Assoc of (string * Yojson.Safe.t) list | `String of String.t
             ] list ])
       list ]
val raw_artifact_validation_json :
  boundary_metadata_present:bool ->
  raw_text_candidate_ready:bool ->
  candidate_digest:String.t option ->
  artifact_digest:String.t option ->
  text:string ->
  candidate_map_present:bool ->
  candidate_line_mappings:[> `Assoc of (String.t * Yojson.Safe.t) list ] list ->
  [> `Assoc of
       (string *
        [> `Bool of bool
         | `Int of int
         | `List of
             [> `Assoc of (string * Yojson.Safe.t) list | `String of String.t
             ] list ])
       list ]
val raw_artifact_row_json :
  ?blocked_for_direct_raw_artifact:bool ->
  source_plan:string ->
  source_draft:string ->
  source_wire_program:String.t ->
  source_encoder_input:string ->
  source_raw_preview:string ->
  source_raw_encoder:string ->
  contract:string ->
  candidate_map_lookup:(string, string * Yojson.Safe.t list) Hashtbl.t ->
  source_boundary:string ->
  boundary_lookup:(String.t, [> `Assoc of (string * Yojson.Safe.t) list ])
                  Hashtbl.t ->
  wire_program_lookup:(String.t,
                       [> `Assoc of
                            (string *
                             [> `List of
                                  [> `Assoc of
                                       (string *
                                        [> `Assoc of
                                             (string * Yojson.Safe.t) list
                                         | `String of String.t ])
                                       list ]
                                  list ])
                            list ])
                      Hashtbl.t ->
  [> `Assoc of (string * Yojson.Safe.t) list ] ->
  [> `Assoc of (string * Yojson.Safe.t) list ]
val skipped_circuit_summary :
  source_plan:string ->
  source_draft:string ->
  source_wire_program:String.t ->
  source_encoder_input:string ->
  source_raw_preview:string ->
  source_raw_encoder:string ->
  source_raw_text:'a ->
  source_boundary:string ->
  contract:string ->
  candidate_map_lookup:(string, string * Yojson.Safe.t list) Hashtbl.t ->
  boundary_lookup:(String.t, [> `Assoc of (string * Yojson.Safe.t) list ])
                  Hashtbl.t ->
  wire_program_lookup:(String.t,
                       [> `Assoc of
                            (string *
                             [> `List of
                                  [> `Assoc of
                                       (string *
                                        [> `Assoc of
                                             (string * Yojson.Safe.t) list
                                         | `String of String.t ])
                                       list ]
                                  list ])
                            list ])
                      Hashtbl.t ->
  [> `Assoc of
       (string *
        ([> `Assoc of (string * Yojson.Safe.t) list
          | `Bool of bool
          | `List of 'c list
          | `Null ]
         as 'b))
       list ] ->
  [> `Assoc of (string * 'b) list ]
val raw_artifact_row_ready :
  [> `Assoc of
       (string * [> `Assoc of (string * [> `Bool of bool ]) list ]) list ] ->
  bool
val ready_circuit_names :
  [> `Assoc of
       (string *
        [> `Assoc of (string * [> `Bool of bool ]) list | `String of 'a ])
       list ]
  list -> 'a list
val status_of :
  [> `Assoc of
       (string * [> `Assoc of (string * [> `Bool of bool ]) list ]) list ]
  list -> string
val validation_json :
  [> `Assoc of
       (string *
        [> `Assoc of (string * [> `Bool of bool | `Int of int ]) list
         | `Bool of bool
         | `Int of int ])
       list ]
  list -> [> `Assoc of (string * [> `Bool of bool | `Int of int ]) list ]
val raw_artifact_file_json : 'a * 'b * 'c -> [> `String of 'b ]
val raw_artifact_file_rows :
  [> `Assoc of
       (string *
        [> `Assoc of (string * [> `Bool of bool ]) list | `String of 'a ])
       list ]
  list -> ('a * 'a * 'a) list
val raw_artifact_map_json :
  source_raw_text:string ->
  source_boundary:string ->
  string ->
  [> `Assoc of
       (string *
        ([> `Bool of bool
          | `Int of int
          | `List of 'b list
          | `Null
          | `String of string ]
         as 'a))
       list ] ->
  [> `Assoc of (string * 'a) list ]
val raw_artifact_map_file_rows :
  source_raw_text:string ->
  source_boundary:string ->
  string ->
  [> `Assoc of (string * Yojson.Safe.t) list ] list ->
  (string * string * string) list
val blocked_wire_program_rows :
  [> `Assoc of
       (string *
        [> `List of [> `Assoc of (string * [> `Assoc of 'a ]) list ] list ])
       list ] ->
  [> `Assoc of 'a ] list
val build_wire_program_lookup :
  [> `Assoc of
       (string *
        [> `List of
             ([> `Assoc of
                   (string * [> `Assoc of 'b | `String of 'c ]) list as 'b ]
              as 'a)
             list ])
       list ] ->
  ('c, 'a) Hashtbl.t
val to_yojson :
  ?source_plan:Cabol_common.Ast.identifier ->
  ?source_draft:Cabol_common.Ast.identifier ->
  ?source_wire_program:Cabol_common.Ast.identifier ->
  ?source_encoder_input:Cabol_common.Ast.identifier ->
  ?source_raw_preview:Cabol_common.Ast.identifier ->
  ?source_raw_encoder:Cabol_common.Ast.identifier ->
  ?source_boundary:Cabol_common.Ast.identifier ->
  ?source_raw_text:Cabol_common.Ast.identifier ->
  Midnight_ir.t ->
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
         | `List of
             [> `Assoc of (string * Yojson.Safe.t) list
              | `String of Cabol_common.Ast.identifier ]
             list
         | `Null
         | `String of Cabol_common.Ast.identifier ])
       list ]
val artifact_files :
  ?source_plan:Cabol_common.Ast.identifier ->
  ?source_draft:Cabol_common.Ast.identifier ->
  ?source_wire_program:Cabol_common.Ast.identifier ->
  ?source_encoder_input:Cabol_common.Ast.identifier ->
  ?source_raw_preview:Cabol_common.Ast.identifier ->
  ?source_raw_encoder:Cabol_common.Ast.identifier ->
  ?source_boundary:Cabol_common.Ast.identifier ->
  ?source_raw_text:Cabol_common.Ast.identifier ->
  Midnight_ir.t -> (string * string * string) list
val artifact_map_files :
  ?source_plan:Cabol_common.Ast.identifier ->
  ?source_draft:Cabol_common.Ast.identifier ->
  ?source_wire_program:Cabol_common.Ast.identifier ->
  ?source_encoder_input:Cabol_common.Ast.identifier ->
  ?source_raw_preview:Cabol_common.Ast.identifier ->
  ?source_raw_encoder:Cabol_common.Ast.identifier ->
  ?source_boundary:Cabol_common.Ast.identifier ->
  ?source_raw_text:Cabol_common.Ast.identifier ->
  Midnight_ir.t ->
  (Cabol_common.Ast.identifier * Cabol_common.Ast.identifier * string) list
val render :
  ?source_plan:Cabol_common.Ast.identifier ->
  ?source_draft:Cabol_common.Ast.identifier ->
  ?source_wire_program:Cabol_common.Ast.identifier ->
  ?source_encoder_input:Cabol_common.Ast.identifier ->
  ?source_raw_preview:Cabol_common.Ast.identifier ->
  ?source_raw_encoder:Cabol_common.Ast.identifier ->
  ?source_boundary:Cabol_common.Ast.identifier ->
  ?source_raw_text:Cabol_common.Ast.identifier ->
  Midnight_ir.t -> string
