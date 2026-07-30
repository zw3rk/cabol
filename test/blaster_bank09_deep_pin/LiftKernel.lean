import Blaster
import PlutusCore.Data
import PlutusCore.Integer
import PlutusCore.UPLC.Utils
import CardanoLedgerApi.V3
import CardanoLedgerApi.V3.Contexts
import CardanoLedgerApi.V2.Tx
import CardanoLedgerApi.V1.Address
import CardanoLedgerApi.V1.Credential
import CardanoLedgerApi.V1.Value
import CardanoLedgerApi.IsData.Class
import CabolBlaster.Prepared
import CabolBlaster.PinnedConversion
import CabolBlaster.Spec

/-!
# Approach 3 micro-experiment O4 (formal methods only)

Prove product residual Halt at closed pin-shaped `bank09CanonCtx`.
Measured 2026-07-31: `blaster (timeout: 120)` reports Valid (blasterProven)
on this closed instance. That is **not** a universal lift — only O4 kernel
evidence that product residual is solvable at the pin's own shape.

No product wire. No `bank09_pinned_to_original` here.
-/

set_option maxHeartbeats 40000000

open CardanoLedgerApi.V3
open CardanoLedgerApi.V3.Contexts
open CardanoLedgerApi.V2.Tx
open CardanoLedgerApi.V1.Address
open CardanoLedgerApi.V1.Credential
open CardanoLedgerApi.V1.Value
open CardanoLedgerApi.IsData.Class
open PlutusCore.Integer (Integer)
open PlutusCore.Data (Data)
open PlutusCore.UPLC.Utils

/-- Minimal closed TxInfo shell; pin overwrites inputs/outputs/fee/refs. -/
def bank09BaseInfo : TxInfo :=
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

/-- Closed pin context: balBefore=0, balAfter=0, withdrawn=1 (model holds). -/
def bank09CanonCtx : ScriptContext :=
  let bankInDatum : Data := Data.Constr 0 []
  let bankIn0 :=
    bank09MkScriptIn bank09BankInRef0 cabolScriptHash_bank_script
      (lovelaceValue (1000 : Integer)) bankInDatum
  let bankIn1 :=
    bank09MkScriptIn bank09BankInRef1 cabolScriptHash_bank_script
      (lovelaceValue (1000 : Integer)) bankInDatum
  let acctIn :=
    bank09MkScriptIn bank09AcctInRef cabolScriptHash_account_script
      (bank09AcctValue (0 : Integer) 1) (Data.Constr 0 [Data.I (0 : Integer)])
  let out0 :=
    bank09MkScriptOut cabolScriptHash_bank_script
      (lovelaceValue (1000 : Integer)) (Data.Constr 0 [])
  let out1 :=
    bank09MkScriptOut cabolScriptHash_account_script
      (bank09AcctValue (0 : Integer) 1) (Data.Constr 0 [Data.I (0 : Integer)])
  let attacker : Address :=
    { addressCredential := Credential.PubKeyCredential bank09AttackerPk
      addressStakingCredential := none }
  let out2 : TxOut :=
    { txOutAddress := attacker
      txOutValue := lovelaceValue (1 : Integer)
      txOutDatum := OutputDatum.NoOutputDatum
      txOutReferenceScript := none }
  let redeemer : Data :=
    Data.Constr 0
      [Data.I (0 : Integer), Data.I (0 : Integer), IsData.toData attacker, Data.I (1 : Integer)]
  let pinnedInfo : TxInfo :=
    { bank09BaseInfo with
      txInfoInputs := [bankIn0, bankIn1, acctIn]
      txInfoOutputs := [out0, out1, out2]
      txInfoReferenceInputs := []
      txInfoFee := (1 : Integer) }
  { scriptContextTxInfo := pinnedInfo
    scriptContextRedeemer := redeemer
    scriptContextScriptInfo := ScriptInfo.SpendingScript bank09BankInRef0 (some bankInDatum) }

/-- O4: product residual Halt at closed pin-shaped instance.
    Measured Valid via blaster (timeout 120); uses blasterProven (product SMT role). -/
theorem bank09_product_kernel_at_canon :
    isSuccessful
      (applied_bank_09_twin_bank_double_satisfaction_defect.prop bank09CanonCtx) := by
  blaster (timeout: 120)
