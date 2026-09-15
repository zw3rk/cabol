let object_value = object
  method get = 0
end

class counter (initial : int) = object (self)
  val mutable value = initial
  method get = value
  method set x = value <- x
  initializer ignore self
end
class type counter_type = object method get : int end
let make = new counter 0
