// Source: plu-ts examples (adapted from Plutus)
// Time-locked vesting contract

import {
  bool,
  compile,
  makeValidator,
  pBool,
  pfn,
  Script,
  ScriptType,
  PScriptContext,
  PPubKeyHash,
  int,
  pstruct,
  plet,
  pmatch
} from "@harmoniclabs/plu-ts";

// Define vesting datum
const PVestingDatum = pstruct({
  PVestingDatum: {
    beneficiary: PPubKeyHash.type,
    deadline: int
  }
});

// Vesting validator
const vestingValidator = pfn([
  PVestingDatum.type,
  unit,  // redeemer not used
  PScriptContext.type
], bool)
((datum, _redeemer, ctx) => {
  // Destructure datum
  return pmatch(datum)
    .onPVestingDatum(({ beneficiary, deadline }) => {
      // Check beneficiary signed
      const signedByBeneficiary = 
        ctx.tx.signatories.some(beneficiary.eqTerm);
      
      // Check deadline passed
      const deadlineReached = plet(
        ctx.tx.interval.from.bound
      ).in(bound =>
        pmatch(bound)
          .onPFinite(({ n }) => deadline.ltEq(n))
          .onPPosInf(_ => pBool(true))
          .onPNegInf(_ => pBool(false))
      );
      
      // Both conditions must be true
      return signedByBeneficiary.and(deadlineReached);
    });
});

export const vestingScript = new Script(
  ScriptType.PlutusV2,
  compile(makeValidator(vestingValidator))
);