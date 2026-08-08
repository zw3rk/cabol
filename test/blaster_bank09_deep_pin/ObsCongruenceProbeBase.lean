import PlutusCore.Data
import PlutusCore.Integer
import CardanoLedgerApi.V3
import CardanoLedgerApi.V3.Contexts
import CardanoLedgerApi.V2.Tx
import CardanoLedgerApi.V1.Address
import CardanoLedgerApi.V1.Credential
import CardanoLedgerApi.IsData.Class
import CabolBlaster.PinnedConversion
import CabolBlaster.Spec

/-!
# bank-09 observation-congruence base

Proof-clean definitions and a closed non-vacuity witness for the bank-09
three-input/two-output congruence experiment.  The heavy product residual
theorem lives separately in `ObsCongruenceProbe`.
-/

open CardanoLedgerApi.V3
open CardanoLedgerApi.V3.Contexts
open CardanoLedgerApi.V2.Tx
open CardanoLedgerApi.V1.Address
open CardanoLedgerApi.V1.Credential
open CardanoLedgerApi.IsData.Class
open PlutusCore.Data (Data)
open PlutusCore.Integer (Integer)

namespace Bank09CongruenceProbe

/-- Read the first inline integer datum field at a script hash, with the same
    three-element transaction-list bound as bank-09's `OCCURS 3 TIMES` ABI. -/
def firstInputDatumIntAtScript : Nat -> ScriptHash -> Nat -> List TxInInfo -> Option Integer
  | 0, _, _, _ => none
  | Nat.succ _, _, _, [] => none
  | Nat.succ remaining, scriptHash, field, input :: rest =>
      if cabolHasScriptAddress scriptHash input.txInInfoResolved then
        match input.txInInfoResolved.txOutDatum with
        | OutputDatum.OutputDatum (Data.Constr _ fields) =>
            match fields[field]? with
            | some (Data.I value) => some value
            | _ => none
        | _ => none
      else
        firstInputDatumIntAtScript remaining scriptHash field rest

/-- Output-side counterpart of `firstInputDatumIntAtScript`. -/
def firstOutputDatumIntAtScript : Nat -> ScriptHash -> Nat -> List TxOut -> Option Integer
  | 0, _, _, _ => none
  | Nat.succ _, _, _, [] => none
  | Nat.succ remaining, scriptHash, field, output :: rest =>
      if cabolHasScriptAddress scriptHash output then
        match output.txOutDatum with
        | OutputDatum.OutputDatum (Data.Constr _ fields) =>
            match fields[field]? with
            | some (Data.I value) => some value
            | _ => none
        | _ => none
      else
        firstOutputDatumIntAtScript remaining scriptHash field rest

/-- The nine working values whose comparisons determine bank-09's PROCEDURE
    result.  These are observations, not a restatement of residual Success. -/
structure bank09ProgramObs where
  bankInputs : Integer
  bankOutputs : Integer
  accountInputs : Integer
  accountOutputs : Integer
  accountInputTokens : Integer
  accountOutputTokens : Integer
  accountInputBalance : Option Integer
  accountOutputBalance : Option Integer
  attackerPayments : Integer
  deriving DecidableEq

def bank09ProgramObs.ofContext (ctx : ScriptContext) : bank09ProgramObs :=
  let info := ctx.scriptContextTxInfo
  { bankInputs :=
      cabolInputsAtScriptHashCountBounded 3 cabolScriptHash_bank_script info.txInfoInputs
    bankOutputs :=
      cabolOutputsAtScriptHashCountBounded 3 cabolScriptHash_bank_script info.txInfoOutputs
    accountInputs :=
      cabolInputsAtScriptHashCountBounded 3 cabolScriptHash_account_script info.txInfoInputs
    accountOutputs :=
      cabolOutputsAtScriptHashCountBounded 3 cabolScriptHash_account_script info.txInfoOutputs
    accountInputTokens :=
      cabolInputsAtScriptHashAssetTotalQuantityBounded 3
        cabolScriptHash_account_script bank09PolicyAscii bank09TokenA info.txInfoInputs
    accountOutputTokens :=
      cabolOutputsAtScriptHashAssetTotalQuantityBounded 3
        cabolScriptHash_account_script bank09PolicyAscii bank09TokenA info.txInfoOutputs
    accountInputBalance :=
      firstInputDatumIntAtScript 3 cabolScriptHash_account_script 0 info.txInfoInputs
    accountOutputBalance :=
      firstOutputDatumIntAtScript 3 cabolScriptHash_account_script 0 info.txInfoOutputs
    attackerPayments :=
      cabolOutputsAtAddressLovelaceAtLeastCountBounded 3
        (cabolData_attacker_address_of_bank_redeemer ctx)
        (cabolInteger_withdrawn_lovelace_of_bank_redeemer ctx)
        info.txInfoOutputs }

