module type NOMINAL = sig
  type t
  val of_string : string -> t option
  val to_string : t -> string
  val equal : t -> t -> bool
end

module Language_id : NOMINAL
module Language_version : NOMINAL
module Route_profile_id : NOMINAL
module Cell_id : NOMINAL
module Purpose : NOMINAL
module Operation : NOMINAL
module Specialization_id : NOMINAL
module Sha256_hex : NOMINAL

module Identity : sig
  type t
  val equal : t -> t -> bool
  val language_id : t -> Language_id.t
  val language_version : t -> Language_version.t
  val route_profile_id : t -> Route_profile_id.t
  val cell_id : t -> Cell_id.t
  val purpose : t -> Purpose.t
  val operation : t -> Operation.t
  val specialization_id : t -> Specialization_id.t option
  val route_profile_sha256 : t -> Sha256_hex.t
end

module Route_authority : sig
  type t
  val lookup : Route_profile_id.t -> t option
  val count : unit -> int
  val identity : t -> Identity.t
  val profile_payload : t -> bytes
end

(** Production registry for the forty family compile routes. *)
module Family_production_registry : sig
  val count : unit -> int

  val route_profile_id :
    language_id:string -> cell_id:string -> variant:string -> string
end

module Route_profile_d1 : sig
  module Slot_id : NOMINAL

  module Source_suffix : sig
    type t
    val to_string : t -> string
    val equal : t -> t -> bool
  end

  type case_class = Positive | Negative | Invalid

  type artifact_kind =
    | Uplc
    | Compact_uplc
    | Source_map
    | Fingerprint
    | Blueprint
    | Flat
    | Double_cbor

  type input_role =
    | Case_source
    | File_input of artifact_kind
    | Runtime_fixture
    | Runtime_arguments

  type output_role = Artifact_output of artifact_kind

  type direction = Input of input_role | Output of output_role

  type path_policy =
    | Case_source_path
    | Root_relative_input
    | Whole_token
    | Private_route_output

  type capability =
    | Compile
    | Check
    | Eval
    | Cost
    | Version
    | Invalid_case
    | File_input_capability of artifact_kind
    | Runtime_fixture_capability
    | Runtime_arguments_capability
    | Artifact_output_capability of artifact_kind

  type publication = No_publication | Atomic_outputs

  type exit_disposition = Success | Controlled_reject | Evidence_error

  module Exit_policy : sig
    type t
    val entries : t -> (int * exit_disposition) array
    val classify : t -> int -> exit_disposition
  end

  module Slot : sig
    type t
    val id : t -> Slot_id.t
    val direction : t -> direction
    val path_policy : t -> path_policy
    val exact_cardinality : t -> int
    val output_leaf : t -> string option
  end

  type token =
    | Fixed of string
    | Slot of Slot.t

  module Template : sig
    type t
    val tokens : t -> token array
    val slots : t -> Slot.t array
    val find_slot : t -> Slot_id.t -> Slot.t option
    val executable_token : t -> string
  end

  module Binding : sig
    type t
    type error

    val case_source :
      Slot.t -> absolute_path:string -> (t, error) result

    val root_relative_file :
      Slot.t -> absolute_path:string -> (t, error) result

    val whole_tokens :
      Slot.t -> string array -> (t, error) result

    (** Bind one output leaf to its exact absolute path and process directory.
        Every output in an invocation must share the same directory. *)
    val private_output :
      Slot.t -> absolute_path:string -> route_cwd:string -> argv_token:string ->
      (t, error) result
  end

  module Invocation : sig
    type t
    val argv : t -> string array

    (** [None] for profiles without private outputs: preserve the caller cwd. *)
    val cwd : t -> string option
    val profile_sha256 : t -> Sha256_hex.t
  end

  type instantiate_error

  val source_suffix : Route_authority.t -> Source_suffix.t
  val case_classes : Route_authority.t -> case_class array
  val capabilities : Route_authority.t -> capability array
  val publication : Route_authority.t -> publication
  val exit_policy : Route_authority.t -> Exit_policy.t
  val template : Route_authority.t -> Template.t
  val profile_sha256 : Route_authority.t -> Sha256_hex.t

  val instantiate :
    Route_authority.t ->
    case_class:case_class ->
    Binding.t array ->
    (Invocation.t, instantiate_error) result
