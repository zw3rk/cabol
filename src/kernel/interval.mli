(** KERN-004 — POSIX time interval predicates (host).

    Language-neutral validity / deadline windows over
    [Types.Posix_time] (POSIX milliseconds). Used by C01-style
    time checks ([contains], [before], [after], [always], [never]).

    This is a {e host} algebra only: it does not decode Plutus
    [Interval] / [Bound] / [Extended] Data. Layout tags for on-chain
    intervals live under [Script_context.Layout.Interval]; decode
    remains a later KERN-003 slice.

    {2 Bound inclusivity (Plutus V3 alignment)}

    Endpoint inclusivity follows Plutus [Ledger.Interval]: finite
    {b lower bounds are inclusive} and finite {b upper bounds
    exclusive} by default — [interval a b], [from a] and [to b] on
    chain all have this shape. Each endpoint carries an explicit
    closure flag mirroring the Plutus [Bound] closure boolean, so a
    decoded bound can tighten or loosen the default:

    - [lower = Some L, lower_closed = true] admits [t ≥ L];
      [lower_closed = false] (strict lower bound) admits [t > L]
    - [upper = Some U, upper_closed = false] admits [t < U];
      [upper_closed = true] (closed upper bound) admits [t ≤ U]
    - [None] is an open end: [lower = None] means −∞, [upper = None]
      means +∞

    Consequently:

    - [before t] is the half-line [(−∞, t)] — Plutus [to t], whose
      upper bound is exclusive
    - [after t] is the half-line [[t, +∞)] — Plutus [from t], whose
      lower bound is inclusive
    - [always] is [(−∞, +∞)] (both ends [None])
    - [never] is a canonical empty interval that [contains] nothing
      (represented with inverted finite bounds [lower > upper])
    - a default-closure point interval [make ~lower:(Some t)
      ~upper:(Some t) ()] is EMPTY ([t, t)); a containing point needs
      [~upper_closed:true]

    Point equality of endpoints is by [Types.Posix_time.equal]. *)

(** Host interval: optional lower / upper POSIX times ([None] = ±∞) with
    Plutus closure flags per finite endpoint. *)
type t = {
  lower : Types.Posix_time.t option;
  lower_closed : bool;
  upper : Types.Posix_time.t option;
  upper_closed : bool;
}

(** Unrestricted interval [(−∞, +∞)] — contains every finite time. *)
val always : t

(** Empty interval — [contains] is always [false].

    Canonical form uses inverted bounds so emptiness is detectable
    without a separate flag. Not every empty shape equals [never];
    use [contains] for emptiness checks. *)
val never : t

(** Build an interval with explicit endpoints.

    Defaults are the Plutus V3 closures: lower inclusive
    ([lower_closed = true]), upper exclusive ([upper_closed = false]).
    Pass [~lower_closed:false] for a strict lower bound or
    [~upper_closed:true] for a closed upper bound, exactly as the
    on-chain [Bound] closure booleans dictate. *)
val make :
  ?lower_closed:bool ->
  ?upper_closed:bool ->
  lower:Types.Posix_time.t option ->
  upper:Types.Posix_time.t option ->
  unit ->
  t

(** [contains iv t] is true when [t] lies in [iv] under the interval's
    endpoint closures (lower-inclusive / upper-exclusive by default). *)
val contains : t -> Types.Posix_time.t -> bool

(** [before t] = [(−∞, t)] (exclusive upper bound, Plutus [to t]). *)
val before : Types.Posix_time.t -> t

(** [after t] = [[t, +∞)] (inclusive lower bound, Plutus [from t]). *)
val after : Types.Posix_time.t -> t

(** Structural equality on both optional endpoints and both closure
    flags. *)
val equal : t -> t -> bool
