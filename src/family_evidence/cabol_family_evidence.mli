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
