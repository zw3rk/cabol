let run (x : Nested_interface.Outer.Inner.t) = Nested_interface.Outer.Inner.run x
module Checked : Nested_interface.Outer.For_test = struct let checked = 1 end
let checked = Checked.checked
