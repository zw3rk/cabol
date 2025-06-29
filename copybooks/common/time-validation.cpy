      *****************************************************************
      * TIME-VALIDATION.CPY - Common time-based validation patterns
      *****************************************************************
      * This copybook provides reusable time validation structures
      * and data definitions for smart contracts that need to enforce
      * time-based constraints.
      *
      * Usage:
      *   COPY common/time-validation.
      *
      * Or with replacements:
      *   COPY common/time-validation
      *        REPLACING ==PREFIX== BY ==MY-CONTRACT==.
      *****************************************************************
       
       01 PREFIXTIME-VALIDATION-DATA.
          05 PREFIXDEADLINE           USAGE IS TIMESTAMP.
          05 PREFIXLOCK-PERIOD        USAGE IS SLOT.
          05 PREFIXVESTING-START      USAGE IS TIMESTAMP.
          05 PREFIXVESTING-END        USAGE IS TIMESTAMP.
          05 PREFIXCLIFF-PERIOD       USAGE IS SLOT.
       
       01 PREFIXTIME-STATUS.
          05 PREFIXIS-BEFORE-DEADLINE PIC X VALUE 'N'.
             88 PREFIXBEFORE-DEADLINE VALUE 'Y'.
             88 PREFIXAFTER-DEADLINE  VALUE 'N'.
          05 PREFIXIS-LOCKED         PIC X VALUE 'N'.
             88 PREFIXLOCKED          VALUE 'Y'.
             88 PREFIXUNLOCKED        VALUE 'N'.
          05 PREFIXVESTING-COMPLETE  PIC X VALUE 'N'.
             88 PREFIXFULLY-VESTED    VALUE 'Y'.
             88 PREFIXSTILL-VESTING   VALUE 'N'.
       
      * Time calculation working storage
       01 PREFIXTIME-CALC-WS.
          05 PREFIXELAPSED-TIME      USAGE IS SLOT.
          05 PREFIXVESTING-DURATION  USAGE IS SLOT.
          05 PREFIXVESTED-AMOUNT     USAGE IS LOVELACE.
          05 PREFIXTOTAL-AMOUNT      USAGE IS LOVELACE.
          05 PREFIXVESTING-PERCENT   PIC 9(3)V9(6).
       
      * Common time check results
       01 PREFIXTIME-CHECK-RESULTS.
          05 PREFIXTIME-CHECK-PASSED PIC X VALUE 'N'.
             88 PREFIXTIME-VALID      VALUE 'Y'.
             88 PREFIXTIME-INVALID    VALUE 'N'.
          05 PREFIXTIME-ERROR-MSG    PIC X(60).