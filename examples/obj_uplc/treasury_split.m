// Obj-uplC: Treasury split: Release deducts a basis-points fee (runtime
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
// @test 'release accepts'
// @set pot = 1000000
// @set fee-target = 0x46464646464646464646464646464646464646464646464646464646
// @set seller = 0x53535353535353535353535353535353535353535353535353535353
// @set signatory = 0x53535353535353535353535353535353535353535353535353535353
// @set redeemer-tag = 0
// @set redeemer = 500
// @set value = ada(950000)
// @expect accept
// @end
// @test 'release underpaid rejects'
// @set pot = 1000000
// @set fee-target = 0x46464646464646464646464646464646464646464646464646464646
// @set seller = 0x53535353535353535353535353535353535353535353535353535353
// @set signatory = 0x53535353535353535353535353535353535353535353535353535353
// @set redeemer-tag = 0
// @set redeemer = 500
// @set value = ada(900000)
// @expect reject
// @end
// @test 'release unsigned rejects'
// @set pot = 1000000
// @set fee-target = 0x46464646464646464646464646464646464646464646464646464646
// @set seller = 0x53535353535353535353535353535353535353535353535353535353
// @set signatory = 0x00000000000000000000000000000000000000000000000000000000
// @set redeemer-tag = 0
// @set redeemer = 500
// @set value = ada(950000)
// @expect reject
// @end
// @test 'refund accepts'
// @set pot = 1000000
// @set fee-target = 0x46464646464646464646464646464646464646464646464646464646
// @set seller = 0x53535353535353535353535353535353535353535353535353535353
// @set signatories = [0x46464646464646464646464646464646464646464646464646464646, 0x53535353535353535353535353535353535353535353535353535353]
// @set redeemer-tag = 1
// @set redeemer = 5000
// @set validity-lower = 5001
// @expect accept
// @end
// @test 'refund too early rejects'
// @set pot = 1000000
// @set fee-target = 0x46464646464646464646464646464646464646464646464646464646
// @set seller = 0x53535353535353535353535353535353535353535353535353535353
// @set signatories = [0x46464646464646464646464646464646464646464646464646464646, 0x53535353535353535353535353535353535353535353535353535353]
// @set redeemer-tag = 1
// @set redeemer = 5000
// @set validity-lower = 5000
// @expect reject
// @end
// @test 'release fee out of range rejects'
// @set pot = 1000000
// @set fee-target = 0x46464646464646464646464646464646464646464646464646464646
// @set seller = 0x53535353535353535353535353535353535353535353535353535353
// @set signatory = 0x53535353535353535353535353535353535353535353535353535353
// @set redeemer-tag = 0
// @set redeemer = 10001
// @set value = ada(0)
// @expect reject
// @end
