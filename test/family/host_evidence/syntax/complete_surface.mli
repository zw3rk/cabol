type payload = [ `A | `B of int ]
module type S = sig val value : int end
val f : ?optional:int -> label:int -> int -> int
