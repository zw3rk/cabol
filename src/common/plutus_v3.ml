(** Plutus V3 (Conway era) Data layout constants.

    This module is the single source of truth for the exact field positions
    and constructor tags of the Plutus V3 ScriptContext. All index-based
    destructuring of ScriptContext should reference these constants.

    Reference: Plutus V3 ledger types (Conway era)
    https://github.com/IntersectMBO/plutus/blob/master/plutus-ledger-api/src/PlutusLedgerApi/V3/Contexts.hs *)

(** ScriptContext = Constr 0 [TxInfo, Redeemer, ScriptInfo] *)
module ScriptContext = struct
  let constr_tag = 0
  let txinfo_idx = 0
  let redeemer_idx = 1
  let script_info_idx = 2
end

(** TxInfo = Constr 0 [inputs, referenceInputs, outputs, fee, mint, ...] *)
module TxInfo = struct
  let constr_tag = 0
  let inputs = 0
  let reference_inputs = 1
  let outputs = 2
  let fee = 3
  let mint = 4
  let tx_certs = 5
  let wdrl = 6
  let valid_range = 7
  let signatories = 8
  let redeemers = 9
  let datums = 10
  let tx_id = 11
  let votes = 12
  let proposal_procedures = 13
  let current_treasury_amount = 14
  let treasury_donation = 15
end

(** Resolve a FIELD-INDEX name to its txInfo field index.
    Names are COBOL-style uppercase with hyphens. *)
let txinfo_field_of_name = function
  | "INPUTS"                  -> Some 0
  | "REFERENCE-INPUTS"        -> Some 1
  | "OUTPUTS"                 -> Some 2
  | "FEE"                     -> Some 3
  | "MINT"                    -> Some 4
  | "CERTIFICATES"            -> Some 5
  | "WITHDRAWALS"             -> Some 6
  | "VALID-RANGE"             -> Some 7
  | "SIGNATORIES"             -> Some 8
  | "REDEEMERS"               -> Some 9
  | "DATUMS"                  -> Some 10
  | "TX-ID"                   -> Some 11
  | "VOTES"                   -> Some 12
  | "PROPOSAL-PROCEDURES"     -> Some 13
  | "CURRENT-TREASURY-AMOUNT" -> Some 14
  | "TREASURY-DONATION"       -> Some 15
  | _                         -> None

(** ScriptInfo constructor tags *)
module ScriptInfo = struct
  let minting_tag = 0     (* Constr 0 [CurrencySymbol] *)
  let spending_tag = 1    (* Constr 1 [TxOutRef, Maybe Datum] *)
  let rewarding_tag = 2   (* Constr 2 [Credential] *)
  let certifying_tag = 3  (* Constr 3 [Integer, TxCert] *)
  let voting_tag = 4      (* Constr 4 [Voter] *)
  let proposing_tag = 5   (* Constr 5 [Integer, ProposalProcedure] *)

  (** SpendingScript fields: Constr 1 [TxOutRef, Maybe Datum] *)
  module Spending = struct
    let tx_out_ref_idx = 0
    let maybe_datum_idx = 1
  end

  (** MintingScript fields: Constr 0 [CurrencySymbol] *)
  module Minting = struct
    let currency_symbol_idx = 0
  end

  (* The remaining four purposes had no submodule here, so Ledger_v3 carried
     hand-written indices for them while Spending and Minting took theirs from
     this file. A module whose justification is that indices live in one place
     cannot have four of six variants outside that guarantee — reported by the
     PasCard lane and correct. *)

  (** RewardingScript fields: Constr 2 [Credential] *)
  module Rewarding = struct
    let credential_idx = 0
  end

  (** CertifyingScript fields: Constr 3 [Integer, TxCert] *)
  module Certifying = struct
    let index_idx = 0
    let certificate_idx = 1
  end

  (** VotingScript fields: Constr 4 [Voter] *)
  module Voting = struct
    let voter_idx = 0
  end

  (** ProposingScript fields: Constr 5 [Integer, ProposalProcedure] *)
  module Proposing = struct
    let index_idx = 0
    let procedure_idx = 1
  end
end

(** POSIXTimeRange = Interval POSIXTime
    Interval = Constr 0 [LowerBound, UpperBound]
    LowerBound = Constr 0 [Extended, Closure]
    UpperBound = Constr 0 [Extended, Closure]
    Extended = NegInf (Constr 0 []) | Finite (Constr 1 [a]) | PosInf (Constr 2 [])
    Closure = Bool *)
module Interval = struct
  let constr_tag = 0
  let lower_bound_idx = 0
  let upper_bound_idx = 1

  module Bound = struct
    let constr_tag = 0
    let extended_idx = 0
    let closure_idx = 1
  end

  module Extended = struct
    let neg_inf_tag = 0
    let finite_tag = 1
    let pos_inf_tag = 2
    let finite_value_idx = 0
  end
end

(** Maybe = Nothing (Constr 1 []) | Just (Constr 0 [a])
    Note: Plutus encodes Just as Constr 0 and Nothing as Constr 1 *)
module Maybe = struct
  let just_tag = 0
  let nothing_tag = 1
  let just_value_idx = 0
end

(** TxOut = Constr 0 [address, value, datum, referenceScript] *)
module TxOut = struct
  let constr_tag = 0
  let address = 0
  let value = 1
  let datum = 2
  let reference_script = 3
end

(** OutputDatum = NoOutputDatum (Constr 0 [])
                | OutputDatumHash (Constr 1 [DatumHash])
                | OutputDatum (Constr 2 [Datum]) *)
module OutputDatum = struct
  let no_datum_tag = 0
  let datum_hash_tag = 1
  let inline_datum_tag = 2
  let datum_value_idx = 0
end

(** Helper: number of TailList applications to reach field at given index *)
let field_access_depth idx = idx

(** True iff the TxInfo field at [idx] is Plutus [Map]-typed (not a
    Constr / List). Map fields require UnMapData + FstPair/SndPair to
    destructure entries, instead of the UnConstrData + SndPair +
    HeadList chain used for Constr fields and ordinary Lists.

    Plutus V3 TxInfo Map fields:
      4 mint        — Value = Map CurrencySymbol (Map TokenName Integer)
      6 wdrl        — Map StakingCredential Lovelace
      9 redeemers   — Map ScriptPurpose Redeemer
      10 datums     — Map DatumHash Datum
      12 votes      — Map Voter (Map GovernanceActionId Vote) *)
let txinfo_field_is_map = function
  | 4 | 6 | 9 | 10 | 12 -> true
  | _ -> false

(** True iff the TxInfo field at [idx] is a nested Map — its values are
    themselves Maps requiring a second level of UnMapData destructuring.
    Used to disambiguate Value (mint) and votes from flat Maps like
    redeemers / datums. *)
let txinfo_field_is_nested_map = function
  | 4   (* mint   :: Map CurrencySymbol (Map TokenName Integer) *)
  | 12  (* votes  :: Map Voter (Map GovernanceActionId Vote)    *)
    -> true
  | _ -> false
