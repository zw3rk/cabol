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
