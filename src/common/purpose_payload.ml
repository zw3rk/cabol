(** Lane 48r2 S1: the purpose payload law in one table. See the [.mli]. *)

type kind = Data_constr | Data_map | Data_list | Data_int | Data_bytes

type nested =
  | Txoutref
  | Credential
  | Maybe_datum
  | Txcert
  | Voter
  | Proposal_procedure
  | Gov_action

type field = { kind : kind; nested : nested option }

type spec = { tag : int; fields : field list }

type purpose = Spending | Minting | Rewarding | Certifying | Voting | Proposing

module P = Plutus_v3

let spec = function
  | Spending ->
      {
        tag = P.ScriptInfo.spending_tag;
        fields =
          [
            { kind = Data_constr; nested = Some Txoutref };
            { kind = Data_constr; nested = Some Maybe_datum };
          ];
      }
  | Minting ->
      {
        tag = P.ScriptInfo.minting_tag;
        fields = [ { kind = Data_bytes; nested = None } ];
      }
  | Rewarding ->
      {
        tag = P.ScriptInfo.rewarding_tag;
        fields = [ { kind = Data_constr; nested = Some Credential } ];
      }
  | Certifying ->
      {
        tag = P.ScriptInfo.certifying_tag;
        fields =
          [
            { kind = Data_int; nested = None };
            { kind = Data_constr; nested = Some Txcert };
          ];
      }
  | Voting ->
      {
        tag = P.ScriptInfo.voting_tag;
        fields = [ { kind = Data_constr; nested = Some Voter } ];
      }
  | Proposing ->
      {
        tag = P.ScriptInfo.proposing_tag;
        fields =
          [
            { kind = Data_int; nested = None };
            { kind = Data_constr; nested = Some Proposal_procedure };
          ];
      }

let txoutref_tag = 0

let txoutref_arity = 2

let txoutref_field_kinds = [ Data_bytes; Data_int ]

let credential_tags = [ 0; 1 ]

let credential_arity = 1

let credential_field_kind = Data_bytes

let maybe_just_tag = 0

let maybe_nothing_tag = 1

let maybe_just_arity = 1

let maybe_nothing_arity = 0

let txcert_tag_bound = 11

let voter_tag_bound = 3

let proposal_procedure_tag = 0

let proposal_procedure_arity = 3

let proposal_deposit_kind = Data_int

let gov_action_tag_bound = 7

let txinfo_tag = P.TxInfo.constr_tag

let txinfo_arity = P.TxInfo.treasury_donation + 1

let script_context_tag = P.ScriptContext.constr_tag

let script_context_arity = P.ScriptContext.script_info_idx + 1

let index_kind = Data_int
