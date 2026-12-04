module Base : sig type t = int val value : t end
module Alias = Base
module type Opened = sig open Base val consume : t -> t end
module type Included = sig include module type of Base val extra : t end
module type Whole = sig module A : sig type t val value : t end type item val use : item end
module type Type_removed = Whole with type item := int
module type Module_removed = Whole with module A := Base
module type Recursive = sig module rec L : sig val run : int -> int end and R : sig val run : int -> int end end
module Open_client : Opened
module Include_client : Included
module Type_client : Type_removed
module Module_client : Module_removed
val alias : int
val opened : int
val included : int
val type_removed : int
val module_removed : Module_client.item
module rec L : sig val run : int -> int end and R : sig val run : int -> int end
val recursive : int
