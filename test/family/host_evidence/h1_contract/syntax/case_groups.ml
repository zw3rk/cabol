exception Raised of int
let outside = 7
let matched value = match value with n when n > 0 -> n | n -> n
let caught value = try value () with Raised n when n > 0 -> n | Raised n -> n
let functions = function n when n > 0 -> n | n -> n
let after = outside
