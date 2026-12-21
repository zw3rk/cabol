\ Vesting: shootout ABI exact. Accept iff beneficiary signed AND
\ validity starts strictly after deadline. Redeemer: any (dropped).
RECORD VESTING-DATUM 0 BENEFICIARY:PKH DEADLINE:POSIX END

: VALIDATE ( vesting-datum data -- bool )
  DROP
  DUP >BENEFICIARY SIGNED-BY?
  SWAP >DEADLINE STARTS-AFTER?
  AND ;
ENTRY SPENDING VALIDATE
