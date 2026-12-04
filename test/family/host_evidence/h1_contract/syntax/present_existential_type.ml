type a = int
type packed = Pack : 'a -> packed
let unpack (Pack (type a) (x : a)) = ignore x
let after (x : a) = x
