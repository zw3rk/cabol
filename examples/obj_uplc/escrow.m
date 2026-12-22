// Obj-uplC: Escrow: shootout ABI exact. Datum Constr 0 [buyer, seller, price];
// Release @0 signed by buyer paying seller >= price; Refund @1 signed
// by seller paying buyer >= price.
@record EscrowDatum { Pkh buyer; Pkh seller; Lovelace price; }
@variant EscrowAction { Release = 0, Refund = 1 }
@validator(spending) Escrow
@implementation Escrow
- (Bool)validate:(EscrowDatum)datum redeeming:(EscrowAction)redeemer {
  TxInfo tx = [self txInfo];
  switch (redeemer) {
    case @Release:
      require([tx isSignedBy:datum.buyer]);
      require([tx paidLovelaceTo:datum.seller] >= datum.price);
      return true;
    case @Refund:
      require([tx isSignedBy:datum.seller]);
      require([tx paidLovelaceTo:datum.buyer] >= datum.price);
      return true;
  }
}
@end
