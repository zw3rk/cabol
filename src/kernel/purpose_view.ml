(** KERN-002b — purpose-local host view stubs (M2b residual).

    Spending is fully modeled in [Spending]. Other purposes expose a stub
    record for FE metadata / tests until Data decode lands. No Plutus Data. *)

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

let of_purpose (p : Script_context.purpose) : (t, Rejection.t) result =
  match p with
  | Script_context.Spending -> (
      match Spending.of_purpose p with
      | Ok v -> Ok (Spending v)
      | Error e -> Error e)
  | Script_context.Minting ->
      Ok (Minting { currency_symbol_hint = None; is_stub = true })
  | Script_context.Rewarding -> Ok (Rewarding { is_stub = true })
  | Script_context.Certifying -> Ok (Certifying { is_stub = true })
  | Script_context.Voting -> Ok (Voting { is_stub = true })
  | Script_context.Proposing -> Ok (Proposing { is_stub = true })

let is_stub = function
  | Spending v -> v.is_stub
  | Minting v -> v.is_stub
  | Rewarding v -> v.is_stub
  | Certifying v -> v.is_stub
  | Voting v -> v.is_stub
  | Proposing v -> v.is_stub

let purpose_of = function
  | Spending _ -> Script_context.Spending
  | Minting _ -> Script_context.Minting
  | Rewarding _ -> Script_context.Rewarding
  | Certifying _ -> Script_context.Certifying
  | Voting _ -> Script_context.Voting
  | Proposing _ -> Script_context.Proposing
