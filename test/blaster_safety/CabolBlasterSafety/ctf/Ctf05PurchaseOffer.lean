import CabolBlasterSafety.Common
import PlutusCore.UPLC

open CabolBlasterSafety.Common
open CardanoLedgerApi.V3
open CardanoLedgerApi.V3.Contexts
open CardanoLedgerApi.V1.Value
open CardanoLedgerApi.IsData.Class
open PlutusCore.Data (Data)
open PlutusCore.Integer (Integer)
open PlutusCore.UPLC.CekMachine
open PlutusCore.UPLC.Term

set_option maxRecDepth 100000

#import_uplc ctf05Compiled PlutusV3 textual "artifacts/ctf_05_purchase_offer_shared_sale_defect.uplc"

def compiledBody : Term :=
  match ctf05Compiled.script with | .Program _ body => body

-- Kernel-reducible acceptance: fast CEK (`ftraceEnd` in
-- `CabolBlasterSafety.Common`) over the same compiled term; the
-- `#guard` below also checks the real `runSteps` CEK.
private def reference05 (c : ScriptContext) : State :=
  match ctf05Compiled.script with
  | .Program _ body => runSteps default (initialState (applyParams body (spendingInputs c))) 10000

private def fastReference05 (c : ScriptContext) : State :=
  match ctf05Compiled.script with
  | .Program _ body => ftraceEnd 10000 (initialState (applyParams body (spendingInputs c)))

def Accepts (ctx : ScriptContext) : Prop :=
  (PlutusCore.UPLC.Utils.fromHaltState (fastReference05 ctx)).isSome = true

/-- Intended safety invariant: the total quantity of the sold asset
paid to the offer owner across outputs is at least the number of
filled offer inputs (one distinct sale per filled offer). -/
def soldAsset (ctx : ScriptContext) : Option (PlutusCore.ByteString.ByteString × PlutusCore.ByteString.ByteString) :=
  match ctx.scriptContextRedeemer with
  | .Constr _ (.Constr _ [.B pol, .B name] :: _) => some (pol, name)
  | _ => none

def ownerAddrOf (ctx : ScriptContext) : Option Data :=
  match spendingDatum ctx with
  | some (.Constr _ (a :: _)) => some a
  | _ => none

def soldToOwner (ctx : ScriptContext) : Integer :=
  match soldAsset ctx, ownerAddrOf ctx with
  | some (pol, name), some owner =>
      ctx.scriptContextTxInfo.txInfoOutputs.foldl
        (fun acc out => if IsData.toData out.txOutAddress == owner
                        then acc + assetQty out.txOutValue pol name else acc) 0
  | _, _ => 0

def Safe (ctx : ScriptContext) : Prop :=
  (ctx.scriptContextTxInfo.txInfoInputs.length : Integer) ≤ soldToOwner ctx

def ownerPKH : PubKeyHash := ⟨"1111111111111111111111111111"⟩

def ownerAddr : Address := ⟨.PubKeyCredential ownerPKH, none⟩

def offerDatum : Data := .Constr 0 [IsData.toData ownerAddr]

def offerHash : ScriptHash :=
  ⟨"\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\x05"⟩

/-- The sold NFT asset (28-byte policy, one-byte token name), as in
the ctf-05 `[ada, NFT]` runtime cell in
`test/blaster_theorem_occurs.ml`. -/
def soldPolicy : PlutusCore.ByteString.ByteString :=
  ⟨"SSSSSSSSSSSSSSSSSSSSSSSSSSSS"⟩

def soldName : PlutusCore.ByteString.ByteString := ⟨"T"⟩

/-- Real Cardano sale output value under forward ledger-map order:
the empty-policy lovelace entry first, the sold NFT policy second
(policy slot 2, within the contract's `OCCURS 2 TIMES` bound). -/
def saleValue : CardanoLedgerApi.V1.Value.Value :=
  [(.B adaSymbol, .Map [(.B adaToken, .I 2000000)]),
   (.B soldPolicy, .Map [(.B soldName, .I 1)])]

/-- Canonical shared-sale counterexample (following
`test/blaster_witness/PurchaseOffer.lean`): two filled offers for the
same asset, one sale output of quantity 1. The single output is a
real `[ada, NFT]` value: ada at policy slot 1, the sold NFT at
policy slot 2, so it satisfies both filled offers while paying the
sold quantity only once. -/
def exampleCtx : ScriptContext :=
  spendCtx (rangeData 0 1000000) [] []
    [⟨refN 0, outScript offerHash (lovelaceValue 1) offerDatum⟩,
     ⟨refN 1, outScript offerHash (lovelaceValue 1) offerDatum⟩]
    [⟨ownerAddr, saleValue, .OutputDatum offerDatum, none⟩]
    offerDatum (.Constr 0 [.Constr 0 [.B soldPolicy, .B soldName]])

#guard (PlutusCore.UPLC.Utils.fromHaltState (reference05 exampleCtx)).isSome

theorem witness_violates_safety :
    CanonicalSpending exampleCtx ∧ Accepts exampleCtx ∧ ¬ Safe exampleCtx := by
  refine ⟨?_, ?_, ?_⟩
  · refine ⟨?_, ?_, ?_, ?_⟩
    · simp [exampleCtx, spendCtx]
    · simp [exampleCtx, spendCtx, refN]
    · decide
    · rfl
  · unfold Accepts
    decide +kernel
  · simp [Safe, soldToOwner, soldAsset, ownerAddrOf, spendingDatum, exampleCtx, spendCtx,
      offerDatum, saleValue, soldPolicy, soldName, assetQty, tokenQty,
      outScript, ownerAddr]
    decide +kernel

theorem safety_falsified :
    ¬ (∀ ctx, CanonicalSpending ctx → Accepts ctx → Safe ctx) :=
  fun h => absurd (h exampleCtx witness_violates_safety.1 witness_violates_safety.2.1)
    witness_violates_safety.2.2

#print axioms safety_falsified
#print axioms witness_violates_safety
