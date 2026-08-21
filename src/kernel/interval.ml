(** KERN-004 — POSIX time interval predicates (implementation).

    Plutus V3 [Interval] semantics: finite lower bounds are inclusive by
    default, finite upper bounds exclusive by default, and the two
    closure flags mirror Plutus [Bound] closure booleans — they can
    tighten or loosen either endpoint. [None] ends are ±∞. See
    [interval.mli]. *)

type t = {
  lower : Types.Posix_time.t option;
  lower_closed : bool;  (** finite lower bound inclusive? (Plutus default: true) *)
  upper : Types.Posix_time.t option;
  upper_closed : bool;  (** finite upper bound inclusive? (Plutus default: false) *)
}

let always =
  { lower = None; lower_closed = true; upper = None; upper_closed = false }

(* Canonical empty: lower > upper so no finite t can satisfy both ends
   under any closure combination. *)
let never =
  {
    lower = Some (Types.Posix_time.of_z Z.one);
    lower_closed = true;
    upper = Some (Types.Posix_time.of_z Z.zero);
    upper_closed = false;
  }

let make ?(lower_closed = true) ?(upper_closed = false) ~lower ~upper () =
  { lower; lower_closed; upper; upper_closed }

(* Upper-exclusive half-line — the Plutus [strictTo t] shape (Plutus
   [to t] is upper-CLOSED). *)
let before t =
  { lower = None; lower_closed = true; upper = Some t; upper_closed = false }

(* Plutus [from t]: [t, +∞) — lower bound inclusive, as on chain. *)
let after t =
  { lower = Some t; lower_closed = true; upper = None; upper_closed = false }

let contains (iv : t) (t : Types.Posix_time.t) : bool =
  let ge_lower =
    match iv.lower with
    | None -> true
    | Some l ->
        if iv.lower_closed then Types.Posix_time.compare t l >= 0
        else Types.Posix_time.compare t l > 0
  in
  let lt_upper =
    match iv.upper with
    | None -> true
    | Some u ->
        if iv.upper_closed then Types.Posix_time.compare t u <= 0
        else Types.Posix_time.compare t u < 0
  in
  ge_lower && lt_upper

let option_equal eq a b =
  match (a, b) with
  | None, None -> true
  | Some x, Some y -> eq x y
  | None, Some _ | Some _, None -> false

let equal a b =
  option_equal Types.Posix_time.equal a.lower b.lower
  && option_equal Types.Posix_time.equal a.upper b.upper
  && Bool.equal a.lower_closed b.lower_closed
  && Bool.equal a.upper_closed b.upper_closed
