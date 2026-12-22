// Obj-uplC: English auction (CU-005 shootout ABI): datum Constr 0 [seller,
// policy, token, minBid, deadline, top]; top = SomeBid(Bid) @0 /
// NoBid @1; redeemer PlaceBid(bidder, amount) @0 / CloseAuction @1.
// PlaceBid continues the state in exactly one funded script output
// carrying the next datum inline (1-scalar Int fold; expected datum
// encoded once before the loop).
@record Bid { Pkh bidder; Lovelace amount; }
@variant OptBid { SomeBid(Bid current) = 0, NoBid = 1 }
@record AuctionDatum { Pkh seller; PolicyId policy; AssetName token; Lovelace minBid; PosixTime deadline; OptBid top; }
@variant AuctionAction { PlaceBid(Pkh bidder, Lovelace amount) = 0, CloseAuction = 1 }
@validator(spending) Auction
@implementation Auction
- (Bool)validate:(AuctionDatum)datum redeeming:(AuctionAction)redeemer {
  TxInfo tx = [self txInfo];
  switch (redeemer) {
    case @PlaceBid(Pkh bidder, Lovelace amount):
      require([tx isSignedBy:bidder]);
      require([tx validityEndsBefore:datum.deadline]);
      switch (datum.top) {
        case @SomeBid(Bid current):
          require(amount > current.amount);
          require([tx paidLovelaceTo:current.bidder] >= current.amount);
        case @NoBid:
          require(amount >= datum.minBid);
      }
      ScriptHash ownHash = [self ownScriptHash];
      AuctionDatum expected = @AuctionDatum { .seller = datum.seller, .policy = datum.policy, .token = datum.token, .minBid = datum.minBid, .deadline = datum.deadline, .top = @SomeBid(@Bid { .bidder = bidder, .amount = amount }) };
      Data expectedData = @encode(expected);
      Int contCount = 0;
      for (TxOut o in [tx outputs]) {
        if ([o paysScript:ownHash]) {
          require([o lovelace] >= amount);
          require([o assetPolicy:datum.policy token:datum.token] >= 1);
          require([o inlineDatum] == expectedData);
          contCount = contCount + 1;
        }
      }
      require(contCount == 1);
      return true;
    case @CloseAuction:
      require([tx validityStartsAtOrAfter:datum.deadline]);
      switch (datum.top) {
        case @SomeBid(Bid current):
          require([tx paidLovelaceTo:datum.seller] >= current.amount);
          require([tx paidAssetTo:current.bidder policy:datum.policy token:datum.token] >= 1);
          if ([tx isSignedBy:datum.seller]) {
            return true;
          }
          require([tx isSignedBy:current.bidder]);
          return true;
        case @NoBid:
          require([tx isSignedBy:datum.seller]);
          require([tx paidAssetTo:datum.seller policy:datum.policy token:datum.token] >= 1);
          return true;
      }
  }
}
@end
