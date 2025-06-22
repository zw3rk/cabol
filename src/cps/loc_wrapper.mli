(** Location wrapper for CPS terms *)

open Cabol_common

(** A value with source location *)
type 'a with_loc = {
  value: 'a;
  loc: Ast.loc option;
}

(** Create a located value *)
val with_loc : ?loc:Ast.loc -> 'a -> 'a with_loc

(** Extract value discarding location *)
val value_of : 'a with_loc -> 'a

(** Extract location *)
val loc_of : 'a with_loc -> Ast.loc option

(** Map over the value preserving location *)
val map : ('a -> 'b) -> 'a with_loc -> 'b with_loc

(** Map with location access *)
val map_with_loc : ('a -> Ast.loc option -> 'b) -> 'a with_loc -> 'b with_loc