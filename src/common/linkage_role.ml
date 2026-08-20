(** Which piece of the one script argument a LINKAGE item occupies.

    Names do not matter. A V3 script is one [lam ctx] over ScriptContext,
    which is [Constr 0 [TxInfo; Redeemer; ScriptInfo]]. LINKAGE 01 items
    are names for the preamble's projections, taken from declaration
    order after SELECT REFERENCE-INPUT records are removed.

    Roles are the last N of those remaining items, where N depends on
    SCRIPT-PURPOSE:

    - Spending: [Datum; Redeemer; Transaction]
    - Every other purpose: [Redeemer; Transaction]
      (ScriptInfo carries no datum; leading 01s are user aliases for
      CURRENT-CERTIFICATE, CURRENT-VOTER, CURRENT-PROPOSAL, …)

    Fewer items than N pair from the front of the slot list, so a
    single spending item is the datum. Callers that need TxInfo must
    declare the missing slots. *)

open Ast

type t =
  | Datum
  | Redeemer
  | Transaction

let slots = function
  | Spending -> [ Datum; Redeemer; Transaction ]
  | Minting | Certifying | Rewarding | Voting | Proposing ->
      [ Redeemer; Transaction ]

let rec drop k xs =
  if k <= 0 then xs
  else match xs with
    | [] -> []
    | _ :: t -> drop (k - 1) t

let rec take k xs =
  if k <= 0 then []
  else match xs with
    | [] -> []
    | x :: t -> x :: take (k - 1) t

let take_last n xs = drop (List.length xs - n) xs

let assign purpose names =
  let slots = slots purpose in
  let n = List.length slots in
  let chosen = take_last n names in
  let used =
    if List.length chosen < n then take (List.length chosen) slots
    else slots
  in
  List.combine chosen used
