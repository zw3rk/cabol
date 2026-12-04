(** KERN-005 — sparse multi-asset Value algebra (host).

    Finite sparse mapping of asset classes to quantities, plus an explicit
    lovelace (ADA) component. Pure functions only; no Plutus Data encoding
    in this slice.

    {2 Lovelace encoding (design choice)}

    {b Explicit field, not empty-policy key.} Host [t] stores ADA in a
    dedicated [lovelace] component of type [Types.Lovelace.t]. Non-ADA
    assets live in a sparse map keyed by [{ policy; name }].

    This differs from the ledger/Plutus Data convention where ADA is the
    entry under empty policy id × empty token name. The host form prefers
    nominal type safety ([Lovelace] vs [Token_amount]) and a clear
    [of_lovelace] / [lovelace] API. On-chain Data encode/decode (later
    KERN-003 / Value→Data) will map empty-policy/empty-name ↔ this field.

    Empty [Policy_id] / [Token_name] in [singleton] / [get] are treated as
    ordinary asset keys in the map — they do {e not} alias lovelace.

    {2 Normal form}

    - Missing asset key means quantity zero.
    - Zero-quantity asset entries are omitted after [normalize] and after
      every constructor / arithmetic op (results are always normalized).
    - Lovelace may be zero (zero Value) and may be negative after [negate]
      / [scale] (host [Types.Lovelace] is signed; on-chain non-negativity
      is an encoder concern). Asset quantities may be negative (mint /
      burn / difference contexts).
    - Equality is independent of map ordering and redundant zeros. *)

(** Asset class: minting policy × token name (non-ADA). *)
type asset_class = {
  policy : Types.Policy_id.t;
  name : Types.Token_name.t;
}

(** Ordered asset class (for maps / deterministic iteration). *)
module Asset_class : sig
  type t = asset_class
  val compare : t -> t -> int
  val equal : t -> t -> bool
end

(** Sparse multi-asset Value (normalized). *)
type t

(** The empty Value (zero lovelace, no assets). *)
val zero : t

(** Value with only the given lovelace amount (no other assets). *)
val of_lovelace : Types.Lovelace.t -> t

(** Singleton non-ADA asset. Zero amount yields [zero] for that asset
    (omitted from the map). *)
val singleton : asset_class -> Types.Token_amount.t -> t

(** Componentwise addition (lovelace + all assets). Result normalized. *)
val add : t -> t -> t

(** Scale every component by [factor] ([Z.t] / [Token_amount] quantity).
    Zero factor yields [zero]; negative factor flips signs. *)
val scale : t -> Types.Token_amount.t -> t

(** Negate every component. [add v (negate v)] = [zero]. *)
val negate : t -> t

(** Drop zero-quantity asset entries; lovelace unchanged.
    Public for completeness; constructors and ops already normalize. *)
val normalize : t -> t

(** Lovelace (ADA) component. *)
val lovelace : t -> Types.Lovelace.t

(** Quantity of a non-ADA asset class (zero if absent). *)
val get : t -> asset_class -> Types.Token_amount.t

(** Componentwise [≤]: for every asset class and lovelace,
    [a] has no strictly greater quantity than [b]. Missing = 0. *)
val leq : t -> t -> bool

(** [contains available required] is true when [available] covers
    [required] componentwise ([leq required available]). Suitable for
    C01-style “does the output contain at least this obligation?” checks. *)
val contains : t -> t -> bool

(** Structural equality on normal forms (zeros omitted).
    Callers need not normalize first; all [t] values are born normalized. *)
val equal : t -> t -> bool

(** {2 Observation / iteration}

    Lovelace is {e not} part of the asset map. Use [lovelace] for ADA;
    [to_list] / [fold] enumerate non-ADA assets only. *)

(** Non-ADA assets as an association list, in [Asset_class.compare] order.
    Zero-quantity entries are never present (normalized). Empty for
    lovelace-only or [zero] values. *)
val to_list : t -> (asset_class * Types.Token_amount.t) list

(** Fold over non-ADA assets only, in [Asset_class.compare] order.
    Does {e not} visit lovelace — read that with [lovelace].
    [f] receives each present (non-zero) asset class and its quantity. *)
val fold :
  t -> init:'a -> f:(asset_class -> Types.Token_amount.t -> 'a -> 'a) -> 'a

(** Pretty-print [v] including lovelace and assets (debug / diagnostics). *)
val pp : Format.formatter -> t -> unit

(** [Format.asprintf "%a" pp v]. *)
val to_string : t -> string
