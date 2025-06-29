      *****************************************************************
      * STAKING-REWARDS.CPY - Staking and reward calculation structures
      *****************************************************************
      * This copybook provides data structures for implementing
      * staking protocols with reward distribution mechanisms.
      *
      * Usage:
      *   COPY domain/defi/staking-rewards
      *        REPLACING ==PREFIX== BY ==MY-STAKE==
      *                  ==MAX-STAKERS== BY ==1000==.
      *****************************************************************
       
      * Staking pool configuration
       01 PREFIXSTAKING-CONFIG.
          05 PREFIXSTAKE-TOKEN       USAGE IS POLICY-ID.
          05 PREFIXREWARD-TOKEN      USAGE IS POLICY-ID.
          05 PREFIXMIN-STAKE-AMOUNT  USAGE IS TOKEN-AMOUNT.
          05 PREFIXLOCK-PERIOD       USAGE IS SLOT.
          05 PREFIXREWARD-RATE       PIC 9(6)V9(6).
          05 PREFIXCOMPOUND-INTERVAL PIC X(10).
             88 PREFIXDAILY-COMPOUND  VALUE "DAILY".
             88 PREFIXWEEKLY-COMPOUND VALUE "WEEKLY".
             88 PREFIXNO-COMPOUND     VALUE "NONE".
       
      * Staker information
       01 PREFIXSTAKER-DATA.
          05 PREFIXSTAKER-ADDRESS    PIC X(118).
          05 PREFIXSTAKED-AMOUNT     USAGE IS TOKEN-AMOUNT.
          05 PREFIXSTAKE-TIMESTAMP   USAGE IS TIMESTAMP.
          05 PREFIXLAST-CLAIM-TIME   USAGE IS TIMESTAMP.
          05 PREFIXPENDING-REWARDS   USAGE IS TOKEN-AMOUNT.
          05 PREFIXTOTAL-EARNED      USAGE IS TOKEN-AMOUNT.
          05 PREFIXIS-LOCKED         PIC X VALUE 'N'.
             88 PREFIXSTAKE-LOCKED    VALUE 'Y'.
             88 PREFIXSTAKE-UNLOCKED  VALUE 'N'.
       
      * Pool state
       01 PREFIXPOOL-STATE.
          05 PREFIXTOTAL-STAKED      USAGE IS TOKEN-AMOUNT.
          05 PREFIXTOTAL-REWARDS     USAGE IS TOKEN-AMOUNT.
          05 PREFIXDISTRIBUTED       USAGE IS TOKEN-AMOUNT.
          05 PREFIXREWARD-PER-TOKEN  PIC 9(10)V9(18).
          05 PREFIXLAST-UPDATE-TIME  USAGE IS TIMESTAMP.
          05 PREFIXACTIVE-STAKERS    PIC 9(6) VALUE 0.
       
      * Reward calculations
       01 PREFIXREWARD-CALC.
          05 PREFIXTIME-STAKED       USAGE IS SLOT.
          05 PREFIXREWARD-MULTIPLIER PIC 9(3)V9(6) VALUE 1.
          05 PREFIXBASE-REWARD       USAGE IS TOKEN-AMOUNT.
          05 PREFIXBONUS-REWARD      USAGE IS TOKEN-AMOUNT.
          05 PREFIXTOTAL-REWARD      USAGE IS TOKEN-AMOUNT.
       
      * Staking operation
       01 PREFIXSTAKE-OPERATION.
          05 PREFIXOPERATION-TYPE    PIC X.
             88 PREFIXOP-STAKE        VALUE 'S'.
             88 PREFIXOP-UNSTAKE      VALUE 'U'.
             88 PREFIXOP-CLAIM        VALUE 'C'.
             88 PREFIXOP-RESTAKE      VALUE 'R'.
          05 PREFIXOPERATION-AMOUNT  USAGE IS TOKEN-AMOUNT.
          05 PREFIXOPERATION-VALID   PIC X VALUE 'N'.
             88 PREFIXOP-APPROVED     VALUE 'Y'.
          05 PREFIXOPERATION-ERROR   PIC X(60).