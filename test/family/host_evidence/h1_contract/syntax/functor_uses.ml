module M = Map.Make (String)
module S = Set.Make (Int)
module Apply () = struct let value = 3 end
module Result = Apply ()
let map = M.empty
let set = S.empty
let unit_result = Result.value
