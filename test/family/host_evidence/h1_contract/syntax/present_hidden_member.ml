module Base = struct let visible = 1 let hidden = 2 end
module Restricted = struct let hidden = 3 end
let present = let module Restricted : sig val visible : int val hidden : int end = Base in Restricted.hidden
