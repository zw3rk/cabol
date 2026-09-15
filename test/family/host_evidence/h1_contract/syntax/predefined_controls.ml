let bare (x : int option) = match x with Some n -> n | None -> 0
let list_pattern = function head :: _ -> head | [] -> 0
let flag = function true -> false | false -> true
type saved_option = int option
exception Raised of int
module Shadow = struct
  type int = Local
  type 'a option = None | Some of 'a
  let local (x : int option) = match x with Some n -> n | None -> Local
end
open Shadow
let selected (x : saved_option) = match x with Some n -> n | None -> 0
let exception_pattern = function Raised n -> n | _ -> 0
