type a = int
type packed = Pack : 'a -> packed
let continuation = 7
let index = 11
let loop bound = for index = 0 to bound do ignore index done
let after_loop = index
type _ Effect.t += Tick : int Effect.t
let handle value =
  match value with
  | effect Tick, continuation -> Effect.Deep.continue continuation 1
  | _ -> 0
let after_effect = continuation
let existential (Pack (type a) (x : a)) = let inside : a = x in ignore inside
let outside : a = 1
