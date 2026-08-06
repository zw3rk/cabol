(** KERN-002b — purpose-local host views (stubs for non-Spending). *)

type minting_view = {
  currency_symbol_hint : string option;
  is_stub : bool;
}

type rewarding_view = { is_stub : bool }
type certifying_view = { is_stub : bool }
type voting_view = { is_stub : bool }
type proposing_view = { is_stub : bool }

type t =
  | Spending of Spending.spending_view
  | Minting of minting_view
  | Rewarding of rewarding_view
  | Certifying of certifying_view
  | Voting of voting_view
  | Proposing of proposing_view

val of_purpose : Script_context.purpose -> (t, Rejection.t) result
val is_stub : t -> bool
val purpose_of : t -> Script_context.purpose
