// Source: plu-ts examples
// Oracle contract for providing off-chain data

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
  pmatch,
  plet,
  bs
} from "@harmoniclabs/plu-ts";

// Oracle datum
const POracleDatum = pstruct({
  POracleDatum: {
    oracleNFT: bs,         // NFT identifying oracle
    value: int,            // Current value
    lastUpdate: int        // Timestamp
  }
});

// Oracle redeemer
const POracleRedeemer = pstruct({
  PUpdate: { 
    newValue: int,
    newTimestamp: int 
  },
  PRead: {}  // Just reading the value
});

// Oracle validator
const oracleValidator = pfn([
  POracleDatum.type,
  POracleRedeemer.type,
  PScriptContext.type
], bool)
((datum, redeemer, ctx) => {
  return pmatch(datum)
    .onPOracleDatum(({ oracleNFT, value, lastUpdate }) =>
      pmatch(redeemer)
        .onPUpdate(({ newValue, newTimestamp }) => {
          // Check oracle NFT is in input
          const hasOracleNFT = ctx.tx.inputs.some(input =>
            input.resolved.value.some(asset =>
              asset.fst.eq(oracleNFT)
            )
          );
          
          // Check new timestamp is later
          const validTimestamp = lastUpdate.lt(newTimestamp);
          
          // Check continuing output has correct datum
          const correctOutput = plet(
            ctx.tx.outputs.filter(output =>
              output.address.eq(ctx.tx.inputs.head.resolved.address)
            ).head
          ).in(contOutput =>
            pmatch(contOutput.datum)
              .onInlineDatum(({ datum: outDatum }) =>
                pmatch(outDatum.as(POracleDatum.type))
                  .onPOracleDatum(newDatum =>
                    newDatum.value.eq(newValue)
                    .and(newDatum.lastUpdate.eq(newTimestamp))
                    .and(newDatum.oracleNFT.eq(oracleNFT))
                  )
              )
              ._(_ => pBool(false))
          );
          
          return hasOracleNFT
            .and(validTimestamp)
            .and(correctOutput);
        })
        .onPRead(_ => {
          // Anyone can read - just continue
          pBool(true)
        })
    );
});

export const oracleScript = new Script(
  ScriptType.PlutusV2,
  compile(makeValidator(oracleValidator))
);