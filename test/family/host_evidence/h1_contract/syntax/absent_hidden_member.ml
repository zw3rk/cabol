module Base = struct let visible = 1 let hidden = 2 end
module Restricted = struct let hidden = 3 end
let absent = let module Restricted : sig val visible : int end = Base in Restricted.hidden
