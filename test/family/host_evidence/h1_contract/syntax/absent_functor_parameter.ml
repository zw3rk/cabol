module type S = sig val value : int end
module F (X : S) = struct let result = X.value end
let after = X.value
