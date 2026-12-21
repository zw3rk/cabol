\ Minting policy: owner signed, exactly one token minted under the
\ own policy, quantity 1, token name "TKN" (Hex 544b4e). The owner is
\ a SUB-PARAM-1 script parameter (supply via --params sidecar).
PARAM OWNER PKH

: VALIDATE ( data -- bool )
  DROP
  OWNER SIGNED-BY?
  0 0
  FOLD-TX-MINT
    ELEM >POLICY OWN-POLICY =
    IF
      SWAP 1 + SWAP
      ELEM >TOKEN 0x544b4e =
      IF DROP ELEM >QUANTITY THEN
    THEN
  ENDFOLD
  1 = SWAP 1 = AND AND ;
ENTRY MINTING VALIDATE
