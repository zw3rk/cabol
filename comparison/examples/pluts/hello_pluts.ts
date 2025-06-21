// Source: HarmonicLabs documentation / Cardano Developer Portal
// Basic "Hello plu-ts" validator

import { 
  bool, 
  compile, 
  makeValidator, 
  PaymentCredentials, 
  pBool, 
  pfn, 
  Script, 
  ScriptType, 
  PScriptContext, 
  bs, 
  PPubKeyHash 
} from "@harmoniclabs/plu-ts";

// Define the validator logic
const helloPluts = pfn([
    PPubKeyHash.type,  // owner
    bs,                // message  
    PScriptContext.type
], bool)
(( owner, message, ctx ) => {
    // Check message is "Hello plu-ts"
    const isBeingPolite = message.eq("Hello plu-ts");
    
    // Check owner has signed
    const signedByOwner = ctx.tx.signatories.some( owner.eqTerm );
    
    // Both conditions must be true
    return isBeingPolite.and( signedByOwner );
});

// Compile to validator
export const untypedValidator = makeValidator( helloPluts );
export const compiledContract = compile( untypedValidator );
export const script = new Script( 
    ScriptType.PlutusV2, 
    compiledContract 
);