// Source: plu-ts examples
// Multi-signature validator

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
  list,
  plet,
  plength
} from "@harmoniclabs/plu-ts";

// Define multisig datum
const PMultisigDatum = pstruct({
  PMultisigDatum: {
    signatories: list(PPubKeyHash.type),
    threshold: int
  }
});

// Multisig validator
const multisigValidator = pfn([
  PMultisigDatum.type,
  unit,
  PScriptContext.type
], bool)
((datum, _redeemer, ctx) => {
  return pmatch(datum)
    .onPMultisigDatum(({ signatories, threshold }) => {
      // Count valid signatures
      const validSigs = plet(
        signatories.filter(sig => 
          ctx.tx.signatories.some(sig.eqTerm)
        )
      ).in(filtered => plength.$( filtered ));
      
      // Check threshold met
      return threshold.ltEq(validSigs);
    });
});

export const multisigScript = new Script(
  ScriptType.PlutusV2,
  compile(makeValidator(multisigValidator))
);