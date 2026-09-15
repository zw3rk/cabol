module Outer : sig
  module Inner : sig type t val run : t -> t end
  module type For_test = sig val checked : int end
end
val use : int -> int