/-- Equality only at the bank-09 PROCEDURE observation boundary. -/
def bank09ObsEq (lhs rhs : ScriptContext) : Prop :=
  bank09ProgramObs.ofContext lhs = bank09ProgramObs.ofContext rhs

/-- Minimal fixed shell.  The representative and pin overwrite every field
    read by bank-09 while preserving the same irrelevant shell fields. -/
def bank09ProbeBaseInfo : TxInfo :=
  { txInfoInputs := []
    txInfoReferenceInputs := []
    txInfoOutputs := []
    txInfoFee := (1 : Integer)
    txInfoMint := []
    txInfoTxCerts := []
    txInfoWdrl := []
    txInfoValidRange := Data.Constr 0 []
    txInfoSignatories := []
    txInfoRedeemers := []
    txInfoData := []
    txInfoId := { data := "" }
    txInfoVotes := []
    txInfoProposalProcedures := []
    txInfoCurrentTreasuryAmount := Data.Constr 0 []
    txInfoTreasuryDonation := Data.Constr 0 [] }

/-- Representative 3-input/2-output ordering:
    `[bank, bank, account]` and `[bank, account]`.

    Its redeemer names the bank continuation address as the attacker address,
    allowing that continuation to double as the payout.  This makes the
    observation-equality premise satisfiable even though the standard pin
    carries a separate third attacker output. -/
def bank09Representative3x2Ctx
    (balBefore balAfter withdrawn : Integer) : ScriptContext :=
  let bankDatum : Data := Data.Constr 0 []
  let bankIn0 :=
    bank09MkScriptIn bank09BankInRef0 cabolScriptHash_bank_script
      (lovelaceValue (1000 : Integer)) bankDatum
  let bankIn1 :=
    bank09MkScriptIn bank09BankInRef1 cabolScriptHash_bank_script
      (lovelaceValue (1000 : Integer)) bankDatum
  let accountIn :=
    bank09MkScriptIn bank09AcctInRef cabolScriptHash_account_script
      (bank09AcctValue balBefore 1) (Data.Constr 0 [Data.I balBefore])
  let bankOut :=
    bank09MkScriptOut cabolScriptHash_bank_script
      (lovelaceValue (1000 : Integer)) bankDatum
  let accountOut :=
    bank09MkScriptOut cabolScriptHash_account_script
      (bank09AcctValue balAfter 1) (Data.Constr 0 [Data.I balAfter])
  let redeemer :=
    Data.Constr 0
      [ Data.I balBefore
      , Data.I balAfter
      , IsData.toData bankOut.txOutAddress
      , Data.I withdrawn ]
  let info :=
    { bank09ProbeBaseInfo with
      txInfoInputs := [bankIn0, bankIn1, accountIn]
      txInfoOutputs := [bankOut, accountOut] }
  { scriptContextTxInfo := info
    scriptContextRedeemer := redeemer
    scriptContextScriptInfo := ScriptInfo.SpendingScript bank09BankInRef0 (some bankDatum) }

def bank09LeavesOf (ctx : ScriptContext) : Integer × Integer × Integer :=
  ( match cabolRedeemerIntegerPathField [0] ctx with
    | some value => value
    | none => 0
  , cabolInteger_account_balance_after_of_bank_redeemer ctx
  , cabolInteger_withdrawn_lovelace_of_bank_redeemer ctx )

def bank09_pin_of (ctx : ScriptContext) : ScriptContext :=
  let leaves := bank09LeavesOf ctx
  bank09DeepPinnedCtx leaves.1 leaves.2.1 leaves.2.2 ctx

/-- Non-vacuity guard: the observation premise is inhabited on a closed
    representative (the bank continuation pays the requested one lovelace). -/
theorem bank09_obs_eq_3x2_witness :
    bank09ObsEq
      (bank09Representative3x2Ctx 0 0 1)
      (bank09_pin_of (bank09Representative3x2Ctx 0 0 1)) := by
  rfl

#print axioms bank09_obs_eq_3x2_witness

end Bank09CongruenceProbe
