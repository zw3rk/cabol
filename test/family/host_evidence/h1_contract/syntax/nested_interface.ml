module Outer = struct
  module Inner = struct type t = int let run x = x end
  module type For_test = sig val checked : int end
end
let use x = x
