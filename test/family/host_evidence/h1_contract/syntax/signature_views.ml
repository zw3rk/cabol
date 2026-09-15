module Base = struct type t = int let value = 1 end
module Alias = Base
module type Opened = sig open Base val consume : t -> t end
module type Included = sig include module type of Base val extra : t end
module type Whole = sig module A : sig type t val value : t end type item val use : item end
module type Type_removed = Whole with type item := int
module type Module_removed = Whole with module A := Base
module type Recursive = sig module rec L : sig val run : int -> int end and R : sig val run : int -> int end end
module Open_client : Opened = struct let consume x = x end
module Include_client : Included = struct include Base let extra = value end
module Type_client : Type_removed = struct module A = Base let use = 2 end
module Module_client : Module_removed = struct type item = int let use = Base.value end
let alias = Alias.value
let opened = Open_client.consume Base.value
let included = Include_client.extra
let type_removed = Type_client.use
let module_removed = Module_client.use
module rec L : sig val run : int -> int end = struct let run n = if n = 0 then 0 else R.run (n - 1) end
and R : sig val run : int -> int end = struct let run n = if n = 0 then 0 else L.run (n - 1) end
let recursive = L.run 2
