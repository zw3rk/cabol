\ Treasury split: SPADA parity. Release pays the seller at least
\ pot - fee (fee = pot * fee-bps / 10000, truncating); Refund needs
\ the fee-target signature after the deadline. The seller signs on
\ BOTH arms; fee-bps carries a runtime 0..10000 ingress guard.
RECORD TREASURY-DATUM 0 POT:LOV FEE-TARGET:PKH SELLER:PKH END
VARIANT TREASURY-ACTION RELEASE:0:FEE-BPS:BPS REFUND:1:DEADLINE:POSIX END

: FEE ( lov bps -- lov ) 10000 */ ;

: NEED ( treasury-datum bps -- lov )
  >R DUP >POT R> FEE SWAP >POT SWAP - ;

: VALIDATE ( treasury-datum treasury-action -- bool )
  CASE
    RELEASE OF
      OVER >SELLER >R
      OVER >SELLER PAID-TO >R NEED R> SWAP >=
      R> SIGNED-BY? AND
    ENDOF
    REFUND OF
      OVER >FEE-TARGET SIGNED-BY?
      SWAP STARTS-AFTER?
      ROT >SELLER SIGNED-BY? AND AND
    ENDOF
  ENDCASE ;
ENTRY SPENDING VALIDATE
