\ @theorem 'VestingClaim'
\ @for spending
\ @assume valid context
\ @when signed by beneficiary of datum
\ @and validity start after deadline of datum
\ @accepts
\ @end
\ Vesting: shootout ABI exact. Accept iff beneficiary signed AND
\ validity starts strictly after deadline. Redeemer: any (dropped).
RECORD VESTING-DATUM 0 BENEFICIARY:PKH DEADLINE:POSIX END

: VALIDATE ( vesting-datum data -- bool )
  DROP
  DUP >BENEFICIARY SIGNED-BY?
  SWAP >DEADLINE STARTS-AFTER?
  AND ;
ENTRY SPENDING VALIDATE
