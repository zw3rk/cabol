module Defaults = struct let offset = 2 end
class base = object method inherited = 1 end
class counter initial =
  let start = initial + 1 in
  let open Defaults in
  object (self)
    inherit base as parent
    val first = start + offset
    method get = later
    method set x = later <- x
    method inherited_use = parent#inherited
    method self_use = self#get
    val mutable later = initial
    initializer ignore self
  end
class type counter_type = object method get : int end
let make = new counter 0
let annotated : counter_type = (new counter 0 :> counter_type)
let dispatch (receiver : < get : int; .. >) = receiver#get