end

module Receipt_r1 : sig
  type error
  type error_code
  val error_code : error -> error_code
  val error_path : error -> string
  val error_message : error -> string
  module Parsed : sig
    type t
    val identity : t -> Identity.t
    val raw_bytes : t -> bytes
    val raw_sha256 : t -> Sha256_hex.t
    val identity_transcript : t -> bytes
    val identity_sha256 : t -> Sha256_hex.t
  end
  module Accepted : sig
    type t
    val identity : t -> Identity.t
    val authority : t -> Route_authority.t
    val raw_sha256 : t -> Sha256_hex.t
    val identity_sha256 : t -> Sha256_hex.t
  end
  val parse_raw : bytes -> (Parsed.t, error) result
  val authorize : Parsed.t -> (Accepted.t, error) result
  val parse_accepted : bytes -> (Accepted.t, error) result
end

(** R2 binds exact artifact bytes to an already accepted R1/R1A1 route.

    It is an in-memory receipt layer only. It does not read files, execute a
    route, enroll authority, or claim that a bundle was published. *)
module Artifact_receipt_r2 : sig
  type error_code =
    | Invalid_generation
    | Invalid_path
    | Empty_bytes
    | Length_mismatch
    | Digest_mismatch
    | Generation_mismatch
    | Diagnostic_code_mismatch
    | Diagnostic_span_mismatch
    | Invalid_source_path_mismatch
    | Source_path_mismatch
    | Artifact_path_mismatch
    | Optional_artifact_mismatch
    | Route_profile_mismatch

  type error
  val error_code : error -> error_code
  val error_message : error -> string
  val string_of_error_code : error_code -> string

  module Generation : sig
    type t
    val capture : bytes -> (t, error) result
    val exact_bytes : t -> bytes
    val sha256 : t -> Sha256_hex.t
  end

  module File_fact : sig
    type t
    val capture :
      generation:Generation.t ->
      path:string ->
      bytes:bytes ->
      declared_length:int ->
      declared_sha256:Sha256_hex.t ->
      (t, error) result
    val generation : t -> Generation.t
    val path : t -> string
    val bytes : t -> bytes
    val length : t -> int
    val sha256 : t -> Sha256_hex.t
  end

  module Diagnostic_code : sig
    type t
    val of_string : string -> t option
    val to_string : t -> string
    val equal : t -> t -> bool
  end

  module Span : sig
    type t
    val make :
      line_start:int -> column_start:int -> line_end:int -> column_end:int ->
      t option
    val line_start : t -> int
    val column_start : t -> int
    val line_end : t -> int
    val column_end : t -> int
    val equal : t -> t -> bool
  end

  module Invalid_source : sig
    type t
    val capture :
      file:File_fact.t ->
      expected_code:Diagnostic_code.t ->
      expected_span:Span.t ->
      observed_code:Diagnostic_code.t ->
      observed_span:Span.t ->
      (t, error) result
    val file : t -> File_fact.t
    val diagnostic_code : t -> Diagnostic_code.t
    val diagnostic_span : t -> Span.t
  end

  module Optional_file : sig
    type state = Absent | Present
    type t
    val absent : t
    val present : File_fact.t -> t
    val state : t -> state
    val file : t -> File_fact.t option
  end

  module Candidate : sig
    type t
    val create :
      generation:Generation.t ->
      source:File_fact.t ->
      invalid_source:Invalid_source.t ->
      pretty_uplc:File_fact.t ->
      compact_uplc:File_fact.t ->
      source_map:File_fact.t ->
      fingerprint:File_fact.t ->
      blueprint:Optional_file.t ->
      (t, error) result
  end

  module Accepted : sig
    type t
    val authority : t -> Route_authority.t
    val generation : t -> Generation.t
    val group_sha256 : t -> Sha256_hex.t
    val source : t -> File_fact.t
    val invalid_source : t -> Invalid_source.t
    val pretty_uplc : t -> File_fact.t
    val compact_uplc : t -> File_fact.t
    val source_map : t -> File_fact.t
    val fingerprint : t -> File_fact.t
    val blueprint : t -> Optional_file.t
  end

  val accept :
    Receipt_r1.Accepted.t -> Candidate.t -> (Accepted.t, error) result
