// Obj-uplC: Minting policy (Obj-uplC shootout ABI): the owner (PARAM sidecar)
// signed, exactly one token minted under the own policy, quantity 1,
// token name "TKN" (544b4e) — the shared SPADA shootout vectors
// (10/10). One shared fold over [tx mintFlattened] decodes each
// MintEntry once at loop-body entry and carries a single scalar
// state (0 = no own-policy entry yet, 1 = exactly one own-policy
// "TKN" entry of quantity 1 seen, 2 = spoiled).
@params { Pkh owner; }
@opaque MintRedeemer;
@validator(minting) MintPolicy
@implementation MintPolicy
- (Bool)policy:(MintRedeemer)redeemer {
  TxInfo tx = [self txInfo];
  PolicyId ownPol = [self ownPolicy];
  require([tx isSignedBy:owner]);
  Int state = 0;
  for (MintEntry e in [tx mintFlattened]) {
    if ([e policy] == ownPol) {
      if (state == 0 && [e token] == "TKN" && [e qty] == 1) {
        state = 1;
      } else {
        state = 2;
      }
    }
  }
  require(state == 1);
  return true;
}
@end
