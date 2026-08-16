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

    val private_output :
      Slot.t -> absolute_path:string -> (t, error) result
  end

  module Invocation : sig
    type t
    val argv : t -> string array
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
