[@@@warning "-32"]
let direct x = x + 1
let partial = List.map ~f:direct
let callback = List.map ~f:(fun value -> direct value)
let projected module_value = module_value.value
let labelled = String.sub ~pos:0 ~len:1 "x"
let optional ?flag value = match flag with None -> value | Some x -> x
let extension = [%identity 1]
