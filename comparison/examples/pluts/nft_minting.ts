// Source: plu-ts examples
// NFT minting policy

import {
  bool,
  compile,
  makeMintingPolicy,
  pBool,
  pfn,
  Script,
  ScriptType,
  PScriptContext,
  PTxOutRef,
  pstruct,
  pmatch,
  plet,
  int
} from "@harmoniclabs/plu-ts";

// Define mint redeemer
const PMintRedeemer = pstruct({
  PMintNFT: { utxoRef: PTxOutRef.type },
  PBurnNFT: {}
});

// NFT minting policy
const nftPolicy = pfn([
  PMintRedeemer.type,
  PScriptContext.type
], bool)
((redeemer, ctx) => {
  return pmatch(redeemer)
    .onPMintNFT(({ utxoRef }) => {
      // Check UTXO is being spent (ensures uniqueness)
      const utxoSpent = ctx.tx.inputs.some(input => 
        input.utxoRef.eq(utxoRef)
      );
      
      // Get minted amount for this policy
      const ownPolicyId = plet(ctx.purpose).in(purpose =>
        pmatch(purpose)
          .onMinting(({ currencySym }) => currencySym)
          ._(_ => perror(currencySym))
      );
      
      // Check exactly 1 token minted
      const mintedAmount = plet(
        ctx.tx.mint.head
      ).in(minted =>
        pmatch(minted)
          .onJust(({ val }) => val.snd.head.snd)
          .onNothing(_ => int(0))
      );
      
      return utxoSpent.and(mintedAmount.eq(int(1)));
    })
    .onPBurnNFT(_ => {
      // Allow burning without restrictions
      pBool(true)
    });
});

export const nftMintingScript = new Script(
  ScriptType.PlutusV2,
  compile(makeMintingPolicy(nftPolicy))
);