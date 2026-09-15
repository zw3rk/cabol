module type PACKED = sig val value : int end
let unpack (module M : PACKED) = (module M : PACKED)
let guarded = function Some n when n > 0 -> n | _ -> 0
let unpack_alias ((module M : PACKED) as whole) = ((module M : PACKED), whole)
