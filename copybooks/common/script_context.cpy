      * Standard script context structure
       05 TX-INFO.
          10 TX-INPUTS OCCURS ==MAX-INPUTS== TIMES.
             15 INPUT-TX-HASH      USAGE IS TX-HASH.
             15 INPUT-TX-IDX       PIC 9(10).
          10 TX-OUTPUTS OCCURS ==MAX-OUTPUTS== TIMES.
             15 OUTPUT-ADDRESS     PIC X(118).
             15 OUTPUT-VALUE       USAGE IS LOVELACE.
          10 TX-SIGNATORIES OCCURS ==MAX-SIGNERS== TIMES.
             15 SIGNATORY-PKH      USAGE IS PKH.
          10 TX-VALID-RANGE.
             15 VALID-FROM         USAGE IS TIMESTAMP.
             15 VALID-TO           USAGE IS TIMESTAMP.
       05 SCRIPT-PURPOSE           PIC X(10).
          88 SPENDING-PURPOSE      VALUE "SPENDING".
          88 MINTING-PURPOSE       VALUE "MINTING".
          88 REWARDING-PURPOSE     VALUE "REWARDING".
          88 CERTIFYING-PURPOSE    VALUE "CERTIFYING".