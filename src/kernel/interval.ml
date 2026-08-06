(** KERN-004 — POSIX time interval predicates (implementation).

    Closed finite bounds; [None] ends are ±∞. See [interval.mli]. *)

type t = {
  lower : Types.Posix_time.t option;
  upper : Types.Posix_time.t option;
}

let always = { lower = None; upper = None }

(* Canonical empty: lower > upper so no finite t can satisfy both ends. *)
let never =
  {
    lower = Some (Types.Posix_time.of_z Z.one);
    upper = Some (Types.Posix_time.of_z Z.zero);
  }

let before t = { lower = None; upper = Some t }

let after t = { lower = Some t; upper = None }

let contains (iv : t) (t : Types.Posix_time.t) : bool =
  let ge_lower =
    match iv.lower with
    | None -> true
    | Some l -> Types.Posix_time.compare t l >= 0
  in
  let le_upper =
    match iv.upper with
    | None -> true
    | Some u -> Types.Posix_time.compare t u <= 0
  in
  ge_lower && le_upper

let option_equal eq a b =
  match (a, b) with
  | None, None -> true
  | Some x, Some y -> eq x y
  | None, Some _ | Some _, None -> false

let equal a b =
  option_equal Types.Posix_time.equal a.lower b.lower
  && option_equal Types.Posix_time.equal a.upper b.upper
