module type S = sig val value : int end
module X = struct let value = 1 end
module F (X : S) = struct let result = X.value end
let after = X.value
