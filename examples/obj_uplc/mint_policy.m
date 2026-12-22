// Minting policy (Obj-uplC shootout ABI): the owner (PARAM sidecar)
// signed, exactly one token minted under the own policy, quantity 1,
// token name "TKN" (544b4e) — the shared SPADA shootout vectors
// (10/10). One shared fold over [tx mintFlattened] decodes each
// MintEntry once at loop-body entry and accumulates the own-policy
// count plus the "TKN" quantity.
@params { Pkh owner; }
@opaque MintRedeemer;
@validator(minting) MintPolicy
@implementation MintPolicy
- (Bool)policy:(MintRedeemer)redeemer {
  TxInfo tx = [self txInfo];
  PolicyId ownPol = [self ownPolicy];
  require([tx isSignedBy:owner]);
  Int ownCount = 0;
  Int tokenQty = 0;
  for (MintEntry e in [tx mintFlattened]) {
    if ([e policy] == ownPol) {
      ownCount = ownCount + 1;
      if ([e token] == "TKN") {
        tokenQty = [e qty];
      }
    }
  }
  require(ownCount == 1);
  require(tokenQty == 1);
  return true;
}
@end
