module Base = struct type t = int let visible = 1 let hidden = 2 end
module type Visible = sig val visible : int end
module Restricted = struct let hidden = 3 end
module Current = struct
  module Restricted : Visible = Base
  let visible = Restricted.visible
end
module Include = struct include Base end
let visible = Current.visible
let included = Include.visible
let local = let module M = struct let value = 4 end in M.value
let t = 5
type t = int
let value_use = t
let type_use : t = 6
module F (X : Visible) = struct let result = X.visible end
module Applied = F (Base)
let applied = Applied.result
let packed = (module Base : Visible)
let unpack (module M : Visible) = M.visible
