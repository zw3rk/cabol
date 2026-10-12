(* Karda locked libraries embedded in the binary (EP-KARDA M3).

   Each string below is a verbatim copy of its source under src/karda/lib/
   (test_ep_karda_m3's embedded-pin test fails on any drift, so the .karda
   files stay the source of truth). The provisional extension is [.karda]:
   the design names the files [PlutusV3.q] and [VestingDatumV1.q]. *)

let vesting_datum_v1 = {|/ VestingDatumV1.q
module VestingDatumV1;
imports:`PlutusV3;

VestingDatum:PlutusV3.constrType[
  0;
  `beneficiary`deadline!(
    PlutusV3.PubKeyHash;
    PlutusV3.POSIXTime
   )
 ];
|}

let plutus_v3 = {|/ PlutusV3.q — the Plutus V3 standard-library adapter.
/
/ The unwrapJust / spendingValidatorApply / spendingValidator text below is
/ the locked design's (AUTH:909-928), verbatim. The other five named pairs
/ and validator / anyValidator follow the same style; the design gives no
/ text for those seven, so theirs is provisional (WO-EP-KARDA M4).
/
/ The context-type, view and combinator declarations are provisional: the
/ design says views are "declared generically by the resolved type
/ interface" (AUTH:973-977) but gives no syntax.
module PlutusV3;

ScriptContext:PlutusV3.constrType[
  0;
  `tx`redeemer`scriptInfo!(
    PlutusV3.TxInfo;
    PlutusV3.Data;
    PlutusV3.ScriptInfo
   )
 ];
TxInfo:PlutusV3.constrType[0; 16];
SpendingScript:PlutusV3.constrType[
  1;
  `txOutRef`maybeDatum!(
    PlutusV3.Data;
    PlutusV3.Data
   )
 ];
RewardingScript:PlutusV3.constrType[
  2;
  `credential!(
    PlutusV3.Data
   )
 ];
MintingScript:PlutusV3.constrType[
  0;
  `currencySymbol!(
    PlutusV3.Data
   )
 ];
CertifyingScript:PlutusV3.constrType[
  3;
  `index`certificate!(
    PlutusV3.Data;
    PlutusV3.Data
   )
 ];
VotingScript:PlutusV3.constrType[
  4;
  `voter!(
    PlutusV3.Data
   )
 ];
ProposingScript:PlutusV3.constrType[
  5;
  `index`procedure!(
    PlutusV3.Data;
    PlutusV3.Data
   )
 ];
ScriptInfo:PlutusV3.opaqueType;

view TxInfo.signatories;
view TxInfo.validity.from;
view TxInfo.validity.to;
view TxInfo.mint.asset;
view ScriptContext.mint.asset = TxInfo.mint.asset;

combinator spendingValidator[spending; datum; 2; SpendingScript.maybeDatum.just];
combinator rewardingValidator[rewarding; credential; 2; RewardingScript.credential];
combinator mintingValidator[minting; policy; 2; self];
combinator certifyingValidator[certifying; certificate; 2; CertifyingScript.certificate];
combinator votingValidator[voting; voter; 2; VotingScript.voter];
combinator proposingValidator[proposing; proposal; 2; ProposingScript.procedure];
combinator validator[none; datum; 0];
combinator anyValidator[none; context; 1];

unwrapJust:{[maybeData;expectedType]
  require["Expected Just";0=constrTag maybeData];
  fields:constrFields maybeData;
  require["Expected exactly one Just field";1=count fields];
  cast[expectedType;first fields]
 };

spendingValidatorApply:{[datumType;userFunc;rawCtx]
  ctx:cast[ScriptContext;rawCtx];
  scriptInfo:ctx`scriptInfo;
  require["Not a spending script";1=constrTag scriptInfo];
  spending:cast[SpendingScript;scriptInfo];
  typedDatum:unwrapJust[spending`maybeDatum;datumType];
  result:userFunc[ctx`tx;typedDatum];
  require["validator returned false";result]
 };

spendingValidator:{[datumType;userFunc]
  spendingValidatorApply[datumType;userFunc;]
 };

rewardingValidatorApply:{[credType;userFunc;rawCtx]
  ctx:cast[ScriptContext;rawCtx];
  scriptInfo:ctx`scriptInfo;
  require["Not a rewarding script";2=constrTag scriptInfo];
  rewarding:cast[RewardingScript;scriptInfo];
  cred:cast[credType;rewarding`credential];
  result:userFunc[ctx`tx;cred];
  require["validator returned false";result]
 };

rewardingValidator:{[credType;userFunc]
  rewardingValidatorApply[credType;userFunc;]
 };

mintingValidatorApply:{[policyType;userFunc;rawCtx]
  ctx:cast[ScriptContext;rawCtx];
  scriptInfo:ctx`scriptInfo;
  require["Not a minting script";0=constrTag scriptInfo];
  minting:cast[MintingScript;scriptInfo];
  policy:cast[policyType;scriptInfo];
  result:userFunc[ctx`tx;policy];
  require["validator returned false";result]
 };

mintingValidator:{[policyType;userFunc]
  mintingValidatorApply[policyType;userFunc;]
 };

certifyingValidatorApply:{[certType;userFunc;rawCtx]
  ctx:cast[ScriptContext;rawCtx];
  scriptInfo:ctx`scriptInfo;
  require["Not a certifying script";3=constrTag scriptInfo];
  certifying:cast[CertifyingScript;scriptInfo];
  cert:cast[certType;certifying`certificate];
  result:userFunc[ctx`tx;cert];
  require["validator returned false";result]
 };

certifyingValidator:{[certType;userFunc]
  certifyingValidatorApply[certType;userFunc;]
 };

votingValidatorApply:{[voterType;userFunc;rawCtx]
  ctx:cast[ScriptContext;rawCtx];
  scriptInfo:ctx`scriptInfo;
  require["Not a voting script";4=constrTag scriptInfo];
  voting:cast[VotingScript;scriptInfo];
  voter:cast[voterType;voting`voter];
  result:userFunc[ctx`tx;voter];
  require["validator returned false";result]
 };

votingValidator:{[voterType;userFunc]
  votingValidatorApply[voterType;userFunc;]
 };

proposingValidatorApply:{[procType;userFunc;rawCtx]
  ctx:cast[ScriptContext;rawCtx];
  scriptInfo:ctx`scriptInfo;
  require["Not a proposing script";5=constrTag scriptInfo];
  proposing:cast[ProposingScript;scriptInfo];
  proc:cast[procType;proposing`procedure];
  result:userFunc[ctx`tx;proc];
  require["validator returned false";result]
 };

proposingValidator:{[procType;userFunc]
  proposingValidatorApply[procType;userFunc;]
 };

validator:{[f]
  result:f[];
  require["validator returned false";result]
 };

anyValidatorApply:{[f;rawCtx]
  ctx:cast[ScriptContext;rawCtx];
  result:f[ctx];
  require["validator returned false";result]
 };

anyValidator:{[f]
  anyValidatorApply[f;]
 };
|}
