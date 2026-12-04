let continuation = 0
type _ Effect.t += Read : int Effect.t
let handler operation = match operation with
  | effect Read, continuation -> Effect.Deep.continue continuation 1
  | _ -> 0
let after = continuation
