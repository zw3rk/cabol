module Outer = struct module Inner = struct let value = 1 end end
module Nested = struct open Outer.Inner let selected = value end
module Anonymous = struct open struct let local = 2 end let selected = local end
let nested = Nested.selected
let anonymous = Anonymous.selected
