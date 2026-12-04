      *****************************************************************
      * VALUE-CALCULATIONS.CPY - Common value calculation utilities
      *****************************************************************
      * This copybook provides data structures and fields for handling
      * ADA and token value calculations in smart contracts.
      *
      * Usage:
      *   COPY common/value-calculations
      *        REPLACING ==PREFIX== BY ==MY-CONTRACT==
      *                  ==MAX-ASSETS== BY ==10==.
      *****************************************************************
       
      * ADA value calculations
       01 PREFIXADA-CALCULATIONS.
          05 PREFIXTOTAL-ADA         USAGE IS LOVELACE.
          05 PREFIXFEE-AMOUNT        USAGE IS LOVELACE.
          05 PREFIXNET-ADA           USAGE IS LOVELACE.
          05 PREFIXMIN-ADA-REQUIRED  USAGE IS LOVELACE VALUE 2000000.
          05 PREFIXPROTOCOL-FEE-PCT  PIC 9V9(4) VALUE 0.0030.
       
      * Multi-asset value structure
       01 PREFIXASSET-VALUES.
          05 PREFIXASSET-COUNT       PIC 9(2) VALUE 0.
          05 PREFIXASSET OCCURS MAX-ASSETS TIMES.
             10 PREFIXPOLICY-ID      USAGE IS POLICY-ID.
             10 PREFIXASSET-NAME     USAGE IS ASSET-NAME.
             10 PREFIXTOKEN-AMOUNT   USAGE IS TOKEN-AMOUNT.
             10 PREFIXIS-VALID-ASSET PIC X VALUE 'N'.
                88 PREFIXASSET-VALID VALUE 'Y'.
       
      * Value comparison results
       01 PREFIXVALUE-CHECKS.
          05 PREFIXSUFFICIENT-ADA    PIC X VALUE 'N'.
             88 PREFIXADA-OK         VALUE 'Y'.
             88 PREFIXADA-INSUFFICIENT VALUE 'N'.
          05 PREFIXTOKEN-MATCH       PIC X VALUE 'N'.
             88 PREFIXTOKENS-OK      VALUE 'Y'.
             88 PREFIXTOKENS-MISMATCH VALUE 'N'.
       
      * Calculation working storage
       01 PREFIXCALC-WORK-AREAS.
          05 PREFIXTEMP-AMOUNT       USAGE IS LOVELACE.
          05 PREFIXPERCENTAGE-CALC   PIC 9(15)V9(6).
          05 PREFIXROUNDING-FACTOR   PIC 9 VALUE 0.
             88 PREFIXROUND-DOWN     VALUE 0.
             88 PREFIXROUND-UP       VALUE 1.
          05 PREFIXCALC-ERROR-MSG    PIC X(60).