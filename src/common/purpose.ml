(** Script-purpose spellings in one place.

    EP-CABOL: the paragraph word ([SCRIPT-PURPOSE. SPENDING.]), the
    script-info [TAG] word ([TAG SPENDING]), and the CIP-57 blueprint
    names are all provisional spellings. They live here so a rename
    touches one module. The tag numbers come from [Plutus_v3]. *)

open Ast

let word = function
  | Spending -> "SPENDING"
  | Minting -> "MINTING"
  | Certifying -> "CERTIFYING"
  | Rewarding -> "REWARDING"
  | Voting -> "VOTING"
  | Proposing -> "PROPOSING"

let title_word = function
  | Spending -> "Spending"
  | Minting -> "Minting"
  | Certifying -> "Certifying"
  | Rewarding -> "Rewarding"
  | Voting -> "Voting"
  | Proposing -> "Proposing"

let any_word = "ANY"

let all_purposes = [ Spending; Minting; Rewarding; Certifying; Voting; Proposing ]

let word_of_string text =
  List.find_opt
    (fun purpose ->
      String.equal (String.uppercase_ascii text) (word purpose))
    all_purposes

let tag_number = function
  | Spending -> Plutus_v3.ScriptInfo.spending_tag
  | Minting -> Plutus_v3.ScriptInfo.minting_tag
  | Rewarding -> Plutus_v3.ScriptInfo.rewarding_tag
  | Certifying -> Plutus_v3.ScriptInfo.certifying_tag
  | Voting -> Plutus_v3.ScriptInfo.voting_tag
  | Proposing -> Plutus_v3.ScriptInfo.proposing_tag

let purpose_of_tag tag =
  List.find_opt (fun purpose -> tag_number purpose = tag) all_purposes

(** {2 CIP-57 blueprint names (provisional)} *)

let blueprint_name = function
  | Spending -> "spend"
  | Minting -> "mint"
  | Certifying -> "publish"
  | Rewarding -> "withdraw"
  | Voting -> "vote"
  | Proposing -> "propose"

let blueprint_any_suffix = "any"

let all_blueprint_names = List.map blueprint_name all_purposes
