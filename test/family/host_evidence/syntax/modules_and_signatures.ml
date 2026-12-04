module type S = sig
  type t
  val value : int
  module Nested : sig val nested : string end
end
module Base : S with type t = int = struct
  type t = int
  let value = 1
  module Nested = struct let nested = "ok" end
end
module Alias = Base
module Include = struct include Base end
module F (X : S) = struct let result = X.value end
module Applied = F (Base)
module Rec : sig val value : int end = struct let value = 1 end
module type For_test = sig val value : int end
external host_primitive : int -> int = "host_primitive"
let constrained = (module Base : S)
