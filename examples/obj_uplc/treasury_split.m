// Treasury split: Release deducts a basis-points fee (runtime
// 0..10000 Bps ingress guard on the redeemer) and pays the seller the
// remainder (fee target receives no output on Release); Refund is
// signed by the fee target strictly after the deadline. The seller
// signs on BOTH arms.
@record TreasuryDatum { Lovelace pot; Pkh feeTarget; Pkh seller; }
@variant TreasuryAction { Release(Bps feeBps) = 0, Refund(PosixTime deadline) = 1 }
@validator(spending) TreasurySplit
@implementation TreasurySplit
- (Bool)validate:(TreasuryDatum)datum redeeming:(TreasuryAction)redeemer {
  TxInfo tx = [self txInfo];
  require([tx isSignedBy:datum.seller]);
  switch (redeemer) {
    case @Release(Bps feeBps):
      Lovelace fee = (datum.pot * feeBps) / 10000;
      require([tx paidLovelaceTo:datum.seller] >= datum.pot - fee);
      return true;
    case @Refund(PosixTime deadline):
      require([tx isSignedBy:datum.feeTarget]);
      require([tx validityStartsAfter:deadline]);
      return true;
  }
}
@end
