      *****************************************************************
      * LIQUIDITY-POOL.CPY - AMM liquidity pool structures
      *****************************************************************
      * This copybook provides data structures for implementing
      * automated market maker (AMM) liquidity pools.
      *
      * Usage:
      *   COPY domain/defi/liquidity-pool
      *        REPLACING ==PREFIX== BY ==MY-DEX==.
      *****************************************************************
       
      * Pool configuration
       01 PREFIXPOOL-CONFIG.
          05 PREFIXPOOL-ID           USAGE IS SCRIPT-HASH.
          05 PREFIXTOKEN-A-POLICY    USAGE IS POLICY-ID.
          05 PREFIXTOKEN-A-NAME      USAGE IS ASSET-NAME.
          05 PREFIXTOKEN-B-POLICY    USAGE IS POLICY-ID.
          05 PREFIXTOKEN-B-NAME      USAGE IS ASSET-NAME.
          05 PREFIXLP-TOKEN-POLICY   USAGE IS POLICY-ID.
          05 PREFIXFEE-NUMERATOR     PIC 9(6) VALUE 3.
          05 PREFIXFEE-DENOMINATOR   PIC 9(6) VALUE 1000.
       
      * Pool state
       01 PREFIXPOOL-STATE.
          05 PREFIXRESERVE-A         USAGE IS TOKEN-AMOUNT.
          05 PREFIXRESERVE-B         USAGE IS TOKEN-AMOUNT.
          05 PREFIXTOTAL-LP-TOKENS   USAGE IS TOKEN-AMOUNT.
          05 PREFIXCONSTANT-PRODUCT  PIC 9(18).
          05 PREFIXPOOL-LOCKED       PIC X VALUE 'N'.
             88 PREFIXPOOL-IS-LOCKED  VALUE 'Y'.
             88 PREFIXPOOL-IS-OPEN    VALUE 'N'.
       
      * Swap operation
       01 PREFIXSWAP-REQUEST.
          05 PREFIXSWAP-DIRECTION    PIC X.
             88 PREFIXA-TO-B          VALUE 'A'.
             88 PREFIXB-TO-A          VALUE 'B'.
          05 PREFIXINPUT-AMOUNT      USAGE IS TOKEN-AMOUNT.
          05 PREFIXMIN-OUTPUT        USAGE IS TOKEN-AMOUNT.
          05 PREFIXDEADLINE          USAGE IS TIMESTAMP.
       
      * Liquidity operation
       01 PREFIXLIQUIDITY-REQUEST.
          05 PREFIXOPERATION         PIC X.
             88 PREFIXADD-LIQUIDITY   VALUE 'A'.
             88 PREFIXREMOVE-LIQUIDITY VALUE 'R'.
          05 PREFIXTOKEN-A-AMOUNT   USAGE IS TOKEN-AMOUNT.
          05 PREFIXTOKEN-B-AMOUNT   USAGE IS TOKEN-AMOUNT.
          05 PREFIXLP-TOKEN-AMOUNT  USAGE IS TOKEN-AMOUNT.
          05 PREFIXSLIPPAGE-TOLERANCE PIC 9V9(4) VALUE 0.0050.
       
      * Calculation results
       01 PREFIXPOOL-CALCULATIONS.
          05 PREFIXOUTPUT-AMOUNT     USAGE IS TOKEN-AMOUNT.
          05 PREFIXPRICE-IMPACT      PIC 9(3)V9(6).
          05 PREFIXFEE-AMOUNT        USAGE IS TOKEN-AMOUNT.
          05 PREFIXNEW-RESERVE-A     USAGE IS TOKEN-AMOUNT.
          05 PREFIXNEW-RESERVE-B     USAGE IS TOKEN-AMOUNT.
          05 PREFIXLP-TOKENS-MINTED  USAGE IS TOKEN-AMOUNT.
       
      * Validation results
       01 PREFIXPOOL-VALIDATION.
          05 PREFIXSLIPPAGE-OK       PIC X VALUE 'N'.
             88 PREFIXWITHIN-SLIPPAGE VALUE 'Y'.
             88 PREFIXEXCEEDS-SLIPPAGE VALUE 'N'.
          05 PREFIXRESERVES-OK       PIC X VALUE 'N'.
             88 PREFIXRESERVES-VALID  VALUE 'Y'.
          05 PREFIXVALIDATION-ERROR  PIC X(60).