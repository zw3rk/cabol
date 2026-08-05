(** KERN-001 — nominal Cardano host types (implementation). *)

module type STRING_NOMINAL = sig
  type t
  val of_string : string -> t
  val to_string : t -> string
  val equal : t -> t -> bool
  val compare : t -> t -> int
end

module type Z_NOMINAL = sig
  type t
  val of_z : Z.t -> t
  val to_z : t -> Z.t
  val of_string : string -> t
  val to_string : t -> string
  val equal : t -> t -> bool
  val compare : t -> t -> int
end

(** Generative string nominal: each application yields a distinct [t]. *)
module Make_string () : STRING_NOMINAL = struct
  type t = string
  let of_string s = s
  let to_string t = t
  let equal = String.equal
  let compare = String.compare
end

(** Generative Z.t nominal: each application yields a distinct [t]. *)
module Make_z () : Z_NOMINAL = struct
  type t = Z.t
  let of_z z = z
  let to_z t = t
  let of_string s = Z.of_string s
  let to_string = Z.to_string
  let equal = Z.equal
  let compare = Z.compare
end

module Policy_id = Make_string ()
module Currency_symbol = Policy_id
module Token_name = Make_string ()
module Pub_key_hash = Make_string ()
module Script_hash = Make_string ()
module Tx_id = Make_string ()
module Datum_hash = Make_string ()

module Lovelace = Make_z ()
module Token_amount = Make_z ()
module Posix_time = Make_z ()
module Slot = Make_z ()
module Epoch = Make_z ()
module Bps = Make_z ()
