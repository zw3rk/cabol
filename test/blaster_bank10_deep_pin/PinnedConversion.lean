import CardanoLedgerApi.V3
import CardanoLedgerApi.V3.Contexts
import CardanoLedgerApi.V3.Tx
import CardanoLedgerApi.V2.Tx
import CardanoLedgerApi.V1.Address
import CardanoLedgerApi.V1.Credential
import CardanoLedgerApi.V1.Scripts
import CardanoLedgerApi.V1.Value
import CardanoLedgerApi.IsData.Class
import PlutusCore.UPLC.Term
import PlutusCore.UPLC.Utils
import PlutusCore.Data
import PlutusCore.Integer
import PlutusCore.ByteString
import CabolBlaster.Spec

/-! Deep pin for bank-10. Free leaf: negativeBal.

The residual CEK-walks the FIRST account output datum field 0 (via
`read-output-datum-field-int`) and ties it to the redeemer's
negativeBal leaf. The transfer theorem pins only that AT LEAST one
account output carries the negative datum — not which position — so
this pin orders the negative account output FIRST (out1) and the
1000-continuation SECOND (out2). This makes the residual's
first-output datum read observe the negative leaf, which is a sound
constructive witness for the reverse pin-Success transport; it is not
a claim that the on-chain order is fixed. -/

open CardanoLedgerApi.V3
open CardanoLedgerApi.V3.Contexts
open CardanoLedgerApi.V2.Tx
open CardanoLedgerApi.V1.Address
open CardanoLedgerApi.V1.Credential
open CardanoLedgerApi.V1.Scripts
open CardanoLedgerApi.V1.Value
open CardanoLedgerApi.IsData.Class
open PlutusCore.UPLC.Term
open PlutusCore.UPLC.Utils
open PlutusCore.Data (Data)
open PlutusCore.Integer (Integer)
open PlutusCore.ByteString (ByteString)

def bank10PolicyAscii : ByteString :=
  { data := "60606060606060606060606060606060606060606060606060606060" }

def bank10TokenA : ByteString := { data := "A" }

def bank10AttackerPk : PubKeyHash :=
  { data := "\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA\xAA" }

def bank10BankInRef : CardanoLedgerApi.V3.TxOutRef :=
  { txOutRefId := { data := "\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01" }
    txOutRefIdx := 0 }

def bank10AcctInRef0 : CardanoLedgerApi.V3.TxOutRef :=
  { txOutRefId := { data := "\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02" }
    txOutRefIdx := 0 }

def bank10AcctInRef1 : CardanoLedgerApi.V3.TxOutRef :=
  { txOutRefId := { data := "\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02\x02" }
    txOutRefIdx := 1 }

abbrev bank10AcctValue (lovelace qty : Integer) : Value :=
  [ (Data.B bank10PolicyAscii, Data.Map [(Data.B bank10TokenA, Data.I qty)]),
    (Data.B adaSymbol, Data.Map [(Data.B adaToken, Data.I lovelace)]) ]

abbrev bank10MkScriptOut (sh : ScriptHash) (value : Value) (datum : Data) : TxOut :=
  { txOutAddress :=
      { addressCredential := Credential.ScriptCredential sh
        addressStakingCredential := none }
    txOutValue := value
    txOutDatum := OutputDatum.OutputDatum datum
    txOutReferenceScript := none }

abbrev bank10MkScriptIn
    (ref : CardanoLedgerApi.V3.TxOutRef) (sh : ScriptHash) (value : Value) (datum : Data) :
    TxInInfo :=
  { txInInfoOutRef := ref
    txInInfoResolved := bank10MkScriptOut sh value datum }

/-- Hybrid residual pin: free leaf negativeBal. -/
def bank10DeepPinnedCtx
    (negativeBal : Integer)
    (base : ScriptContext) : ScriptContext :=
  let bankInDatum : Data := Data.Constr 0 []
  let bankLovelace : Integer := (1000 : Integer)
  let bankIn :=
    bank10MkScriptIn bank10BankInRef cabolScriptHash_bank_script
      (lovelaceValue bankLovelace) bankInDatum
  let acctIn0 :=
    bank10MkScriptIn bank10AcctInRef0 cabolScriptHash_account_script
      (bank10AcctValue (0 : Integer) 1) (Data.Constr 0 [Data.I 0])
  let acctIn1 :=
    bank10MkScriptIn bank10AcctInRef1 cabolScriptHash_account_script
      (bank10AcctValue (0 : Integer) 1) (Data.Constr 0 [Data.I 0])
  let out0 :=
    bank10MkScriptOut cabolScriptHash_bank_script
      (lovelaceValue bankLovelace) (Data.Constr 0 [])
  let out1 :=
    bank10MkScriptOut cabolScriptHash_account_script
      (bank10AcctValue negativeBal 1) (Data.Constr 0 [Data.I negativeBal])
  let out2 :=
    bank10MkScriptOut cabolScriptHash_account_script
      (bank10AcctValue (1000 : Integer) 1) (Data.Constr 0 [Data.I 1000])
  let redeemer : Data :=
    Data.Constr 0
      [Data.B bank10AttackerPk.data, Data.I negativeBal, Data.I bankLovelace]
  let info := base.scriptContextTxInfo
  let pinnedInfo : TxInfo :=
    { info with
      txInfoInputs := [bankIn, acctIn0, acctIn1]
      txInfoOutputs := [out0, out1, out2]
      txInfoReferenceInputs := []
      txInfoSignatories := [bank10AttackerPk]
      txInfoFee := (1 : Integer) }
  { scriptContextTxInfo := pinnedInfo
    scriptContextRedeemer := redeemer
    scriptContextScriptInfo := ScriptInfo.SpendingScript bank10BankInRef (some bankInDatum) }