end

(** R3 binds one retained runtime observation to an accepted R2 artifact
    generation. It records no cost, execution, or publication authority. *)
module Retained_vector_r3 : sig
  type error_code =
    | Length_mismatch
    | Digest_mismatch
    | Payload_role_mismatch
    | Cross_vector_substitution
    | Generation_mismatch
    | Purpose_mismatch
    | Route_identity_mismatch
    | Tool_state_mismatch
    | Outcome_mismatch
    | Unsupported_evidence
    | Tool_unavailable_evidence
    | Execution_error_evidence
    | Infrastructure_error_evidence
    | Receipt_mismatch
    | Duplicate_vector
    | Missing_vector
    | Unexpected_vector
    | Expected_outcome_mismatch
    | Cardinality_unfrozen

  type error
  val error_code : error -> error_code
  val error_message : error -> string
  val string_of_error_code : error_code -> string

  module Vector_id : NOMINAL
  module Tool_name : NOMINAL
  module Tool_version : NOMINAL

  type exact_role = Retained_input | Script_context

  module Exact_bytes : sig
    type t
    val capture :
      generation:Artifact_receipt_r2.Generation.t ->
      vector_id:Vector_id.t ->
      role:exact_role ->
      bytes:bytes ->
      declared_length:int ->
      declared_sha256:Sha256_hex.t ->
      (t, error) result
    val generation : t -> Artifact_receipt_r2.Generation.t
    val vector_id : t -> Vector_id.t
    val role : t -> exact_role
    val bytes : t -> bytes
    val length : t -> int
    val sha256 : t -> Sha256_hex.t
  end

  type support_state = Supported | Unsupported | Unavailable

  module Tool : sig
    type t
    val capture :
      generation:Artifact_receipt_r2.Generation.t ->
      vector_id:Vector_id.t ->
      name:Tool_name.t ->
      version:Tool_version.t option ->
      support:support_state ->
      (t, error) result
    val generation : t -> Artifact_receipt_r2.Generation.t
    val vector_id : t -> Vector_id.t
    val name : t -> Tool_name.t
    val version : t -> Tool_version.t option
    val support : t -> support_state
  end

  type expected_outcome = Accept | Reject

  type actual_outcome =
    | Actual_accept
    | Actual_reject
    | Actual_unsupported
    | Actual_tool_unavailable
    | Actual_execution_error
    | Actual_infrastructure_error

  module Vector : sig
    type t
    val seal :
      Artifact_receipt_r2.Accepted.t ->
      id:Vector_id.t ->
      purpose:Purpose.t ->
      route_profile_id:Route_profile_id.t ->
      input:Exact_bytes.t ->
      context:Exact_bytes.t ->
      expected:expected_outcome ->
      actual:actual_outcome ->
      tool:Tool.t ->
      (t, error) result
    val artifact_receipt : t -> Artifact_receipt_r2.Accepted.t
    val id : t -> Vector_id.t
    val purpose : t -> Purpose.t
    val route_profile_id : t -> Route_profile_id.t
    val input : t -> Exact_bytes.t
    val context : t -> Exact_bytes.t
    val expected : t -> expected_outcome
    val actual : t -> actual_outcome
    val tool : t -> Tool.t
    val sha256 : t -> Sha256_hex.t
  end

  module Complete_set : sig
    type t
    val seal :
      Artifact_receipt_r2.Accepted.t ->
      Vector.t array ->
      (t, error) result
    val artifact_receipt : t -> Artifact_receipt_r2.Accepted.t
    val vectors : t -> Vector.t array
    val sha256 : t -> Sha256_hex.t
  end
