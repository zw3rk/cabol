(** KERN-004 — POSIX time interval predicates (host).

    Language-neutral validity / deadline windows over
    [Types.Posix_time] (POSIX milliseconds). Used by C01-style
    time checks ([contains], [before], [after], [always], [never]).

    This is a {e host} algebra only: it does not decode Plutus
    [Interval] / [Bound] / [Extended] Data. Layout tags for on-chain
    intervals live under [Script_context.Layout.Interval]; decode
    remains a later KERN-003 slice.

    {2 Bound inclusivity}

    Finite endpoints are {b closed} (inclusive):

    - [lower = Some L] admits times [t] with [t ≥ L]
    - [upper = Some U] admits times [t] with [t ≤ U]
    - [None] is an open end: [lower = None] means −∞, [upper = None]
      means +∞

    Consequently:

    - [before t] is the half-line [(−∞, t]] ([upper = Some t])
    - [after t] is the half-line [[t, +∞)] ([lower = Some t])
    - [always] is [(−∞, +∞)] (both ends [None])
    - [never] is a canonical empty interval that [contains] nothing
      (represented with inverted finite bounds [lower > upper])

    Point equality of endpoints is by [Types.Posix_time.equal]. *)

(** Host interval: optional lower / upper POSIX times ([None] = ±∞). *)
type t = {
  lower : Types.Posix_time.t option;
  upper : Types.Posix_time.t option;
}

(** Unrestricted interval [(−∞, +∞)] — contains every finite time. *)
val always : t

(** Empty interval — [contains] is always [false].

    Canonical form uses inverted bounds so emptiness is detectable
    without a separate flag. Not every empty shape equals [never];
    use [contains] for emptiness checks. *)
val never : t

(** [contains iv t] is true when [t] lies in [iv] under closed bounds. *)
val contains : t -> Types.Posix_time.t -> bool

(** [before t] = [(−∞, t]] (inclusive upper bound). *)
val before : Types.Posix_time.t -> t

(** [after t] = [[t, +∞)] (inclusive lower bound). *)
val after : Types.Posix_time.t -> t

(** Structural equality on both optional endpoints. *)
val equal : t -> t -> bool
