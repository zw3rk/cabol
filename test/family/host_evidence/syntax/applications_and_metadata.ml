[@@@warning "-32"]
let direct x = x + 1
let map ~f xs = List.map f xs
type callable = { apply : int -> int }
let partial = map ~f:direct [1]
let callback = map ~f:(fun value -> direct value) [1]
type box = { value : int }
let projected module_value = module_value.value
let projection_call record = record.apply 1
let projected_result = projection_call { apply = direct }
let labelled = String.sub "x" 0 1
let optional ?flag value = match flag with None -> value | Some x -> x
let extension = 1 [@host_evidence_metadata]