end

(** R4 binds exact cost and serialization facts to one accepted R3 vector.

    It is an in-memory receipt layer only. [Uncosted] and unavailable states
    remain explicit facts. It does not execute tools, compare languages,
    enroll authority, or claim publication. *)
module Cost_serialization_r4 : sig
  type error_code =
    | Empty_bytes
    | Length_mismatch
    | Digest_mismatch
    | Serialization_role_mismatch
    | Cross_vector_substitution
    | Generation_mismatch
    | Tool_state_mismatch
    | Cost_state_mismatch
    | Serialization_state_mismatch
    | Receipt_mismatch

  type error
  val error_code : error -> error_code
  val error_message : error -> string
  val string_of_error_code : error_code -> string

  module Natural : NOMINAL
  module Ledger_era : NOMINAL
  module Reason : NOMINAL

  type tool_state = Available | Unsupported | Tool_unavailable

  module Tool : sig
    type t
    val capture :
      Retained_vector_r3.Vector.t ->
      name:Retained_vector_r3.Tool_name.t ->
      version:Retained_vector_r3.Tool_version.t option ->
      state:tool_state ->
      (t, error) result
    val generation : t -> Artifact_receipt_r2.Generation.t
    val vector_id : t -> Retained_vector_r3.Vector_id.t
    val vector_sha256 : t -> Sha256_hex.t
    val name : t -> Retained_vector_r3.Tool_name.t
    val version : t -> Retained_vector_r3.Tool_version.t option
    val state : t -> tool_state
  end

  type cost_state = Measured | Uncosted | Cost_unavailable

  module Cost : sig
    type t
    val capture :
      Retained_vector_r3.Vector.t ->
      state:cost_state ->
      cpu:Natural.t option ->
      memory:Natural.t option ->
      ledger_era:Ledger_era.t option ->
      cost_model_sha256:Sha256_hex.t option ->
      reason:Reason.t option ->
      tool:Tool.t ->
      (t, error) result
    val generation : t -> Artifact_receipt_r2.Generation.t
    val vector_id : t -> Retained_vector_r3.Vector_id.t
    val vector_sha256 : t -> Sha256_hex.t
    val state : t -> cost_state
    val cpu : t -> Natural.t option
    val memory : t -> Natural.t option
    val ledger_era : t -> Ledger_era.t option
    val cost_model_sha256 : t -> Sha256_hex.t option
    val reason : t -> Reason.t option
    val tool : t -> Tool.t
  end

  type serialization_role = Raw_flat | Validated_flat | Double_cbor
  type serialization_state = Observed | Serialization_unavailable

  module Serialization : sig
    type t
    val capture :
      Retained_vector_r3.Vector.t ->
      role:serialization_role ->
      state:serialization_state ->
      bytes:bytes option ->
      declared_length:int option ->
      declared_sha256:Sha256_hex.t option ->
      reason:Reason.t option ->
      tool:Tool.t ->
      (t, error) result
    val generation : t -> Artifact_receipt_r2.Generation.t
    val vector_id : t -> Retained_vector_r3.Vector_id.t
    val vector_sha256 : t -> Sha256_hex.t
    val role : t -> serialization_role
    val state : t -> serialization_state
    val bytes : t -> bytes option
    val length : t -> int option
    val sha256 : t -> Sha256_hex.t option
    val reason : t -> Reason.t option
    val tool : t -> Tool.t
  end

  module Accepted : sig
    type t
    val seal :
      Retained_vector_r3.Vector.t ->
      cost:Cost.t ->
      raw_flat:Serialization.t ->
      validated_flat:Serialization.t ->
      double_cbor:Serialization.t ->
      (t, error) result
    val vector : t -> Retained_vector_r3.Vector.t
    val cost : t -> Cost.t
    val raw_flat : t -> Serialization.t
    val validated_flat : t -> Serialization.t
    val double_cbor : t -> Serialization.t
    val sha256 : t -> Sha256_hex.t
  end
