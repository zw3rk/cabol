      *****************************************************************
      * MINTING-POLICY.CPY - Standard minting policy structures
      *****************************************************************
      * This copybook provides data structures for implementing
      * token minting policies in Cardano smart contracts.
      *
      * Usage:
      *   COPY domain/tokens/minting-policy
      *        REPLACING ==PREFIX== BY ==MY-TOKEN==
      *                  ==MAX-MINTS== BY ==100==.
      *****************************************************************
       
      * Minting policy configuration
       01 PREFIXMINTING-CONFIG.
          05 PREFIXPOLICY-ID         USAGE IS POLICY-ID.
          05 PREFIXMAX-SUPPLY        USAGE IS TOKEN-AMOUNT.
          05 PREFIXMINTING-DEADLINE  USAGE IS TIMESTAMP.
          05 PREFIXALLOW-BURNING     PIC X VALUE 'Y'.
             88 PREFIXBURNING-ALLOWED VALUE 'Y'.
             88 PREFIXBURNING-DENIED  VALUE 'N'.
          05 PREFIXONE-TIME-MINT     PIC X VALUE 'N'.
             88 PREFIXSINGLE-MINT     VALUE 'Y'.
             88 PREFIXMULTIPLE-MINTS  VALUE 'N'.
       
      * Minting authorization
       01 PREFIXMINT-AUTHORITY.
          05 PREFIXMINTER-PKH        USAGE IS PKH.
          05 PREFIXMINTER-ROLE       PIC X(10).
             88 PREFIXOWNER-MINTER    VALUE "OWNER".
             88 PREFIXDELEGATED-MINTER VALUE "DELEGATED".
          05 PREFIXMINT-LIMITS.
             10 PREFIXMAX-PER-TX     USAGE IS TOKEN-AMOUNT.
             10 PREFIXTOTAL-ALLOWED  USAGE IS TOKEN-AMOUNT.
             10 PREFIXALREADY-MINTED USAGE IS TOKEN-AMOUNT.
       
      * Minting transaction data
       01 PREFIXMINT-REQUEST.
          05 PREFIXMINT-AMOUNT       USAGE IS TOKEN-AMOUNT.
          05 PREFIXMINT-TYPE         PIC X VALUE 'M'.
             88 PREFIXIS-MINTING      VALUE 'M'.
             88 PREFIXIS-BURNING      VALUE 'B'.
          05 PREFIXTOKEN-NAME        USAGE IS ASSET-NAME.
          05 PREFIXRECIPIENT-ADDRESS PIC X(118).
       
      * Minting validation results
       01 PREFIXMINT-VALIDATION.
          05 PREFIXMINT-ALLOWED      PIC X VALUE 'N'.
             88 PREFIXMINT-APPROVED   VALUE 'Y'.
             88 PREFIXMINT-REJECTED   VALUE 'N'.
          05 PREFIXSUPPLY-CHECK      PIC X VALUE 'N'.
             88 PREFIXWITHIN-SUPPLY   VALUE 'Y'.
             88 PREFIXEXCEEDS-SUPPLY  VALUE 'N'.
          05 PREFIXMINT-ERROR        PIC X(60).
       
      * Working storage for minting calculations
       01 PREFIXMINT-CALC-WS.
          05 PREFIXNEW-TOTAL-SUPPLY  USAGE IS TOKEN-AMOUNT.
          05 PREFIXREMAINING-SUPPLY  USAGE IS TOKEN-AMOUNT.
          05 PREFIXMINT-INDEX        PIC 9(3).