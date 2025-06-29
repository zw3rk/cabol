      *****************************************************************
      * NFT-VALIDATION.CPY - NFT minting and transfer validation
      *****************************************************************
      * This copybook provides validation logic structures for NFT
      * operations including minting, burning, and transfers.
      *
      * Usage:
      *   COPY domain/tokens/nft-validation
      *        REPLACING ==PREFIX== BY ==MY-NFT==.
      *****************************************************************
       
      * NFT identification
       01 PREFIXNFT-IDENTITY.
          05 PREFIXCOLLECTION-ID     USAGE IS POLICY-ID.
          05 PREFIXNFT-NAME          USAGE IS ASSET-NAME.
          05 PREFIXEDITION-NUMBER    PIC 9(6).
          05 PREFIXMAX-EDITIONS      PIC 9(6) VALUE 1.
          05 PREFIXIS-UNIQUE         PIC X VALUE 'Y'.
             88 PREFIXONE-OF-ONE      VALUE 'Y'.
             88 PREFIXMULTIPLE-EDITIONS VALUE 'N'.
       
      * NFT ownership tracking
       01 PREFIXNFT-OWNERSHIP.
          05 PREFIXCURRENT-OWNER     USAGE IS PKH.
          05 PREFIXPREVIOUS-OWNER    USAGE IS PKH.
          05 PREFIXMINT-DATE         USAGE IS TIMESTAMP.
          05 PREFIXTRANSFER-COUNT    PIC 9(6) VALUE 0.
          05 PREFIXIS-LOCKED         PIC X VALUE 'N'.
             88 PREFIXNFT-LOCKED      VALUE 'Y'.
             88 PREFIXNFT-UNLOCKED    VALUE 'N'.
       
      * NFT operation validation
       01 PREFIXNFT-OPERATION.
          05 PREFIXOPERATION-TYPE    PIC X.
             88 PREFIXOP-MINT         VALUE 'M'.
             88 PREFIXOP-BURN         VALUE 'B'.
             88 PREFIXOP-TRANSFER     VALUE 'T'.
             88 PREFIXOP-LOCK         VALUE 'L'.
             88 PREFIXOP-UNLOCK       VALUE 'U'.
          05 PREFIXOPERATION-VALID   PIC X VALUE 'N'.
             88 PREFIXOP-ALLOWED      VALUE 'Y'.
             88 PREFIXOP-DENIED       VALUE 'N'.
       
      * NFT validation checks
       01 PREFIXNFT-CHECKS.
          05 PREFIXEXISTS-CHECK      PIC X VALUE 'N'.
             88 PREFIXNFT-EXISTS      VALUE 'Y'.
             88 PREFIXNFT-NOT-FOUND   VALUE 'N'.
          05 PREFIXOWNER-CHECK       PIC X VALUE 'N'.
             88 PREFIXOWNER-VERIFIED  VALUE 'Y'.
             88 PREFIXOWNER-MISMATCH  VALUE 'N'.
          05 PREFIXSUPPLY-CHECK      PIC X VALUE 'N'.
             88 PREFIXSUPPLY-OK       VALUE 'Y'.
             88 PREFIXSUPPLY-EXCEEDED VALUE 'N'.
          05 PREFIXCHECK-ERROR       PIC X(60).