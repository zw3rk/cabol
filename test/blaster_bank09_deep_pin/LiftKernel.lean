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

/-- Pin-shaped ScriptContext with free leaves (same structure as deep pin).
    Matches `bank09DeepPinnedSpendingInputs` construction. -/
def bank09MkPinCtx (balBefore balAfter withdrawn : Integer) : ScriptContext :=
  let bankInDatum : Data := Data.Constr 0 []
  let bankIn0 :=
    bank09MkScriptIn bank09BankInRef0 cabolScriptHash_bank_script
      (lovelaceValue (1000 : Integer)) bankInDatum
  let bankIn1 :=
    bank09MkScriptIn bank09BankInRef1 cabolScriptHash_bank_script
      (lovelaceValue (1000 : Integer)) bankInDatum
  let acctIn :=
    bank09MkScriptIn bank09AcctInRef cabolScriptHash_account_script
      (bank09AcctValue balBefore 1) (Data.Constr 0 [Data.I balBefore])
  let out0 :=
    bank09MkScriptOut cabolScriptHash_bank_script
      (lovelaceValue (1000 : Integer)) (Data.Constr 0 [])
  let out1 :=
    bank09MkScriptOut cabolScriptHash_account_script
      (bank09AcctValue balAfter 1) (Data.Constr 0 [Data.I balAfter])
  let attacker : Address :=
    { addressCredential := Credential.PubKeyCredential bank09AttackerPk
      addressStakingCredential := none }
  let out2 : TxOut :=
    { txOutAddress := attacker
      txOutValue := lovelaceValue withdrawn
      txOutDatum := OutputDatum.NoOutputDatum
      txOutReferenceScript := none }
  let redeemer : Data :=
    Data.Constr 0
      [Data.I balBefore, Data.I balAfter, IsData.toData attacker, Data.I withdrawn]
  let pinnedInfo : TxInfo :=
    { bank09BaseInfo with
      txInfoInputs := [bankIn0, bankIn1, acctIn]
      txInfoOutputs := [out0, out1, out2]
      txInfoReferenceInputs := []
      txInfoFee := (1 : Integer) }
  { scriptContextTxInfo := pinnedInfo
    scriptContextRedeemer := redeemer
    scriptContextScriptInfo := ScriptInfo.SpendingScript bank09BankInRef0 (some bankInDatum) }

/-- Closed pin context: balBefore=0, balAfter=0, withdrawn=1 (model holds). -/
def bank09CanonCtx : ScriptContext :=
  bank09MkPinCtx (0 : Integer) (0 : Integer) (1 : Integer)

/-- O4: product residual Halt at closed pin-shaped instance.
    Measured Valid via blaster (timeout 120); uses blasterProven (product SMT role). -/
theorem bank09_product_kernel_at_canon :
    isSuccessful
      (applied_bank_09_twin_bank_double_satisfaction_defect.prop bank09CanonCtx) := by
  blaster (timeout: 120)

/-!
## O5.1 measured (2026-07-31) — free-leaf product pin-kernel

Attempted:

```
theorem bank09_product_kernel_at_pin_leaves
  (balBefore balAfter withdrawn : Integer) (hModel : 0 ≤ balAfter) :
  isSuccessful (product.prop (bank09MkPinCtx balBefore balAfter withdrawn)) := by
  blaster (timeout: 180)
```

**Result:** lean elaborator/blaster hung **>20 min at ~100% CPU** with 0
Valid progress (log `SCRATCH/bank09-o5/o5-pin-leaves.log`; killed). Closed
O4 instance (fixed leaves 0/0/1) Valid@~13s; free Integer leaves do not
collapse under product `spendingInputs` specialization the way deep-pin
`#prep_uplc … bank09DeepPinnedSpendingInputs` does in PropSpecDeep.

Still **not** a universal lift. Full O5 needs obs-congruence:
`product.prop ctx ↔ product.prop (pin leaves)` under hyps, or a constructive
collapse of product residual under O1 observations. Do not product-wire.
`bank09MkPinCtx` kept as O4 scaffold (canon = MkPinCtx 0 0 1).
-/
