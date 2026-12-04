module Source = struct let value = 1 end
module Opened = struct open Source let selected = value end
let absent = Opened.value
