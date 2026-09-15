module Base = struct let visible = 1 let hidden = 2 end
module Restricted = struct let hidden = 3 end
module Restricted : sig val visible : int val hidden : int end = Base
let present = Restricted.hidden
