module Source = struct let value = 1 end
module Opened = struct include Source let selected = value end
let present = Opened.value
