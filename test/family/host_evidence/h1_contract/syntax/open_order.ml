let x = 0
module Early = struct let x = 1 let fallback = 11 end
module Late = struct let x = 2 end
let before = x
open Early
let early = x
let x = 3
let local = x
open Late
let late = x
let fallback_use = fallback
let local_open = let open Early in x
let after_local_open = x
module Captured = Early
module Rebinding = struct
  module Early = struct let x = 4 end
  let captured = Captured.x
  let rebound = Early.x
end
let nested = let module M = struct let x = 5 end in M.x
