let optional ?flag value =
  match flag with None -> value | Some x -> x

let optional_call = optional 1
