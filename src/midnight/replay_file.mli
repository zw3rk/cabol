(** Exact compatibility interface for the installed Midnight module.

    This preserves the complete former inferred surface. *)

type artifact_kind =
    Generated_invalid_profile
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
val artifact_kind_to_string : artifact_kind -> string
val field : 'a -> [> `Assoc of ('a * 'b) list ] -> 'b option
val json_path : ([> `Assoc of ('b * 'a) list ] as 'a) -> 'b list -> 'a option
val string_path :
  ([> `Assoc of ('b * 'a) list | `String of 'c ] as 'a) ->
  'b list -> 'c option
val int_path :
  ([> `Assoc of ('b * 'a) list | `Int of 'c ] as 'a) -> 'b list -> 'c option
val bool_path :
  ([> `Assoc of ('b * 'a) list | `Bool of 'c ] as 'a) -> 'b list -> 'c option
val list_path :
  ([> `Assoc of ('b * 'a) list | `List of 'c ] as 'a) -> 'b list -> 'c option
val value_path :
  ([> `Assoc of ('b * 'a) list ] as 'a) -> 'b list -> 'a option
val string_list_path :
  ([> `Assoc of ('b * 'a) list | `List of [> `String of 'c ] list ] as 'a) ->
  'b list -> 'c list option
val map_lookup_transcript_replay_input_for :
  ?selected_key_hex:string -> ?claimed_integer:string -> ?cell:int ->
  contract_name:string -> circuit_name:string -> map_name:string ->
  Yojson.Safe.t -> (string, string list) Stdlib.result

(** Strict map replay public metadata: a pure structural helper deriving
    the caller-visible public side of a prove-map-and-verify request.
    [cell] is resolved from the live ABI full ledger order (all-and-only
    ledger declarations, unused scalar/map cells included); an explicit
    cell must equal that layout cell (requests cannot self-enroll
    arbitrary cells). Only the exact C1 shape is enrolled: a [bytes]/32
    key boundary (Bytes32) and a [uint]/8 value boundary (Uint64);
    anything else is [Error]. [transcript_fields] carries the decimal
    [field_repr] encoding of the actual read-op program built over the
    same wire data the positive replay builder binds. Read-op subset
    only: the 4-op map-read program; the 5-op insert leg of a full
    insert_and_read transcript is not represented here. [transcript_ops]
    optionally carries the actual gathered op array for this read
    (existing public transcriptOps shape); when supplied it must encode
    to the same fields or the request is refused. Public-only: no
    witness, preimage or secret material appears in the record or its
    JSON. This helper derives structural metadata only: actual
    code-owned digest/circuit enrollment lives in the M1 registry, and
    valid metadata alone never enrolls a circuit or promotes a proof. *)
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
val map_read_public_metadata_enrollment_key :
  contract_name:string -> circuit_name:string -> map_name:string -> string
val map_read_public_metadata_for :
  ?selected_key_hex:string -> ?claimed_integer:string -> ?cell:int ->
  ?transcript_ops:Yojson.Safe.t ->
  contract_name:string -> circuit_name:string -> map_name:string ->
  Yojson.Safe.t -> (map_read_public_metadata, string list) Stdlib.result
val map_read_public_metadata_json :
  map_read_public_metadata -> Yojson.Safe.t

(** Build map-read transcript replay input from live ABI-shaped wire values.
    The default cell is resolved from the full ledger layout. An explicit cell
    supports existing replay controls; replay validation still checks it
    against that layout. Values must satisfy the selected ABI boundaries. *)
val add_error : 'a list -> 'a -> 'a list
val require_string :
  ([> `Assoc of (string * 'a) list | `String of String.t ] as 'a) ->
  string list -> String.t -> string list -> string list
val require_int :
  ([> `Assoc of (string * 'a) list | `Int of int ] as 'a) ->
  string list -> int -> string list -> string list
val require_bool :
  ([> `Assoc of (string * 'a) list | `Bool of bool ] as 'a) ->
  string list -> bool -> string list -> string list
val require_bool_present :
  ([> `Assoc of (string * 'a) list | `Bool of 'b ] as 'a) ->
  string list -> string list -> string list
val require_string_present :
  ([> `Assoc of (string * 'a) list | `String of 'b ] as 'a) ->
  string list -> string list -> string list
val require_string_one_of :
  ([> `Assoc of (string * 'a) list | `String of String.t ] as 'a) ->
  string list -> String.t list -> string list -> string list
val require_list :
  ([> `Assoc of (string * 'a) list | `List of 'b list ] as 'a) ->
  string list -> string list -> 'b list * string list
val require_present :
  ([> `Assoc of (string * 'a) list | `Null ] as 'a) ->
  string list -> string list -> string list
val require_machine_diagnostic_rows :
  layer:String.t ->
  location_kind:String.t ->
  artifact:String.t ->
  ([> `Assoc of (string * 'a) list
    | `Int of int
    | `List of
        ([> `Assoc of (string * 'b) list | `String of String.t ] as 'b) list
   ] as 'a) ->
  string list -> string list
val require_bool_paths_equal :
  ([> `Assoc of (string * 'a) list | `Bool of bool ] as 'a) ->
  string list -> string list -> string list -> string list
val require_string_paths_equal :
  ([> `Assoc of (string * 'a) list | `String of String.t ] as 'a) ->
  string list -> string list -> string list -> string list
val require_machine_diagnostic_skeleton_rows :
  ([> `Assoc of (string * 'a) list | `String of 'b ] as 'a) list ->
  string list -> string list
val collapse_source_whitespace : string -> string
val string_contains : string -> string -> bool
val source_construct_present : string -> string -> bool
val source_span_of_parse_error :
  Cabol_parser.Parse.parse_error ->
  [> `Assoc of (string * [> `Int of int | `Null | `String of string ]) list ]
val source_span_of_midnight_diagnostic :
  Midnight_ir.diagnostic ->
  [> `Assoc of (string * [> `Int of int | `String of string ]) list ]
val source_span_of_validation_error :
  Cabol_validation.Validator.validation_error ->
  [> `Assoc of (string * [> `Int of int | `String of string ]) list ]
val source_machine_diagnostic_json :
  phase:string ->
  layer:string ->
  code:string ->
  source_span:([> `Bool of 'b | `String of string ] as 'a) ->
  source_construct:string ->
  source_construct_present:'b -> [> `Assoc of (string * 'a) list ]
val source_machine_diagnostic_json_for_parse_error :
  phase:string ->
  source:string ->
  source_construct:string ->
  Cabol_parser.Parse.parse_error ->
  [> `Assoc of
       (string *
        [> `Assoc of
             (string * [> `Int of int | `Null | `String of string ]) list
         | `Bool of bool
         | `String of string ])
       list ]
val source_machine_diagnostic_json_for_midnight_diagnostic :
  phase:string ->
  source:string ->
  source_construct:string ->
  Midnight_ir.diagnostic ->
  [> `Assoc of
       (string *
        [> `Assoc of (string * [> `Int of int | `String of string ]) list
         | `Bool of bool
         | `String of string ])
       list ]
val source_machine_diagnostic_json_for_validation_error :
  phase:string ->
  source:string ->
  source_construct:string ->
  Cabol_validation.Validator.validation_error ->
  [> `Assoc of
       (string *
        [> `Assoc of (string * [> `Int of int | `String of string ]) list
         | `Bool of bool
         | `String of string ])
       list ]
val source_replay_filename :
  ([> `Assoc of (string * 'a) list | `String of string ] as 'a) -> string
val missing_required_string : string list -> string
val missing_required_list : string list -> string
val generated_source_replay_diagnostics :
  ([> `Assoc of (string * 'a) list
    | `List of Yojson.Safe.t list
    | `String of String.t ]
   as 'a) ->
  ([> `Assoc of (string * 'b) list
    | `List of [> `String of String.t ] list
    | `String of String.t ]
   as 'b) ->
  bool * string list
val non_source_machine_diagnostic_json :
  phase:'a ->
  layer:'a ->
  code:'a ->
  location_kind:'a ->
  location:([> `Bool of bool | `String of 'a ] as 'b) ->
  source_construct:'a -> [> `Assoc of (string * 'b) list ]
val sha256_status_json :
  name:string ->
  string ->
  [> `Assoc of
       (string * [> `Bool of bool | `Int of int | `String of string ]) list ]
val json_sha256_status_json :
  name:string ->
  Yojson.Safe.t ->
  [> `Assoc of
       (string * [> `Bool of bool | `Int of int | `String of string ]) list ]
val map_lookup_selected_key_hex : string
val map_lookup_missing_selected_key_hex : string
val map_lookup_extra_key_hex : string
val map_lookup_wrong_selected_entry_material_digest : string
val map_lookup_selected_entry_material_mismatch_fields :
  string ->
  (string *
   [> `List of [> `Assoc of (string * [> `String of string ]) list ] list ])
  list
val ledger_map_lookup_source : string
val privacy_bulletin_board_source : string
val ledger_map_proof_output_source : string
val replay_fixture_ir :
  fixture_name:string ->
  filename:string ->
  string -> (Midnight_ir.t, string list) Stdlib.result
val ledger_map_lookup_ir :
  unit -> (Midnight_ir.t, string list) Stdlib.result
val privacy_bulletin_board_ir :
  unit -> (Midnight_ir.t, string list) Stdlib.result
val ledger_map_proof_output_ir :
  unit -> (Midnight_ir.t, string list) Stdlib.result
val midnight_abi_of_ir :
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
val ledger_map_lookup_artifacts :
  unit ->
  ([> `Assoc of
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
        list ] *
   string, string list)
  Stdlib.result
val privacy_bulletin_board_abi :
  unit ->
  ([> `Assoc of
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
        list ],
   string list)
  Stdlib.result
val ledger_map_proof_output_artifacts :
  unit ->
  ([> `Assoc of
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
        list ] *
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
                          ([> `Assoc of (string * 'b) list
                            | `Bool of bool
                            | `Int of Cabol_common.Ast.integer
                            | `List of Yojson.Safe.t list
                            | `Null
                            | `String of Cabol_common.Ast.identifier ]
                           as 'b))
                         list
                     | `String of String.t ]
                    list
                | `String of Cabol_common.Ast.identifier ])
              list
          | `Bool of bool
          | `Int of int
          | `List of [> `Assoc of (string * 'b) list ] list
          | `Null
          | `String of Cabol_common.Ast.identifier ])
        list ],
   string list)
  Stdlib.result
val replay_row_normalized_name :
  ([> `Assoc of (string * 'a) list | `String of string ] as 'a) ->
  string option
val replay_find_circuit_row :
  string ->
  ([> `Assoc of (string * 'a) list
    | `List of
        ([> `Assoc of (string * 'b) list | `String of string ] as 'b) list ]
   as 'a) ->
  string -> ('b, string list) Stdlib.result
val replay_find_section_row :
  string ->
  string ->
  string ->
  ([> `Assoc of (string * 'a) list
    | `List of
        ([> `Assoc of (string * 'b) list | `String of string ] as 'b) list ]
   as 'a) ->
  ('b, string list) Stdlib.result
val replay_map_lookup_selected_key_name :
  string ->
  ([> `Assoc of (string * 'a) list
    | `List of ([> `Assoc of (string * 'b) list | `String of 'c ] as 'b) list
   ] as 'a) ->
  ('c, string list) Stdlib.result
val replay_boundary_kind_value :
  string ->
  ([> `Assoc of (string * 'a) list | `String of 'b ] as 'a) ->
  ('b, string list) Stdlib.result
val replay_exact_bytes_for_boundary :
  ([> `Assoc of (string * 'a) list | `Int of int ] as 'a) -> string -> string
val replay_wrong_domain_value_for_abi_boundary :
  string ->
  ([> `Assoc of (string * 'a) list | `String of string ] as 'a) ->
  ([> `Assoc of (string * [> `String of string ]) list ], string list)
  Stdlib.result
val replay_value_for_abi_boundary :
  string ->
  ?bytes_hex:String.t ->
  ?integer:String.t ->
  ?boolean_value:bool ->
  ?duplicate_map_key:bool ->
  ?selected_map_value_wrong_domain:bool ->
  ?omit_selected_map_value:bool ->
  ([> `Assoc of (string * 'a) list | `Int of int | `String of string ] as 'a) ->
  ([> `Assoc of
        (string *
         [> `Bool of bool
          | `List of [> `Assoc of (string * 'b) list ] list
          | `String of String.t ])
        list
      | `Bool of bool
      | `String of String.t ]
   as 'b, string list)
  Stdlib.result
val map_lookup_fail_closed_replay_input_for :
  ?include_ledger_snapshot:bool ->
  ?include_selected_key:bool ->
  ?extra_top_level_fields:(string * Yojson.Safe.t) list ->
  ?selected_key_hex:String.t ->
  ?map_key_hex:String.t ->
  ?duplicate_map_key:bool ->
  ?selected_map_value_wrong_domain:bool ->
  ?omit_selected_map_value:bool ->
  contract_name:String.t ->
  circuit_name:String.t ->
  map_name:String.t ->
  ([> `Assoc of (string * 'a) list
    | `List of
        ([> `Assoc of (string * 'b) list
          | `List of
              ([> `Assoc of (string * 'c) list
                | `Int of int
                | `String of String.t ]
               as 'c)
              list
          | `String of string ]
         as 'b)
        list ]
   as 'a) ->
  (string, string list) Stdlib.result
val map_abi_contract_machine_diagnostics :
  ([> `Assoc of (string * 'a) list | `String of string ] as 'a) ->
  ([> `Assoc of (string * 'b) list | `String of string ] as 'b) ->
  ([> `Assoc of
        (string *
         [> `Assoc of (string * [> `String of string ]) list
          | `Bool of bool
          | `String of string ])
        list ]
   list, string list)
  Stdlib.result
val map_proof_spoof_machine_diagnostics :
  ([> `Assoc of (string * 'a) list | `String of string ] as 'a) ->
  ([> `Assoc of (string * 'b) list | `String of string ] as 'b) ->
  ([> `Assoc of
        (string *
         [> `Assoc of (string * [> `String of string ]) list
          | `Bool of bool
          | `String of string ])
        list ]
   list, string list)
  Stdlib.result
val map_lookup_fail_closed_machine_diagnostics :
  ([> `Assoc of (string * 'a) list | `String of string ] as 'a) ->
  ([> `Assoc of (string * 'b) list | `String of string ] as 'b) ->
  ([> `Assoc of
        (string *
         [> `Assoc of (string * [> `String of string ]) list
          | `Bool of bool
          | `String of string ])
        list ]
   list, string list)
  Stdlib.result
val map_proof_output_machine_diagnostics :
  ([> `Assoc of (string * 'a) list | `String of string ] as 'a) ->
  ([> `Assoc of (string * 'b) list | `String of string ] as 'b) ->
  ([> `Assoc of
        (string *
         [> `Assoc of (string * [> `String of string ]) list
          | `Bool of bool
          | `String of string ])
        list ]
   list, string list)
  Stdlib.result
val direct_emitter_machine_diagnostics :
  ([> `Assoc of (string * 'a) list | `String of string ] as 'a) ->
  ([> `Assoc of (string * 'b) list | `String of string ] as 'b) ->
  ([> `Assoc of
        (string *
         [> `Assoc of (string * [> `String of string ]) list
          | `Bool of bool
          | `String of string ])
        list ]
   list, string list)
  Stdlib.result
val write_temp_text_file : string -> string -> string -> string
val with_temp_replay_dir : (string -> 'a) -> 'a
val json_text_contains : Yojson.Safe.t -> string -> bool
val require_json_contains :
  string -> string -> Yojson.Safe.t -> string list -> string list
val require_json_not_contains :
  string -> string -> Yojson.Safe.t -> string list -> string list
val map_abi_nested_replacement :
  string ->
  string ->
  string ->
  ([> `List of [> `Int of int ] list | `String of string ], string list)
  Stdlib.result
val mutate_map_lookup_evidence_contract_field :
  string ->
  String.t ->
  String.t ->
  string ->
  [> `Assoc of
       (String.t *
        ([> `Assoc of
              (String.t *
               [> `List of
                    [> `Assoc of
                         (String.t *
                          [> `List of
                               [> `Assoc of
                                    (String.t *
                                     [> `Assoc of
                                          (String.t *
                                           [> `List of [> `Int of int ] list
                                            | `String of string ])
                                          list
                                      | `String of string ])
                                    list ]
                               list ])
                         list ]
                    list ])
              list ]
         as 'a))
       list ] ->
  ([> `Assoc of (String.t * 'a) list ], string list) Stdlib.result
val mutate_ledger_snapshot_map_boundary :
  string ->
  String.t ->
  string ->
  [> `Assoc of
       (String.t *
        ([> `Assoc of
              (String.t *
               [> `List of
                    [> `Assoc of
                         (String.t *
                          [> `List of
                               [> `Assoc of
                                    (string * [> `String of String.t ]) list
                               ] list ])
                         list ]
                    list ])
              list ]
         as 'a))
       list ] ->
  ([> `Assoc of (String.t * 'a) list ], string list) Stdlib.result
val map_proof_spoof_extra_top_level_fields :
  string ->
  string ->
  string ->
  ((string *
    [> `Assoc of
         (string *
          [> `Assoc of (string * [> `String of string ]) list
           | `String of string ])
         list
     | `List of
         [> `Assoc of
              (string *
               [> `Assoc of
                    (string *
                     [> `Assoc of (string * [> `String of string ]) list
                      | `String of string ])
                    list
                | `String of string ])
              list ]
         list ])
   list, string list)
  Stdlib.result
val compare_json : string -> Yojson.Safe.t -> Yojson.Safe.t -> string list
val ledger_map_lookup_artifact_digest_errors :
  Yojson.Safe.t -> string -> Yojson.Safe.t -> string list
val generated_map_abi_contract_replay :
  Yojson.Safe.t -> Yojson.Safe.t -> bool * string list
val generated_map_proof_spoof_replay :
  Yojson.Safe.t -> Yojson.Safe.t -> bool * string list
val generated_map_lookup_fail_closed_replay :
  Yojson.Safe.t -> Yojson.Safe.t -> bool * string list
val map_proof_output_duplicate_key_hex : string
val map_proof_output_duplicate_key_variant_hex : string
val map_proof_output_distinct_key_hex : string
val map_proof_output_text : Yojson.Safe.t -> string
val proof_output_replay_value_bytes_hex :
  'a -> [> `Assoc of (string * [> `String of 'a ]) list ]
val proof_output_replay_value_integer :
  'a -> [> `Assoc of (string * [> `String of 'a ]) list ]
val proof_output_replay_value_integer_number :
  'a -> [> `Assoc of (string * [> `Int of 'a ]) list ]
val proof_output_replay_value_boolean :
  bool -> [> `Assoc of (string * [> `Bool of bool ]) list ]
val proof_output_replay_value_vector_elements :
  'a list -> [> `Assoc of (string * [> `List of 'a list ]) list ]
val replay_find_proof_output_contract_circuit :
  string ->
  ([> `Assoc of (string * 'a) list
    | `List of
        ([> `Assoc of (string * 'b) list | `String of string ] as 'b) list ]
   as 'a) ->
  string -> ('b, string list) Stdlib.result
val replay_map_output_row_name :
  ([> `Assoc of (string * 'a) list | `String of 'b ] as 'a) -> 'b option
val replay_proof_output_contract_map_rows :
  string ->
  ([> `Assoc of (string * 'a) list
    | `List of
        ([> `Assoc of (string * 'b) list
          | `List of
              ([> `Assoc of (string * 'c) list | `String of string ] as 'c)
              list
          | `String of string ]
         as 'b)
        list ]
   as 'a) ->
  circuit_name:string ->
  map_name:string -> ('c list, string list) Stdlib.result
val map_proof_output_row_json :
  string ->
  ?write_event_id:'a option ->
  ?include_key:bool ->
  ?include_value:bool ->
  ?numeric_value:bool ->
  ?key_hex:string ->
  ?value:string ->
  ([> `Assoc of (string * 'b) list | `String of 'a ] as 'b) ->
  map_name:'a ->
  ([> `Assoc of
        (string *
         [> `Assoc of (string * [> `Int of int | `String of string ]) list
          | `String of 'a ])
        list ],
   string list)
  Stdlib.result
val map_proof_output_case_json :
  string ->
  ([> `Assoc of (string * 'a) list
    | `List of
        ([> `Assoc of (string * 'b) list
          | `List of
              ([> `Assoc of (string * 'c) list | `String of string ] as 'c)
              list
          | `String of string ]
         as 'b)
        list ]
   as 'a) ->
  circuit_name:string ->
  map_name:string ->
  case_name:string ->
  ([> `Assoc of
        (string *
         [> `List of
              [> `Assoc of
                   (string *
                    [> `Assoc of
                         (string * [> `Int of int | `String of string ]) list
                     | `String of string ])
                   list ]
              list
          | `String of string ])
        list ],
   string list)
  Stdlib.result
val map_proof_output_expected_code : string -> string option
val map_proof_output_expected_source_construct : string -> string option
val generated_map_proof_output_replay :
  Yojson.Safe.t -> Yojson.Safe.t -> bool * string list
val string_list_json : 'a list -> [> `List of [> `String of 'a ] list ]
val option_string_json : 'a option -> [> `Null | `String of 'a ]
val generated_direct_emitter_replay :
  Yojson.Safe.t -> Yojson.Safe.t -> bool * string list
type generated_map_boundary_replay_fixture = {
  replay_case_id : string;
  replay_contract_id : string;
  replay_map_declaration : string;
  replay_linkage_declarations : string;
  replay_entry_name : string;
  replay_entry_arguments : string;
  replay_return_expression : string;
}
val generated_map_boundary_replay_prefix : string
val generated_map_boundary_replay_fixtures :
  generated_map_boundary_replay_fixture list
val generated_map_boundary_fixture_name :
  generated_map_boundary_replay_fixture -> string
val generated_map_boundary_fixture_of_abi_fixture :
  String.t ->
  (generated_map_boundary_replay_fixture option, string list) Stdlib.result
val generated_map_boundary_replay_source :
  generated_map_boundary_replay_fixture -> string
val generated_map_boundary_replay_abi :
  generated_map_boundary_replay_fixture ->
  ([> `Assoc of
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
        list ],
   string list)
  Stdlib.result
val scenario_abi_for_fixture :
  String.t ->
  ([> `Assoc of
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
   option, string list)
  Stdlib.result
val scenario_replay_error : string -> string list -> string -> string
val string_path_or_error :
  string ->
  string list ->
  ([> `Assoc of (string * 'a) list | `String of 'b ] as 'a) ->
  ('b, string list) Stdlib.result
val int_path_or_error :
  string ->
  string list ->
  ([> `Assoc of (string * 'a) list | `Int of int | `Intlit of string ] as 'a) ->
  (int, string list) Stdlib.result
val bool_path_or_error :
  string ->
  string list ->
  ([> `Assoc of (string * 'a) list | `Bool of 'b ] as 'a) ->
  ('b, string list) Stdlib.result
val list_path_or_error :
  string ->
  string list ->
  ([> `Assoc of (string * 'a) list | `List of 'b ] as 'a) ->
  ('b, string list) Stdlib.result
val value_path_or_error :
  string ->
  string list ->
  ([> `Assoc of (string * 'a) list ] as 'a) ->
  ('a, string list) Stdlib.result
val replay_hex_nibble : string -> char -> (int, string list) Stdlib.result
val replay_bytes_of_hex :
  string -> string -> (string, string list) Stdlib.result
val replay_zero_hex : int -> string
val scenario_boundary_value_of_json :
  string ->
  ([> `Assoc of (string * 'a) list
    | `Bool of bool
    | `Int of int
    | `Intlit of string
    | `List of 'a list
    | `String of String.t ]
   as 'a) ->
  (Input_adapter.boundary_value, string list) Stdlib.result
val scenario_supplied_values :
  string ->
  ([> `Assoc of (string * 'a) list
    | `List of
        ([> `Assoc of (string * 'b) list
          | `Bool of bool
          | `Int of int
          | `Intlit of string
          | `List of 'b list
          | `String of String.t ]
         as 'b)
        list ]
   as 'a) ->
  ((String.t * Input_adapter.boundary_value) list,
   string list)
  Stdlib.result
val generated_scenario_machine_diagnostics :
  ([> `Assoc of (string * 'a) list | `String of string ] as 'a) ->
  ([> `Assoc of (string * 'b) list
    | `List of ([> `Assoc of (string * 'c) list | `String of 'd ] as 'c) list
    | `String of string ]
   as 'b) ->
  ([> `Assoc of
        (string *
         [> `Assoc of
              (string *
               [> `List of [> `String of 'd ] list
                | `Null
                | `String of string ])
              list
          | `Bool of bool
          | `String of string ])
        list ]
   list, string list)
  Stdlib.result
val scenario_exact_adapter_diagnostics :
  string ->
  ([> `Assoc of (string * 'a) list
    | `List of
        [> `Assoc of
             (string *
              [> `List of
                   [> `Assoc of
                        (string *
                         [> `Assoc of (string * [> `String of string ]) list
                          | `Bool of bool
                          | `Int of Cabol_common.Ast.integer
                          | `List of
                              [> `String of Cabol_common.Ast.identifier ]
                              list
                          | `String of Cabol_common.Ast.identifier ])
                        list ]
                   list
               | `String of String.t ])
             list ]
        list ]
   as 'a) ->
  ([> `Assoc of (string * 'b) list | `String of string ] as 'b) ->
  (string * Input_adapter.boundary_value) list ->
  (Input_adapter.phased_diagnostic list, string list)
  Stdlib.result
val scenario_exact_adapter_errors :
  string ->
  ([> `Assoc of (string * 'a) list
    | `List of
        [> `Assoc of
             (string *
              [> `List of
                   [> `Assoc of
                        (string *
                         [> `Assoc of (string * [> `String of string ]) list
                          | `Bool of bool
                          | `Int of Cabol_common.Ast.integer
                          | `List of
                              [> `String of Cabol_common.Ast.identifier ]
                              list
                          | `String of Cabol_common.Ast.identifier ])
                        list ]
                   list
               | `String of String.t ])
             list ]
        list ]
   as 'a) ->
  ([> `Assoc of (string * 'b) list | `String of string ] as 'b) ->
  String.t ->
  String.t ->
  (string * Input_adapter.boundary_value) list -> string list
val generated_scenario_replay :
  Yojson.Safe.t -> Yojson.Safe.t -> bool * string list
val private_values_redacted :
  ([< `Assoc of (string * 'a) list
    | `Bool of bool
    | `Float of 'b
    | `Int of 'c
    | `Intlit of 'd
    | `List of 'a list
    | `Null
    | `String of 'e
    | `Tuple of 'a list
    | `Variant of 'f * 'a option
    > `Bool `Null ]
   as 'a) ->
  bool
val validate_generated_invalid : Yojson.Safe.t -> bool * string list
val validate_proof_runner_raw :
  ([< `Assoc of (string * 'a) list
    | `Bool of bool
    | `Float of 'b
    | `Int of int
    | `Intlit of 'c
    | `List of 'a list
    | `Null
    | `String of String.t
    | `Tuple of 'a list
    | `Variant of 'd * 'a option
    > `Assoc `Bool `Int `List `Null `String ]
   as 'a) ->
  string list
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
val proof_runner_expectation :
  ?scenario:string ->
  ?proof_runner_succeeded:bool ->
  ?missing_digest_fields:string list ->
  string ->
  string ->
  string ->
  string ->
  string ->
  bool -> bool -> string -> string -> string -> proof_runner_raw_expectation
val proof_runner_verified :
  ?scenario:string -> string -> proof_runner_raw_expectation
val proof_runner_input_failure :
  ?scenario:string ->
  string -> string -> string -> string -> proof_runner_raw_expectation
val proof_runner_pure_blocked :
  ?scenario:string -> string -> proof_runner_raw_expectation
val proof_runner_output_failure :
  ?scenario:string ->
  string -> string -> string -> proof_runner_raw_expectation
val proof_runner_raw_expectations : proof_runner_raw_expectation list
val proof_runner_raw_expectation_matches :
  ([> `Assoc of (string * 'a) list
    | `Bool of bool
    | `List of [> `String of string ] list
    | `String of String.t ]
   as 'a) ->
  proof_runner_raw_expectation -> bool
val proof_runner_raw_exact_scenario_count :
  ([> `Assoc of (string * 'a) list
    | `Bool of bool
    | `List of [> `String of string ] list
    | `String of String.t ]
   as 'a) ->
  int
val proof_runner_known_scenario : String.t -> bool
val proof_runner_raw_scenario_match_count :
  String.t ->
  ([> `Assoc of (string * 'a) list
    | `Bool of bool
    | `List of [> `String of string ] list
    | `String of String.t ]
   as 'a) ->
  int
val validate_proof_runner_raw_scenario_marker :
  ([> `Assoc of (string * 'a) list
    | `Bool of bool
    | `List of [> `String of string ] list
    | `String of String.t ]
   as 'a) ->
  string list -> string list
val require_json_equal :
  string ->
  string list -> Yojson.Safe.t -> Yojson.Safe.t -> string list -> string list
val require_projected_json_path_equal :
  string ->
  string list ->
  Yojson.Safe.t -> Yojson.Safe.t -> string list -> string list -> string list
val validate_proof_runner_machine_projection :
  label:string ->
  ([> `Assoc of (string * 'a) list
    | `Int of int
    | `List of Yojson.Safe.t list
    | `String of String.t ]
   as 'a) ->
  ([> `Assoc of (string * 'b) list
    | `Int of int
    | `List of Yojson.Safe.t list
    | `String of String.t ]
   as 'b) ->
  string list -> string list
val validate_proof_runner_wrapper : Yojson.Safe.t -> bool * string list
val validate_direct_comparison_circuit :
  ([> `Assoc of (string * 'a) list
    | `Bool of bool
    | `Int of int
    | `List of ([> `Assoc of (string * 'b) list | `String of 'c ] as 'b) list
    | `String of String.t ]
   as 'a) ->
  string list -> string list
val validate_direct_comparison_raw :
  ([> `Assoc of (string * 'a) list
    | `Bool of bool
    | `Int of int
    | `List of
        ([> `Assoc of (string * 'b) list
          | `Bool of bool
          | `Int of int
          | `List of
              ([> `Assoc of (string * 'c) list | `String of 'd ] as 'c) list
          | `String of String.t ]
         as 'b)
        list
    | `String of String.t ]
   as 'a) ->
  string list
val direct_comparison_projection_paths : string list list
val validate_direct_comparison_manifest_projection :
  label:string ->
  [> `Assoc of (string * Yojson.Safe.t) list ] ->
  Yojson.Safe.t -> string list -> string list
val validate_direct_comparison_gate_projection :
  label:string ->
  [> `Assoc of (string * Yojson.Safe.t) list ] ->
  Yojson.Safe.t -> string list -> string list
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
val direct_comparison_scenario_expectation_for_outcome :
  string -> string -> direct_comparison_scenario_expectation option
val direct_comparison_scenario_expectation :
  string -> direct_comparison_scenario_expectation option
val direct_comparison_known_scenarios : string list
val validate_direct_comparison_scenario_contract :
  label:string ->
  string ->
  ([> `Assoc of (string * 'a) list
    | `Bool of bool
    | `Int of int
    | `List of
        ([> `Assoc of (string * 'b) list | `String of String.t ] as 'b) list
    | `String of String.t ]
   as 'a) ->
  string list -> string list
val direct_comparison_exact_scenario_count :
  ([> `Assoc of (string * 'a) list
    | `Bool of bool
    | `Int of int
    | `List of
        ([> `Assoc of (string * 'b) list | `String of String.t ] as 'b) list
    | `String of String.t ]
   as 'a) ->
  int
val validate_direct_comparison_wrapper : Yojson.Safe.t -> bool * string list
val classify :
  ([> `Assoc of (string * 'a) list | `String of string ] as 'a) ->
  artifact_kind
val validate_json : Yojson.Safe.t -> artifact_kind * bool * string list
val machine_diagnostic_count :
  ([> `Assoc of (string * 'a) list | `Int of 'b | `String of string ] as 'a) ->
  'b option
val file_result_of_json : string -> Yojson.Safe.t -> file_result
val file_result_of_path : string -> file_result
val input_files : string -> string list
val replay_path : string -> result
val has_errors : result -> bool
val exact_replay_count : result -> int
val generic_replay_count : result -> int
val file_result_to_yojson :
  file_result ->
  [> `Assoc of
       (string *
        [> `Bool of bool
         | `Int of int
         | `List of [> `String of string ] list
         | `Null
         | `String of string ])
       list ]
val to_yojson :
  result ->
  [> `Assoc of
       (string *
        [> `Int of int
         | `List of
             [> `Assoc of
                  (string *
                   [> `Bool of bool
                    | `Int of int
                    | `List of [> `String of string ] list
                    | `Null
                    | `String of string ])
                  list ]
             list
         | `String of string ])
       list ]
val to_string : result -> string
val human_summary : result -> string
