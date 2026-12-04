      *****************************************************************
      * SIGNATURE-VALIDATION.CPY - Multi-signature validation patterns
      *****************************************************************
      * This copybook provides structures for implementing multi-sig
      * validation in smart contracts.
      *
      * Usage:
      *   COPY common/signature-validation
      *        REPLACING ==MAX-SIGNERS== BY ==5==
      *                  ==MIN-REQUIRED== BY ==3==.
      *****************************************************************
       
       01 PREFIXMULTISIG-CONFIG.
          05 PREFIXREQUIRED-SIGNATURES PIC 9(2) VALUE MIN-REQUIRED.
          05 PREFIXTOTAL-SIGNERS       PIC 9(2) VALUE MAX-SIGNERS.
       
       01 PREFIXAUTHORIZED-SIGNERS.
          05 PREFIXSIGNER OCCURS MAX-SIGNERS TIMES.
             10 PREFIXSIGNER-PKH      USAGE IS PKH.
             10 PREFIXIS-ACTIVE       PIC X VALUE 'Y'.
                88 PREFIXSIGNER-ACTIVE VALUE 'Y'.
                88 PREFIXSIGNER-INACTIVE VALUE 'N'.
       
       01 PREFIXSIGNATURE-TRACKING.
          05 PREFIXSIGNATURES-PROVIDED PIC 9(2) VALUE 0.
          05 PREFIXSIGNATURE-STATUS    PIC X VALUE 'P'.
             88 PREFIXSIG-PENDING      VALUE 'P'.
             88 PREFIXSIG-COMPLETE     VALUE 'C'.
             88 PREFIXSIG-FAILED       VALUE 'F'.
          05 PREFIXCHECKED-SIGNERS OCCURS MAX-SIGNERS TIMES.
             10 PREFIXWAS-CHECKED     PIC X VALUE 'N'.
                88 PREFIXALREADY-CHECKED VALUE 'Y'.
       
      * Working storage for signature validation
       01 PREFIXSIG-VALIDATION-WS.
          05 PREFIXSIGNER-INDEX       PIC 9(2).
          05 PREFIXFOUND-SIGNER       PIC X VALUE 'N'.
             88 PREFIXSIGNER-FOUND    VALUE 'Y'.
             88 PREFIXSIGNER-NOT-FOUND VALUE 'N'.
          05 PREFIXVALIDATION-ERROR   PIC X(60).