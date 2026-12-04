(** KERN-008a — minimal static-bound declaration for collections.

    Host-side record of a named maximum length (OCCURS / list cap) so
    M3 "visible bounds" is not vacuous. Full bound policy (static +
    param + runtime guards) is KERN-008; this slice is declaration +
    length check only.

    Patterns mirrored from CABOL: [OCCURS N TIMES],
    [txinfo_occurs_bound], copybook [MAX-*] caps. No Plutus Data, no
    CPS fold lowering. *)

(** Named static collection bound: logical name + maximum length. *)
type static_bound = {
  name : string;
  max_len : int;
}

(** [declare ~name ~max_len] builds a static bound.

    [max_len] is expected non-negative (OCCURS cardinality). Negative
    values are stored as-is; [check_len] will then reject every
    non-negative length. *)
val declare : name:string -> max_len:int -> static_bound

(** [check_len bound len] succeeds when [0 ≤ len ≤ bound.max_len].

    On failure returns [Error] with category [Rejection.Other "Bound"],
    code ["BOUND_EXCEEDED"], and a message naming the bound and lengths.
    Negative [len] is always rejected. *)
val check_len : static_bound -> int -> (unit, Rejection.t) result

(** Structural equality on name and [max_len]. *)
val equal : static_bound -> static_bound -> bool
