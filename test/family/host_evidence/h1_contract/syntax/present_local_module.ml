module M = struct let value = 0 end
let local = let module M = struct let value = 1 end in M.value
let after = M.value
