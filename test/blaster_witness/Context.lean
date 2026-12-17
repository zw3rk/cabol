import Blaster
import PlutusCore.Data
import PlutusCore.Data.Lemmas
import PlutusCore.UPLC.Utils
import CardanoLedgerApi.V3
import CabolBlaster.Prepared
import CabolBlaster.Obligations

set_option maxHeartbeats 80000000

open CardanoLedgerApi.V3
open PlutusCore.Data (Data)
open PlutusCore.Data (equalsData)
open PlutusCore.ByteString (equalsByteString lessThanByteString lessThanEqualsByteString)
open PlutusCore.UPLC.Utils

set_option maxRecDepth 12000
open CardanoLedgerApi.V3.Contexts
open CardanoLedgerApi.V2.Tx
open CardanoLedgerApi.V1.Address
open CardanoLedgerApi.V1.Credential
open CardanoLedgerApi.V1.Value
open CardanoLedgerApi.IsData.Class
open PlutusCore.Integer (Integer)
private def ref (n : Integer) : CardanoLedgerApi.V3.TxOutRef := ⟨⟨"01234567890123456789012345678901"⟩, n⟩
private def out (sh : ScriptHash) (v : Value) (d : Data) : TxOut :=
  ⟨⟨.ScriptCredential sh, none⟩, v, .OutputDatum d, none⟩
private def spend (signers : List PubKeyHash) (refs : List TxInInfo) (inputs : List TxInInfo) (outputs : List TxOut) (d r : Data) : ScriptContext :=
  let script := ScriptInfo.SpendingScript (ref 0) (some d)
  { scriptContextTxInfo :=
      { txInfoInputs := inputs, txInfoReferenceInputs := refs, txInfoOutputs := outputs
        txInfoFee := 1, txInfoMint := [], txInfoTxCerts := [], txInfoWdrl := []
        txInfoValidRange := Data.Constr 0 [.Constr 0 [.Constr 1 [.I 0], .Constr 1 []], .Constr 0 [.Constr 1 [.I 1], .Constr 1 []]], txInfoSignatories := signers
        txInfoRedeemers := [(script.toScriptPurpose, r)], txInfoData := []
        txInfoId := ⟨"01234567890123456789012345678901"⟩, txInfoVotes := [], txInfoProposalProcedures := []
        txInfoCurrentTreasuryAmount := Data.Constr 1 [], txInfoTreasuryDonation := Data.Constr 1 [] }
    scriptContextRedeemer := r, scriptContextScriptInfo := script }
