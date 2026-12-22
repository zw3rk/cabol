// Obj-uplC: Hydra DOOM payout invariants: exact ABI parity with
// hydra_doom_schema.json (MatchDatum Constr 0, MatchState variant,
// SettlementRedeemer StartMatch@0[wad_hash],
// SubmitCheckpoint@1[new_gametic, new_mem_hash],
// SettleWinner@2[winner_pkh, winner_payout, fee_payout],
// AbortRefund@3[]). Settle requires Active state, winner signature,
// winner paid, and payout + fee == pot exactly. Start/Submit arms
// reject here (payout settlement only, as in payout_invariants.ada).
@variant MatchState { Lobby = 0, Ready = 1, Active = 2, Disputed = 3, Settled = 4, Aborted = 5 }
@record MatchDatum { Bytes matchId; Bytes wadHash; Pkh player1; Pkh player2; Lovelace potLovelace; MatchState state; Int lastGametic; Bytes lastMemHash; }
@variant SettlementRedeemer { StartMatch(Bytes wadHash) = 0, SubmitCheckpoint(Int newGametic, Bytes newMemHash) = 1, SettleWinner(Pkh winnerPkh, Lovelace winnerPayout, Lovelace feePayout) = 2, AbortRefund = 3 }
@validator(spending) PayoutInvariants
@implementation PayoutInvariants
- (Bool)validate:(MatchDatum)datum redeeming:(SettlementRedeemer)redeemer {
  TxInfo tx = [self txInfo];
  require(datum.state == @Active);
  switch (redeemer) {
    case @StartMatch(Bytes wadHash):
      return false;
    case @SubmitCheckpoint(Int newGametic, Bytes newMemHash):
      return false;
    case @SettleWinner(Pkh winnerPkh, Lovelace winnerPayout, Lovelace feePayout):
      require([tx isSignedBy:winnerPkh]);
      require(winnerPayout + feePayout == datum.potLovelace);
      require([tx paidLovelaceTo:winnerPkh] >= winnerPayout);
      return true;
    case @AbortRefund:
      require([tx isSignedBy:datum.player1] || [tx isSignedBy:datum.player2]);
      return true;
  }
}
@end
