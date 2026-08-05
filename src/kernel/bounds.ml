(** KERN-008a — minimal static-bound declaration (implementation). *)

type static_bound = {
  name : string;
  max_len : int;
}

let declare ~name ~max_len = { name; max_len }

let check_len (b : static_bound) (len : int) : (unit, Rejection.t) result =
  if len >= 0 && len <= b.max_len then Ok ()
  else
    Error
      (Rejection.make (Rejection.Other "Bound") ~code:"BOUND_EXCEEDED"
         ~message:
           (b.name ^ ": length " ^ string_of_int len ^ " exceeds max_len "
          ^ string_of_int b.max_len))

let equal a b = String.equal a.name b.name && a.max_len = b.max_len
