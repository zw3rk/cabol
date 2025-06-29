      *****************************************************************
      * TOKEN-METADATA.CPY - CIP-25/CIP-68 token metadata structures
      *****************************************************************
      * This copybook provides data structures for handling token
      * metadata according to Cardano Improvement Proposals.
      *
      * Usage:
      *   COPY domain/tokens/token-metadata
      *        REPLACING ==PREFIX== BY ==MY-NFT==.
      *****************************************************************
       
      * CIP-25 NFT Metadata structure
       01 PREFIXCIP25-METADATA.
          05 PREFIXTOKEN-NAME        PIC X(64).
          05 PREFIXTOKEN-IMAGE       PIC X(128).
          05 PREFIXTOKEN-DESCRIPTION PIC X(256).
          05 PREFIXMEDIA-TYPE        PIC X(32) VALUE "image/png".
          05 PREFIXTOKEN-ATTRIBUTES.
             10 PREFIXATTR-COUNT     PIC 9(2) VALUE 0.
             10 PREFIXATTRIBUTE OCCURS 20 TIMES.
                15 PREFIXATTR-NAME   PIC X(32).
                15 PREFIXATTR-VALUE  PIC X(64).
       
      * CIP-68 Reference Token structure
       01 PREFIXCIP68-REFERENCE.
          05 PREFIXREF-TOKEN-LABEL   PIC 9(3) VALUE 100.
             88 PREFIXIS-REF-TOKEN   VALUE 100.
             88 PREFIXIS-USER-TOKEN  VALUE 222.
          05 PREFIXTOKEN-VERSION     PIC 9(2) VALUE 1.
          05 PREFIXEXTRA-DATA        PIC X(500).
       
      * Token properties
       01 PREFIXTOKEN-PROPERTIES.
          05 PREFIXIS-FUNGIBLE       PIC X VALUE 'N'.
             88 PREFIXFUNGIBLE-TOKEN VALUE 'Y'.
             88 PREFIXNON-FUNGIBLE   VALUE 'N'.
          05 PREFIXDECIMALS          PIC 9(2) VALUE 0.
          05 PREFIXTOKEN-SYMBOL      PIC X(10).
          05 PREFIXROYALTY-PERCENT   PIC 9V9(4) VALUE 0.
          05 PREFIXROYALTY-ADDRESS   PIC X(118).
       
      * Metadata validation
       01 PREFIXMETADATA-STATUS.
          05 PREFIXMETADATA-VALID    PIC X VALUE 'N'.
             88 PREFIXMETADATA-OK    VALUE 'Y'.
             88 PREFIXMETADATA-ERROR VALUE 'N'.
          05 PREFIXVALIDATION-MSG    PIC X(60).