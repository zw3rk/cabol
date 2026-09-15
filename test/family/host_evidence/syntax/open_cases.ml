module Source = struct
  let value = 1
end

open Source

let opened = value
let opened_expression = Source.(value)