end

(** D3 publication input binds one complete R3 vector set to exactly one
    accepted R4 cost/serialization fact per vector. It performs no I/O,
    execution, comparison, route enrollment, or publication. *)
module Publication_input_d3 : sig
  type error_code =
    | Receipt_mismatch
    | Generation_mismatch
    | Missing_r4_fact
    | Duplicate_r4_fact
    | Unexpected_r4_fact
    | Vector_receipt_mismatch

  type error
  val error_code : error -> error_code
  val error_message : error -> string
  val string_of_error_code : error_code -> string

  module Accepted : sig
    type t
    val artifact_receipt : t -> Artifact_receipt_r2.Accepted.t
    val retained_vectors : t -> Retained_vector_r3.Complete_set.t
    val r4_facts : t -> Cost_serialization_r4.Accepted.t array
    val fact_root : t -> Sha256_hex.t
  end

  val seal :
    Artifact_receipt_r2.Accepted.t ->
    Retained_vector_r3.Complete_set.t ->
    Cost_serialization_r4.Accepted.t array ->
    (Accepted.t, error) result
end

(** Closed invalid-route machine diagnostic for family publication routes. *)
module Family_diagnostic_v1 : sig
  type error_code =
    | Invalid_schema
    | Invalid_code
    | Invalid_span
    | Missing_field
    | Unexpected_field

  type error
  val error_code : error -> error_code
  val error_message : error -> string
  val string_of_error_code : error_code -> string
  val schema_id : string

  type t
  val of_json : Yojson.Basic.t -> (t, error) result
  val to_json : t -> Yojson.Basic.t
  val code : t -> Artifact_receipt_r2.Diagnostic_code.t
  val span : t -> Artifact_receipt_r2.Span.t
  val equal : t -> t -> bool
  val make :
    code:Artifact_receipt_r2.Diagnostic_code.t ->
    span:Artifact_receipt_r2.Span.t ->
    t
  val encode_stderr : t -> string
end

(** Map a located frontend error to the family machine diagnostic line. *)
module Family_diagnostic_cli : sig
  val stderr_line :
    code:string ->
    line_start:int ->
    column_start:int ->
    line_end:int ->
    column_end:int ->
    string option
end

(** R5 compares two sealed D3 publication inputs from independent runs of the
    same route. It performs no I/O, execution, or cross-language comparison. *)
module Reproducibility_r5 : sig
  type error_code =
    | Route_mismatch
    | Generation_not_distinct
    | Vector_cardinality_mismatch
    | Vector_id_mismatch
    | Artifact_mismatch
    | Vector_semantics_mismatch
    | R4_fact_mismatch

  type error
  val error_code : error -> error_code
  val error_message : error -> string
  val string_of_error_code : error_code -> string

  module Reproducible : sig
    type t
    val first : t -> Publication_input_d3.Accepted.t
    val second : t -> Publication_input_d3.Accepted.t
    val sha256 : t -> Sha256_hex.t
  end

  val seal :
    Publication_input_d3.Accepted.t ->
    Publication_input_d3.Accepted.t ->
    (Reproducible.t, error) result
end

(** Typed L4 census facts: closed JSON schema plus optional root binding. *)
module L4_facts_v1 : sig
  type error_code =
    | Invalid_schema
    | Invalid_root
    | Invalid_diagnostic
    | Missing_field
    | Unexpected_field

  type error
  val error_code : error -> error_code
  val error_message : error -> string
  val string_of_error_code : error_code -> string
  val schema_id : string

  type t
  val of_json : Yojson.Basic.t -> (t, error) result
  val to_json : t -> Yojson.Basic.t
  val publication_input_root : t -> Sha256_hex.t
  val reproducibility_root : t -> Sha256_hex.t
  val diagnostic : t -> Family_diagnostic_v1.t
  val route_enrolled : t -> bool
  val accepts_publication :
    t ->
    Publication_input_d3.Accepted.t ->
    Reproducibility_r5.Reproducible.t ->
    bool
end
