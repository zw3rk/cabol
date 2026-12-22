// Obj-uplC: Vesting: shootout ABI exact. Datum Constr 0 [beneficiary, deadline];
// any redeemer. Strictly after deadline, the beneficiary must sign.
@record VestingDatum { Pkh beneficiary; PosixTime deadline; }
@opaque OpaqueRedeemer;
@validator(spending) Vesting
@implementation Vesting
- (Bool)validate:(VestingDatum)datum redeeming:(OpaqueRedeemer)redeemer {
  TxInfo tx = [self txInfo];
  if ([tx validityStartsAfter:datum.deadline]) {
    require([tx isSignedBy:datum.beneficiary]);
    return true;
  }
  return false;
}
@end
