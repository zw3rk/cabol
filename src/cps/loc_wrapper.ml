(** Location wrapper for CPS terms *)

open Cabol_common

type 'a with_loc = {
  value: 'a;
  loc: Ast.loc option;
}

let with_loc ?loc value = { value; loc }

let value_of t = t.value

let loc_of t = t.loc

let map f t = { value = f t.value; loc = t.loc }

let map_with_loc f t = { value = f t.value t.loc; loc = t.loc }