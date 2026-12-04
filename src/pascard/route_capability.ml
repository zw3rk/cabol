(** Internal capability-by-route ledger for enrolled PasCard public sources.

    A purpose is claimed only when retained UPLC enforces it. V2 parses all
    six Plutus V3 purposes. Remaining-purpose empty accept is a purpose-gated
    residual (GEN-7), not an FC00 catalog. *)

module Purpose = Cabol_kernel.Script_context

type purpose_claim = Enforced of Purpose.purpose

type enrolled = {
  id : string;
  rel_source : string;
  required_purpose : Purpose.purpose;
  parsed_purposes : Purpose.purpose list;
  claim : purpose_claim;
}

let parsed_purposes =
  [ Purpose.Spending; Purpose.Minting; Purpose.Rewarding; Purpose.Certifying;
    Purpose.Voting; Purpose.Proposing ]

let spending_enforced rel id =
  { id;
    rel_source = rel;
    required_purpose = Purpose.Spending;
    parsed_purposes;
    claim = Enforced Purpose.Spending }

let minting_enforced rel id =
  { id;
    rel_source = rel;
    required_purpose = Purpose.Minting;
    parsed_purposes;
    claim = Enforced Purpose.Minting }

let enrolled : enrolled list =
  [ spending_enforced
      "examples/family/contracts/FC00-always-accept/pascard/port.pascard" "FC00";
    spending_enforced
      "examples/family/contracts/FC01-vesting/pascard/claim.pascard" "FC01-claim";
    spending_enforced
      "examples/family/contracts/FC01-vesting/pascard/port.pascard" "FC01-port";
    spending_enforced
      "examples/family/contracts/FC01-vesting/pascard/refund.pascard"
      "FC01-refund";
    spending_enforced
      "examples/family/contracts/FC02-hello-owner/pascard/port.pascard" "FC02";
    spending_enforced
      "examples/family/contracts/FC03-multisig-threshold/pascard/port.pascard"
      "FC03";
    minting_enforced
      "examples/family/contracts/FC04-nft-mint-one-shot/pascard/port.pascard"
      "FC04";
    spending_enforced
      "examples/family/contracts/FC05-vault-claim-cancel/pascard/vault.pascard"
      "FC05";
    spending_enforced
      "examples/family/contracts/FC06-htlc-hashlock/pascard/port.pascard" "FC06";
    spending_enforced
      "examples/family/contracts/FC07-gift-simple/pascard/port.pascard" "FC07" ]
