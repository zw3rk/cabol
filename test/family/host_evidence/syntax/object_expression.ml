let object_value = object
  method get = 0
end

class counter (initial : int) = object
  val mutable value = initial
  method get = value
end
