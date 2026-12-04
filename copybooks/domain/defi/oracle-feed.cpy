      *****************************************************************
      * ORACLE-FEED.CPY - Price oracle data feed structures
      *****************************************************************
      * This copybook provides data structures for implementing
      * and consuming price oracle feeds in DeFi protocols.
      *
      * Usage:
      *   COPY domain/defi/oracle-feed
      *        REPLACING ==PREFIX== BY ==MY-ORACLE==
      *                  ==MAX-FEEDS== BY ==10==.
      *****************************************************************
       
      * Oracle configuration
       01 PREFIXORACLE-CONFIG.
          05 PREFIXORACLE-NFT        USAGE IS ASSET-NAME.
          05 PREFIXORACLE-POLICY     USAGE IS POLICY-ID.
          05 PREFIXUPDATE-INTERVAL   USAGE IS SLOT.
          05 PREFIXMIN-SOURCES       PIC 9(2) VALUE 3.
          05 PREFIXDEVIATION-THRESHOLD PIC 9V9(4) VALUE 0.0200.
       
      * Price feed data
       01 PREFIXPRICE-FEED.
          05 PREFIXASSET-PAIR        PIC X(20).
             88 PREFIXADA-USD         VALUE "ADA/USD".
             88 PREFIXBTC-ADA         VALUE "BTC/ADA".
             88 PREFIXCUSTOM-PAIR     VALUE "CUSTOM".
          05 PREFIXCURRENT-PRICE     PIC 9(10)V9(8).
          05 PREFIXPRICE-TIMESTAMP   USAGE IS TIMESTAMP.
          05 PREFIXPRICE-VALID-UNTIL USAGE IS TIMESTAMP.
          05 PREFIXPRICE-DECIMALS    PIC 9(2) VALUE 8.
       
      * Multiple price sources
       01 PREFIXPRICE-SOURCES.
          05 PREFIXSOURCE-COUNT      PIC 9(2) VALUE 0.
          05 PREFIXPRICE-SOURCE OCCURS MAX-FEEDS TIMES.
             10 PREFIXSOURCE-ID      PIC X(20).
             10 PREFIXSOURCE-PRICE   PIC 9(10)V9(8).
             10 PREFIXSOURCE-TIME    USAGE IS TIMESTAMP.
             10 PREFIXSOURCE-VALID   PIC X VALUE 'N'.
                88 PREFIXSOURCE-OK   VALUE 'Y'.
       
      * Oracle validation
       01 PREFIXORACLE-VALIDATION.
          05 PREFIXFEED-FRESHNESS    PIC X VALUE 'N'.
             88 PREFIXFEED-FRESH     VALUE 'Y'.
             88 PREFIXFEED-STALE     VALUE 'N'.
          05 PREFIXPRICE-CONSENSUS   PIC X VALUE 'N'.
             88 PREFIXCONSENSUS-OK   VALUE 'Y'.
             88 PREFIXNO-CONSENSUS   VALUE 'N'.
          05 PREFIXORACLE-AUTHENTIC  PIC X VALUE 'N'.
             88 PREFIXORACLE-VALID   VALUE 'Y'.
       
      * Price calculations
       01 PREFIXPRICE-CALC-WS.
          05 PREFIXMEDIAN-PRICE      PIC 9(10)V9(8).
          05 PREFIXAVERAGE-PRICE     PIC 9(10)V9(8).
          05 PREFIXPRICE-DEVIATION   PIC 9(3)V9(6).
          05 PREFIXAGGREGATED-PRICE  PIC 9(10)V9(8).