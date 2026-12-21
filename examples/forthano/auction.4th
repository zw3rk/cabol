\ English auction (CU-005 shootout ABI): datum Constr 0 [seller,
\ policy, token, min-bid, deadline, top-bid]; top-bid SomeBid(Bid)
\ tag 0 / NoBid tag 1; redeemer PlaceBid(bidder, amount) tag 0 /
\ CloseAuction tag 1.
RECORD BID 0 BIDDER:PKH AMOUNT:LOV END
VARIANT OPT-BID SOME-BID:0:CURRENT:BID NO-BID:1 END
RECORD AUCTION-DATUM 0 SELLER:PKH POLICY:POLICY TOKEN:ASSET MIN-BID:LOV DEADLINE:POSIX TOP:OPT-BID END
VARIANT AUCTION-ACTION PLACE-BID:0:BIDDER:PKH:AMOUNT:LOV CLOSE-AUCTION:1 END

: CHK-SELLER ( list<data> auction-datum -- list<data> auction-datum )
  OVER 0 LIST-NTH-DATA UNBDATA OVER >SELLER PKH>BYTES = VERIFY ;
: CHK-POLICY ( list<data> auction-datum -- list<data> auction-datum )
  OVER 1 LIST-NTH-DATA UNBDATA OVER >POLICY POLICY>BYTES = VERIFY ;
: CHK-TOKEN ( list<data> auction-datum -- list<data> auction-datum )
  OVER 2 LIST-NTH-DATA UNBDATA OVER >TOKEN ASSET>BYTES = VERIFY ;
: CHK-MIN ( list<data> auction-datum -- list<data> auction-datum )
  OVER 3 LIST-NTH-DATA UNIDATA OVER >MIN-BID LOV>INT = VERIFY ;
: CHK-DEADLINE ( list<data> auction-datum -- list<data> auction-datum )
  OVER 4 LIST-NTH-DATA UNIDATA OVER >DEADLINE POSIX>INT = VERIFY ;

\ Inline datum must be the input datum with top = SomeBid(bidder,
\ amount).
: CHK-TOP ( list<data> auction-datum pkh lov -- lov pkh auction-datum )
  >R >R
  OVER 5 LIST-NTH-DATA
  DUP UNCONSTR-TAG 0 = VERIFY
  UNCONSTR-FIELDS DUP 0 LIST-NTH-DATA UNCONSTR-FIELDS
  >R >R R> DROP R>
  R> R>
  ROT ROT OVER 1 LIST-NTH-DATA UNIDATA >R ROT DUP LOV>INT R> = VERIFY
  >R OVER 0 LIST-NTH-DATA UNBDATA >R DUP PKH>BYTES R> = VERIFY
  R> ROT DROP
  >R >R >R DROP R> R> R> SWAP ROT ;

\ ( amount bidder datum inline -- amount bidder datum )
: CHECK-NEXT ( lov pkh auction-datum data -- lov pkh auction-datum )
  ROT >R ROT >R
  DUP UNCONSTR-FIELDS SWAP DROP SWAP
  CHK-SELLER CHK-POLICY CHK-TOKEN CHK-MIN CHK-DEADLINE
  R> R> SWAP CHK-TOP ;

\ ( auction-datum pkh -- int )  sum of policy/token at outputs paying pkh
: PAID-ASSET ( auction-datum pkh -- int )
  >R >R 0
  FOLD-TX-OUTPUTS
    R> R> DUP ELEM OUT-PAYS-PKH?
    IF
      >R DUP >POLICY >R DUP >TOKEN >R ELEM R> R> ROT ROT SWAP OUT-ASSET-QTY ROT + SWAP >R
    ELSE
      >R >R
    THEN
  ENDFOLD
  R> DROP R> DROP ;

\ ( -- int )  outputs paying the own script hash
: COUNT-SCRIPT ( -- int )
  OWN-SCRIPT-HASH 0
  FOLD-TX-OUTPUTS
    OVER ELEM OUT-PAYS-SCRIPT?
    IF 1 + THEN
  ENDFOLD
  SWAP DROP ;

\ ( auction-datum pkh lov -- bool )  every script output carries
\ >= amount lovelace, >= 1 auction token, and the next datum inline.
: CHECK-OUTPUTS ( auction-datum pkh lov -- bool )
  ROT >R SWAP >R >R TRUE
  FOLD-TX-OUTPUTS
    ELEM OWN-SCRIPT-HASH SWAP OUT-PAYS-SCRIPT?
    IF
      R> R> R>
      ROT DUP ELEM OUT-LOVELACE ROT >= VERIFY
      ROT >R >R DUP >POLICY >R DUP >TOKEN >R ELEM R> R> ROT ROT SWAP OUT-ASSET-QTY 1 >= VERIFY
      R> R> ROT
      ELEM OUT-INLINE-DATUM CHECK-NEXT
      >R >R >R
    THEN
  ENDFOLD
  R> DROP R> DROP R> DROP ;

: VALIDATE ( auction-datum auction-action -- bool )
  CASE
    PLACE-BID OF
      ROT ROT DUP SIGNED-BY? VERIFY ROT
      >R OVER >DEADLINE ENDS-BEFORE? VERIFY R>
      SWAP >R >R DUP >TOP
      CASE
        SOME-BID OF
          DUP >AMOUNT R> DUP ROT LOV>INT >R LOV>INT R> > VERIFY
          >R DUP >AMOUNT >R DUP >BIDDER PAID-TO R> >= VERIFY
          R> R> ROT DROP SWAP
        ENDOF
        NO-BID OF
          DUP >MIN-BID R> SWAP >R DUP R> LOV>INT >R LOV>INT R> >= VERIFY R> SWAP
        ENDOF
      ENDCASE
      COUNT-SCRIPT 1 = VERIFY
      CHECK-OUTPUTS
    ENDOF
    CLOSE-AUCTION OF
      DUP >DEADLINE STARTS-AT-OR-AFTER? VERIFY
      DUP >TOP
      CASE
        SOME-BID OF
          >R DUP >SELLER SIGNED-BY? >R R> R> DUP >BIDDER SIGNED-BY? ROT OR VERIFY
          DUP >AMOUNT >R SWAP DUP >SELLER PAID-TO R> >= VERIFY SWAP
          DUP >BIDDER ROT SWAP PAID-ASSET 1 >= VERIFY DROP
        ENDOF
        NO-BID OF
          DUP >SELLER SIGNED-BY? VERIFY
          DUP >SELLER PAID-ASSET 1 >= VERIFY
        ENDOF
      ENDCASE
      TRUE
    ENDOF
  ENDCASE ;
ENTRY SPENDING VALIDATE
