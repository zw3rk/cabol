\ Hydra DOOM payout invariants: exact Settlement_Redeemer schema
\ from hydra_doom_schema.json (Start_Match 0, Submit_Checkpoint 1,
\ Settle_Winner 2 [Winner_Pkh, Winner_Payout, Fee_Payout],
\ Abort_Refund 3 []). The match must be Active; on Settle_Winner the
\ winner signed, was paid at least Winner_Payout, and
\ Winner_Payout + Fee_Payout = Pot; Abort_Refund needs a player.
ENUM MATCH-STATE LOBBY:0 READY:1 ACTIVE:2 DISPUTED:3 SETTLED:4 ABORTED:5 END
RECORD MATCH-DATUM 0 MATCH-ID:BYTES WAD-HASH:BYTES PLAYER1:PKH PLAYER2:PKH POT-LOVELACE:INT STATE:MATCH-STATE LAST-GAMETIC:INT LAST-MEM-HASH:BYTES END
VARIANT SETTLEMENT-REDEEMER START-MATCH:0:WAD-HASH:BYTES SUBMIT-CHECKPOINT:1:NEW-GAMETIC:INT:NEW-MEM-HASH:BYTES SETTLE-WINNER:2:WINNER-PKH:PKH WINNER-PAYOUT:LOV FEE-PAYOUT:LOV ABORT-REFUND:3 END

\ Paid-to-winner covers the winner payout. ( pkh lov -- bool )
: PAIDCMP ( pkh lov -- bool ) SWAP PAID-TO SWAP >= ;

\ Winner payout + fee payout equals the pot. ( datum lov lov bool -- bool bool )
: SUMOKB ( match-datum lov lov bool -- bool bool )
  >R + OVER >POT-LOVELACE INT>LOV = R> ROT DROP ;

: VALIDATE ( match-datum settlement-redeemer -- bool )
  SWAP DUP >STATE ACTIVE = VERIFY SWAP
  CASE
    START-MATCH OF
      DROP FALSE SWAP DROP
    ENDOF
    SUBMIT-CHECKPOINT OF
      DROP DROP FALSE SWAP DROP
    ENDOF
    SETTLE-WINNER OF
      ROT SWAP ROT ROT OVER >R
      DUP SIGNED-BY? >R
      SWAP PAIDCMP >R
      R> R> AND R> SWAP SUMOKB AND
    ENDOF
    ABORT-REFUND OF
      DUP >PLAYER1 SIGNED-BY?
      SWAP DUP >PLAYER2 SIGNED-BY?
      ROT OR SWAP DROP
    ENDOF
  ENDCASE ;
ENTRY SPENDING VALIDATE
INVARIANT SETTLE-WINNER-PAYS-WINNER ;
