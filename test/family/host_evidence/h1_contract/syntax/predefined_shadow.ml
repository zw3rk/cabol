type saved = int option
type 'a option = None | Some of 'a
let local = function Some n -> n | None -> 0
let selected (x : saved) = match x with Some n -> n | None -> 0
