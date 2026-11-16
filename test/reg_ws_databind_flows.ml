(** Lane 59 r3: WORKING-STORAGE scalars that receive Data keep working.

    The r1 fix (leave WS leaf scalars unmarked so operand lifting wraps
    their native initial values) is only half of the representation
    contract: a WS leaf can also be BOUND to a raw Data value after
    init — by MOVE from a LINKAGE field, from a preamble-bound
    CURRENT-* name, from an already-Data-marked WS name (chained
    MOVE), into a USAGE DATA leaf, or from a table element (which MOVE
    unwraps to native). Binding raw Data without marking makes a later
    lift wrap the Data value a second time ([bData]/[iData] of Data
    faults `Type mismatch'). The r3 rule (controller option A) keeps
    EXACTLY MAIN's representation for every name with a Data-valued
    write anywhere (MAIN's declaration blanket plus its CALL-site
    marks, restored verbatim) and only leaves written-nowhere WS
    leaves unmarked; the r2 write-site marks and seeding pre-pass are
    gone.

    Each cell compiles with HEAD (CABOL_REVIEW_CLI) at -O 1 and default
    and evaluates with pluc under a ledger-shaped minting context;
    MAIN (CABOL_CBL59_MAIN, the pre-fix exe) outcomes are recorded
    alongside and never gate HEAD. The MAIN exe resolves via
    test/ref_exe.ml ($CABOL_CBL59_MAIN override, else the `make
    reference-exes` cache), failing closed without either. Run with
    CABOL_REVIEW_CLI and pluc on PATH. *)

open OUnit2

let head_exe = Sys.getenv_opt "CABOL_REVIEW_CLI"

(** MAIN exe: the pre-fix compiler at the pinned commit, via
    test/ref_exe.ml ($CABOL_CBL59_MAIN override, else the `make
    reference-exes` cache). *)
let main_exe = Ref_exe.resolve Ref_exe.Cbl59_main

let require_pluc () =
  if Sys.command "command -v pluc >/dev/null 2>&1" <> 0 then
    failwith "reg_ws_databind_flows requires pluc on PATH"

let require_head () =
  match head_exe with
  | None -> failwith "reg_ws_databind_flows requires CABOL_REVIEW_CLI (HEAD exe)"
  | Some exe -> exe

let policy = String.make 56 'a'
let myield = "4d5949454c44"
let other_name = "4f54484552"
let z32 = String.make 64 '0'

let interval =
  "Constr 0 [Constr 0 [Constr 0 [], Constr 0 []], \
   Constr 0 [Constr 2 [], Constr 0 []]]"

let txinfo mint =
  Printf.sprintf
    "Constr 0 [List [], List [], List [], I 200000, %s, List [], Map [], \
     %s, List [], Map [], Map [], B #%s, Map [], List [], Constr 1 [], \
     Constr 1 []]"
    mint interval z32

let mint_val pol name qty =
  Printf.sprintf "Map [(B #%s, Map [(B #%s, I %d)])]" pol name qty

let ctx mint redeemer =
  Printf.sprintf "(con data (Constr 0 [%s, %s, Constr 0 [B #%s]]))"
    (txinfo mint) redeemer policy

let datum_hit = ctx (mint_val policy myield 5) "Constr 0 []"
let datum_miss_name = ctx (mint_val policy other_name 5) "Constr 0 []"
let datum_hit7 = ctx (mint_val policy myield 5) "I 7"
let datum_hit8 = ctx (mint_val policy myield 5) "I 8"

let linkage =
  "       LINKAGE SECTION.\n       01 SCRIPT-CONTEXT USAGE DATA TAG 0.\n          \
   02 TX-INFO USAGE DATA TAG 0.\n             03 FILLER USAGE DATA.\n             \
   03 FILLER USAGE DATA.\n             03 FILLER USAGE DATA.\n             \
   03 MINT-VALUE USAGE DATA MAP-OF BYTESTRING TO DATA.\n             \
   03 FILLER USAGE DATA.\n             03 FILLER USAGE DATA.\n             \
   03 FILLER USAGE DATA.\n             03 FILLER USAGE DATA.\n             \
   03 FILLER USAGE DATA.\n             03 FILLER USAGE DATA.\n             \
   03 FILLER USAGE DATA.\n             03 FILLER USAGE DATA.\n             \
   03 FILLER USAGE DATA.\n             03 FILLER USAGE DATA.\n             \
   03 FILLER USAGE DATA.\n          02 REDEEMER USAGE DATA.\n          \
   02 MINTING-INFO USAGE DATA TAG MINTING.\n             \
   03 POLICY-SYMBOL USAGE DATA.\n"

let prog ~id ~ws ~stmts =
  Printf.sprintf
    "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. %s.\n       \
     AUTHOR. \"lane59\".\n       DATE-WRITTEN. \"2026-11-04\".\n       \
     SCRIPT-PURPOSE. MINTING.\n       ENVIRONMENT DIVISION.\n       \
     CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       \
     DATA DIVISION.\n       WORKING-STORAGE SECTION.\n%s%s       PROCEDURE \
     DIVISION USING SCRIPT-CONTEXT.\n       MAIN-PARA.\n%s       END CONTRACT \
     %s.\n"
    id ws linkage stmts id

let qty_ws =
  "       01 WS-QTY PIC S9(18) USAGE COMP-5 VALUE 0.\n"

let lookup_using name =
  Printf.sprintf
    "           CALL \"value-of-mint-asset\"\n              USING CURRENT-POLICY-ID %s\n                 RETURNING WS-QTY.\n           IF WS-QTY IS EQUAL TO 0\n              REJECT BECAUSE \"ZERO\"\n           END-IF\n           ACCEPT.\n"
    name

let lookup_using_pair policy name =
  Printf.sprintf
    "           CALL \"value-of-mint-asset\"\n              USING %s %s\n                 RETURNING WS-QTY.\n           IF WS-QTY IS EQUAL TO 0\n              REJECT BECAUSE \"ZERO\"\n           END-IF\n           ACCEPT.\n"
    policy name

(* MOVE LINKAGE-bytes (POLICY-SYMBOL) into a value-less WS BYTE-STRING
   leaf, then use it as the token name. *)
let src_move_name =
  prog ~id:"WSF-MOVE-NAME"
    ~ws:
      ("       01 WS-NAME PIC X(6) USAGE BYTE-STRING.\n" ^ qty_ws)
    ~stmts:("           MOVE POLICY-SYMBOL TO WS-NAME.\n" ^ lookup_using "WS-NAME")

(* MOVE LINKAGE-bytes (POLICY-SYMBOL) into a WS USAGE DATA leaf, then
   use it as the token name. *)
let src_move_data_leaf =
  prog ~id:"WSF-MOVE-DATA"
    ~ws:("       01 WS-D USAGE DATA.\n" ^ qty_ws)
    ~stmts:("           MOVE POLICY-SYMBOL TO WS-D.\n" ^ lookup_using "WS-D")

(* MOVE CURRENT-POLICY-ID plus MOVE POLICY-SYMBOL, then use both. The
   policy/name pair can never match (policy bytes as the name), so the
   source verdict is the ZERO rejection. *)
let src_move_current =
  prog ~id:"WSF-MOVE-CURRENT"
    ~ws:
      ("       01 WS-P PIC X(56) USAGE BYTE-STRING.\n       01 WS-NAME PIC X(6) \
        USAGE BYTE-STRING.\n"
      ^ qty_ws)
    ~stmts:
      ("           MOVE POLICY-SYMBOL TO WS-NAME.\n           MOVE CURRENT-POLICY-ID \
        TO WS-P.\n"
      ^ lookup_using_pair "WS-P" "WS-NAME")

(* MOVE LINKAGE-bytes into a WS leaf used as the POLICY with a
   VALUE-initialised name: the hit context accepts. *)
let src_move_policy =
  prog ~id:"WSF-MOVE-POLICY"
    ~ws:
      ("       01 WS-P2 PIC X(56) USAGE BYTE-STRING.\n       01 WS-NAME PIC X(6) \
        USAGE BYTE-STRING VALUE x\"4d5949454c44\".\n"
      ^ qty_ws)
    ~stmts:
      ("           MOVE POLICY-SYMBOL TO WS-P2.\n" ^ lookup_using_pair "WS-P2" "WS-NAME")

(* Chained MOVE: VALUE-initialised WS-TMP into a value-less WS leaf,
   then use it as the token name. *)
let src_move_chain =
  prog ~id:"WSF-MOVE-CHAIN"
    ~ws:
      ("       01 WS-TMP PIC X(6) USAGE BYTE-STRING VALUE x\"4d5949454c44\".\n       \
        01 WS-NAME PIC X(6) USAGE BYTE-STRING.\n"
      ^ qty_ws)
    ~stmts:
      ("           MOVE WS-TMP TO WS-NAME.\n" ^ lookup_using "WS-NAME")

(* MOVE the CURRENT-POLICY-ID Data into a WS leaf, then use it as the
   policy with a VALUE-initialised name. *)
let src_move_current_policy =
  prog ~id:"WSF-MOVE-CURPOL"
    ~ws:
      ("       01 WS-P PIC X(56) USAGE BYTE-STRING.\n       01 WS-NAME PIC X(6) \
        USAGE BYTE-STRING VALUE x\"4d5949454c44\".\n"
      ^ qty_ws)
    ~stmts:
      ("           MOVE CURRENT-POLICY-ID TO WS-P.\n"
      ^ lookup_using_pair "WS-P" "WS-NAME")

(* MOVE LINKAGE-int (the integer redeemer) into a WS COMP-5 scalar,
   then compare against literals. *)
let src_move_int =
  prog ~id:"WSF-MOVE-INT"
    ~ws:"       01 WS-INT PIC S9(18) USAGE COMP-5 VALUE 0.\n"
    ~stmts:
      "           MOVE REDEEMER TO WS-INT.\n           IF WS-INT IS EQUAL TO 7\n              \
       ACCEPT\n           ELSE\n              REJECT BECAUSE \"NOT-SEVEN\"\n           END-IF.\n"

(* Mixed comparison: the same LINKAGE int MOVED into a native scalar
   and into a USAGE DATA leaf, then compared. Both exes take the same
   path (a machine fault today); the cell pins no divergence. *)
let src_mixed_int_data =
  prog ~id:"WSF-MIXED"
    ~ws:
      "       01 WS-INT PIC S9(18) USAGE COMP-5 VALUE 0.\n       01 WS-D2 USAGE \
       DATA.\n"
    ~stmts:
      "           MOVE REDEEMER TO WS-INT.\n           MOVE REDEEMER TO WS-D2.\n           \
       IF WS-INT IS EQUAL TO WS-D2\n              ACCEPT\n           ELSE\n              \
       REJECT BECAUSE \"MISMATCH\"\n           END-IF.\n"

(* Table element MOVE into a WS scalar, then compare. *)
let src_table_move =
  prog ~id:"WSF-TABLE-MOVE"
    ~ws:
      "       01 WS-INT-ARR PIC S9(4) USAGE COMP-5 OCCURS 3 TIMES VALUE 41.\n       \
       01 WS-INT PIC S9(18) USAGE COMP-5 VALUE 0.\n"
    ~stmts:
      "           MOVE WS-INT-ARR(1) TO WS-INT.\n           IF WS-INT IS EQUAL TO 41\n              \
       ACCEPT\n           ELSE\n              REJECT BECAUSE \"NOT-41\"\n           END-IF.\n"

(* Direct table-element use in a comparison. *)
let src_table_direct =
  prog ~id:"WSF-TABLE-DIRECT"
    ~ws:"       01 WS-INT-ARR PIC S9(4) USAGE COMP-5 OCCURS 3 TIMES VALUE 41.\n"
    ~stmts:
      "           IF WS-INT-ARR(1) IS EQUAL TO 41\n              ACCEPT\n           ELSE\n              \
       REJECT BECAUSE \"NOT-41\"\n           END-IF.\n"

(* MOVE of a Data-returning builtin FUNCTION result into a WS leaf,
   then return it: the moved Data passes through on both exes. *)
let src_move_idata =
  prog ~id:"WSF-MOVE-IDATA"
    ~ws:"       01 WS-X USAGE DATA.\n"
    ~stmts:
      "           MOVE FUNCTION I-DATA(999) TO WS-X.\n           GOBACK RETURNING WS-X.\n"

(* The MOVE-name flow under PERFORM: the paragraph boundary must not
   change the representation. *)
let src_move_name_perform =
  prog ~id:"WSF-MOVE-NAME-P"
    ~ws:
      ("       01 WS-NAME PIC X(6) USAGE BYTE-STRING.\n" ^ qty_ws)
    ~stmts:
      ("           PERFORM DO-WORK.\n           REJECT BECAUSE \"FELL-THROUGH\".\n       \
        DO-WORK.\n           MOVE POLICY-SYMBOL TO WS-NAME.\n"
      ^ lookup_using "WS-NAME")

(* CALL-bind inside IF, CALL-arg use after END-IF: the IF body binds
   WS-A (a USAGE DATA leaf with a Data-valued write) to raw Data; the
   later CALL consumes WS-A as Data. WS-A keeps MAIN's declaration
   mark, so no seeding is needed. Redeemer Constr(0,[Constr(0,[I
   9])]): field 0 is Constr(0,[I 9]), whose field 0 is I 9. *)
let src_call_bind_if_use =
  prog ~id:"WSF-CALL-IF-USE"
    ~ws:
      "       01 WS-A USAGE DATA.\n       01 WS-I PIC S9(18) USAGE COMP-5 \
       VALUE 1.\n"
    ~stmts:
      "           IF WS-I IS EQUAL TO 1\n               CALL \
       \"data-constr-field-data\"\n                   USING REDEEMER 0 RETURNING WS-A\n           \
       END-IF.\n           CALL \"data-constr-field-data\"\n               USING WS-A \
       0 RETURNING WS-A.\n           GOBACK RETURNING WS-A.\n"

(* CALL-bind inside a PERFORM VARYING loop, CALL-arg use after the
   loop (the CU-005 BID shape): WS-A has a Data-valued write, so it
   keeps MAIN's declaration mark and the post-loop use passes the raw
   Data value through. *)
let src_call_bind_loop_use =
  prog ~id:"WSF-CALL-LOOP-USE"
    ~ws:
      "       01 WS-A USAGE DATA.\n       01 WS-I PIC S9(18) USAGE COMP-5 \
       VALUE 0.\n       01 WS-N PIC S9(18) USAGE COMP-5 VALUE 1.\n"
    ~stmts:
      "           PERFORM VARYING WS-I FROM 1 BY 1\n               UNTIL WS-I > \
       WS-N\n               CALL \"data-constr-field-data\"\n                   USING \
       REDEEMER 0 RETURNING WS-A\n           END-PERFORM.\n           CALL \
       \"data-constr-field-data\"\n               USING WS-A 0 RETURNING WS-A.\n           \
       GOBACK RETURNING WS-A.\n"

(* Chained Data MOVE: LINKAGE bytes into one USAGE DATA leaf, then
   into a second, then use the second as the policy with a
   VALUE-initialised name. Both leaves have Data-valued writes, so
   both keep MAIN's declaration marks (the fixed-point analysis
   closes the chain whatever the paragraph order). *)
let src_chained_data =
  prog ~id:"WSF-CHAIN-DATA"
    ~ws:
      ("       01 WS-D USAGE DATA.\n       01 WS-D2 USAGE DATA.\n       01 \
        WS-NAME PIC X(6) USAGE BYTE-STRING VALUE x\"4d5949454c44\".\n"
      ^ qty_ws)
    ~stmts:
      ("           MOVE POLICY-SYMBOL TO WS-D.\n           MOVE WS-D TO \
        WS-D2.\n"
      ^ lookup_using_pair "WS-D2" "WS-NAME")

(* The MOVE-int flow under PERFORM. *)
let src_move_int_perform =
  prog ~id:"WSF-MOVE-INT-P"
    ~ws:"       01 WS-INT PIC S9(18) USAGE COMP-5 VALUE 0.\n"
    ~stmts:
      "           PERFORM DO-WORK.\n           REJECT BECAUSE \"FELL-THROUGH\".\n       \
       DO-WORK.\n           MOVE REDEEMER TO WS-INT.\n           IF WS-INT IS EQUAL TO 7\n              \
       ACCEPT\n           ELSE\n              REJECT BECAUSE \"NOT-SEVEN\"\n           END-IF.\n"

(* Lane 59 r5 (review r2 findings 1-4): write forms the r3 collector
   missed must keep MAIN's mark, so HEAD matches MAIN exactly. Each
   cell mirrors a reviewer probe: COMPUTE into a VALUE DATA leaf
   (primary and additional targets), SET from a bare LINKAGE leaf,
   polymorphic CALL results, and the PERFORM VARYING initial write. *)
let src_r5_compute_function =
  prog ~id:"WSR5-COMPUTE-FN"
    ~ws:"       01 WS-X PIC S9(18) USAGE DATA VALUE 7.\n"
    ~stmts:
      ("           COMPUTE WS-X = FUNCTION I-DATA(7).\n"
      ^ "           IF FUNCTION EQ-DATA(WS-X, 7)\n"
      ^ "               ACCEPT\n"
      ^ "           ELSE\n"
      ^ "              REJECT BECAUSE \"WRONG-VALUE\"\n"
      ^ "           END-IF.")

let src_r5_compute_multi =
  prog ~id:"WSR5-COMPUTE-MULTI"
    ~ws:
      "       01 WS-X PIC S9(18) USAGE DATA VALUE 7.\n       01 WS-Y USAGE DATA.\n"
    ~stmts:
      ("           COMPUTE WS-Y WS-X = FUNCTION I-DATA(7).\n"
      ^ "           IF FUNCTION EQ-DATA(WS-X, 7)\n"
      ^ "               ACCEPT\n"
      ^ "           ELSE\n"
      ^ "              REJECT BECAUSE \"WRONG-VALUE\"\n"
      ^ "           END-IF.")

let src_r5_set_linkage =
  prog ~id:"WSR5-SET-LINKAGE"
    ~ws:"       01 WS-X PIC S9(18) USAGE DATA VALUE 7.\n"
    ~stmts:
      ("           SET WS-X TO REDEEMER.\n"
      ^ "           IF FUNCTION EQ-DATA(WS-X, REDEEMER)\n"
      ^ "               ACCEPT\n"
      ^ "           ELSE\n"
      ^ "              REJECT BECAUSE \"WRONG-VALUE\"\n"
      ^ "           END-IF.")

let src_r5_set_linkage_raw =
  prog ~id:"WSR5-SET-LINKAGE-RAW"
    ~ws:"       01 WS-X PIC S9(18) USAGE DATA.\n"
    ~stmts:
      ("           SET WS-X TO POLICY-SYMBOL.\n"
      ^ "           IF FUNCTION EQ-DATA(WS-X, CURRENT-POLICY-ID)\n"
      ^ "               ACCEPT\n"
      ^ "           ELSE\n"
      ^ "              REJECT BECAUSE \"WRONG-VALUE\"\n"
      ^ "           END-IF.")

let src_r5_call_choose_unit =
  prog ~id:"WSR5-CALL-CHOOSE-UNIT"
    ~ws:"       01 WS-X PIC 9 USAGE DATA.\n"
    ~stmts:
      ("           CALL \"choose-unit\" USING FUNCTION I-DATA(7) RETURNING WS-X.\n"
      ^ "           IF FUNCTION EQ-DATA(WS-X, 7)\n"
      ^ "               ACCEPT\n"
      ^ "           ELSE\n"
      ^ "              REJECT BECAUSE \"WRONG-VALUE\"\n"
      ^ "           END-IF.")

let src_r5_call_choose_data =
  prog ~id:"WSR5-CALL-CHOOSE-DATA"
    ~ws:"       01 WS-X PIC 9 USAGE DATA.\n"
    ~stmts:
      ("           CALL \"choose-data\" USING MINTING-INFO FUNCTION I-DATA(7) FUNCTION I-DATA(7) "
      ^ "FUNCTION I-DATA(7) FUNCTION I-DATA(7) FUNCTION I-DATA(7) FUNCTION I-DATA(7) RETURNING WS-X.\n"
      ^ "           IF FUNCTION EQ-DATA(WS-X, 7)\n"
      ^ "               ACCEPT\n"
      ^ "           ELSE\n"
      ^ "              REJECT BECAUSE \"WRONG-VALUE\"\n"
      ^ "           END-IF.")

let src_r5_varying_from_data =
  prog ~id:"WSR5-VARYING-FROM-DATA"
    ~ws:"       01 WS-X PIC 9 USAGE DATA.\n"
    ~stmts:
      ("           PERFORM VARYING WS-X FROM FUNCTION I-DATA(7)\n"
      ^ "             BY 1 UNTIL 1 IS EQUAL TO 1\n"
      ^ "               CONTINUE\n"
      ^ "           END-PERFORM.\n"
      ^ "           IF FUNCTION EQ-DATA(WS-X, 7)\n"
      ^ "               ACCEPT\n"
      ^ "           ELSE\n"
      ^ "              REJECT BECAUSE \"WRONG-VALUE\"\n"
      ^ "           END-IF.")

(* Lane 59 r5 (review r2 finding 5): implicit assignment targets enter
   the walk, so no declaration-count cap can reject a program the
   reference compiler accepts. 500 chained implicit bindings, defined
   in reverse order, return Data 7 on both exes. *)
let src_r5_chain_implicit =
  let n = 500 in
  let body = Buffer.create 32768 in
  for i = 0 to n do
    Buffer.add_string body (Printf.sprintf "           PERFORM SET-X%d.\n" i)
  done;
  Buffer.add_string body "           GOBACK RETURNING WS-X500.\n";
  for i = n downto 0 do
    Buffer.add_string body (Printf.sprintf "       SET-X%d.\n" i);
    if i = 0 then
      Buffer.add_string body "           MOVE FUNCTION I-DATA(7) TO WS-X0.\n"
    else
      Buffer.add_string body
        (Printf.sprintf "           MOVE WS-X%d TO WS-X%d.\n" (i - 1) i)
  done;
  prog ~id:"WSR5-CHAIN-IMPLICIT" ~ws:"" ~stmts:(Buffer.contents body)

(* Lane 59 r6 (controller ruling G1, review r3 finding 1): SELECT
   REFERENCE-INPUT shadows a candidate WS leaf with Data. FEED carries
   a VALUE and its only procedure occurrence is a whitelisted
   FUNCTION read, but the preamble walker binds FEED to the inline
   datum — at runtime FEED holds Data, so HEAD must keep MAIN's
   declaration mark. Mirrors the reviewer's select-reference-shadow
   probe verbatim (reference input at the cd*28 script credential,
   inline datum I 7); both redeemers accept on both exes. *)
let ref_hash = String.concat "" (List.init 28 (fun _ -> "cd"))

let prog_ref_feed ~id ~ws ~stmts =
  Printf.sprintf
    "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. %s.\n       \
     AUTHOR. \"lane59\".\n       DATE-WRITTEN. \"2026-11-04\".\n       \
     SCRIPT-PURPOSE. MINTING.\n       ENVIRONMENT DIVISION.\n       \
     CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       \
     ON-CHAIN-IO SECTION.\n       REFERENCE-INPUT-CONTROL.\n           \
     SELECT FEED ASSIGN TO REFERENCE-INPUT\n               AT SCRIPT-HASH \"%s\".\n       \
     DATA DIVISION.\n       WORKING-STORAGE SECTION.\n%s%s       PROCEDURE \
     DIVISION USING SCRIPT-CONTEXT.\n       MAIN-PARA.\n%s       END CONTRACT \
     %s.\n"
    id ref_hash ws linkage stmts id

let src_r6_ref_shadow =
  prog_ref_feed ~id:"WSR6-REF-SHADOW"
    ~ws:"       01 FEED PIC 9 USAGE DATA VALUE 7.\n"
    ~stmts:
      "           IF FUNCTION EQ-DATA(FEED, 7)\n               ACCEPT\n           \
       ELSE\n              REJECT BECAUSE \"WRONG-VALUE\"\n           END-IF.\n"

(* Lane 80 r2 (review r1 B1): a write through one spelling and a
   read through another bind distinct emitted variables, so the
   write's reaching fact must not answer the read. Each source
   below writes through [n]/[N] and reads through the other
   spelling; both exes must take MAIN's declaration decision. *)
let src_case_fn_mixed =
  prog ~id:"WSF-CASE-FN-MIXED"
    ~ws:"       01 N PIC 9 VALUE 7.\n"
    ~stmts:
      "           MOVE FUNCTION I-DATA(42) TO n.\n           GOBACK RETURNING FUNCTION LIST-DATA(N).\n"

let src_case_fn_rev =
  prog ~id:"WSF-CASE-FN-REV"
    ~ws:"       01 n PIC 9 VALUE 7.\n"
    ~stmts:
      "           MOVE FUNCTION I-DATA(42) TO N.\n           GOBACK RETURNING FUNCTION LIST-DATA(n).\n"

let src_case_call_mixed =
  prog ~id:"WSF-CASE-CALL-MIXED"
    ~ws:"       01 N PIC 9 VALUE 7.\n       01 K PIC 9 VALUE 0.\n"
    ~stmts:
      "           MOVE FUNCTION I-DATA(42) TO n.\n           CALL \"data-equals\" USING N N RETURNING K.\n           GOBACK RETURNING K.\n"

let src_case_group_mixed =
  prog ~id:"WSF-CASE-GROUP-MIXED"
    ~ws:"       01 N PIC 9 VALUE 7.\n       01 GRP.\n          05 A PIC 9 VALUE 1.\n"
    ~stmts:
      "           MOVE FUNCTION I-DATA(42) TO n.\n           MOVE N TO GRP.\n           GOBACK RETURNING A.\n"

let src_case_dtbl_mixed =
  prog ~id:"WSF-CASE-DTBL-MIXED"
    ~ws:"       01 N PIC 9 VALUE 7.\n       01 ARR USAGE DATA OCCURS 3 TIMES.\n"
    ~stmts:
      "           MOVE FUNCTION I-DATA(42) TO n.\n           MOVE N TO ARR(1).\n           GOBACK RETURNING ARR(1).\n"

let src_case_direct_mixed =
  prog ~id:"WSF-CASE-DIRECT-MIXED"
    ~ws:"       01 N PIC 9 VALUE 7.\n"
    ~stmts:
      "           MOVE FUNCTION I-DATA(42) TO n.\n           GOBACK RETURNING N.\n"

(* Lane 80 r3 (review r2 B1): a differently cased SELECT must not
   steal the representation of a native WORKING-STORAGE read. SELECT
   [n] installs the [n] TLet (raw Data); a read of [N] emits a
   reference to the distinct WS [N] TLet holding the VALUE
   initializer, so the reaching fact is the cell's Int — never the
   SELECT binder's Data. Each pair below reads through one spelling
   while the SELECT binds the other; both exes must take the native
   decision (the same values the two baselines produce). The
   same-spelling row keeps the SELECT binder fact (the read binds
   the SELECT TLet holding the script hash as Data). Mirrors the
   reviewer's select-mixed/select-reverse/select-same and the four
   select-consumer routes verbatim. *)
let sel_hash = "abcdefabcdefabcdefabcdefabcdefabcdefabcdefabcdefabcdef12"

let prog_select ~id ~select_name ~ws ~stmts =
  Printf.sprintf
    "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. %s.\n       \
     SCRIPT-PURPOSE. SPENDING.\n       ENVIRONMENT DIVISION.\n       \
     CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       \
     ON-CHAIN-IO SECTION.\n       REFERENCE-SCRIPT-CONTROL.\n           \
     SELECT %s ASSIGN TO SCRIPT-HASH \"%s\".\n       \
     DATA DIVISION.\n       WORKING-STORAGE SECTION.\n%s       PROCEDURE \
     DIVISION.\n       MAIN-LOGIC.\n%s       END CONTRACT \
     %s.\n"
    id select_name sel_hash ws stmts id

let spend_txinfo =
  "Constr 0 [List [], List [], List [], I 0, Map [], List [], Map [], \
   Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 \
   [], Constr 1 []]], List [], Map [], Map [], Constr 0 [B #00], Map \
   [], List [], Constr 1 [], I 0]"

(* Spending context for programs that never read LINKAGE: the
   INPUT-DATA shape the preamble walk expects, value unused. *)
let spend_datum =
  Printf.sprintf
    "(con data (Constr 0 [%s, Constr 0 [], Constr 1 [Constr 0 [B #00, I \
     0], Constr 0 [Constr 0 [Constr 0 [I 0]]]]]))"
    spend_txinfo

let sel_ws_n = "       01 N PIC 9 VALUE 7.\n"
let sel_ws_lower_n = "       01 n PIC 9 VALUE 7.\n"

(* The reverse direction flips only the SELECT/read pair (N/n), exactly
   like the review probes; the auxiliaries keep their spelling. *)
let sel_ws_consumer_fwd =
  "       01 N PIC 9 VALUE 7.\n       01 K PIC 9 VALUE 0.\n       \
   01 ARR USAGE DATA OCCURS 2 TIMES.\n       01 GRP.\n          05 A PIC 9 VALUE 1.\n"

let sel_ws_consumer_rev =
  "       01 n PIC 9 VALUE 7.\n       01 K PIC 9 VALUE 0.\n       \
   01 ARR USAGE DATA OCCURS 2 TIMES.\n       01 GRP.\n          05 A PIC 9 VALUE 1.\n"

let src_sel_fn_mixed =
  prog_select ~id:"WSF-SEL-FN-MIXED" ~select_name:"n" ~ws:sel_ws_n
    ~stmts:"           GOBACK RETURNING FUNCTION LIST-DATA(N).\n"

let src_sel_fn_rev =
  prog_select ~id:"WSF-SEL-FN-REV" ~select_name:"N" ~ws:sel_ws_lower_n
    ~stmts:"           GOBACK RETURNING FUNCTION LIST-DATA(n).\n"

let src_sel_fn_same =
  prog_select ~id:"WSF-SEL-FN-SAME" ~select_name:"N" ~ws:sel_ws_n
    ~stmts:"           GOBACK RETURNING FUNCTION LIST-DATA(N).\n"

let src_sel_call_fwd =
  prog_select ~id:"WSF-SEL-CALL-FWD" ~select_name:"n"
    ~ws:sel_ws_consumer_fwd
    ~stmts:
      "           CALL \"data-equals\" USING N N RETURNING K.\n           GOBACK RETURNING K.\n"

let src_sel_call_rev =
  prog_select ~id:"WSF-SEL-CALL-REV" ~select_name:"N"
    ~ws:sel_ws_consumer_rev
    ~stmts:
      "           CALL \"data-equals\" USING n n RETURNING K.\n           GOBACK RETURNING K.\n"

let src_sel_store_fwd =
  prog_select ~id:"WSF-SEL-STORE-FWD" ~select_name:"n"
    ~ws:sel_ws_consumer_fwd
    ~stmts:"           MOVE N TO ARR(1).\n           GOBACK RETURNING ARR(1).\n"

let src_sel_store_rev =
  prog_select ~id:"WSF-SEL-STORE-REV" ~select_name:"N"
    ~ws:sel_ws_consumer_rev
    ~stmts:"           MOVE n TO ARR(1).\n           GOBACK RETURNING ARR(1).\n"

let src_sel_group_fwd =
  prog_select ~id:"WSF-SEL-GROUP-FWD" ~select_name:"n"
    ~ws:sel_ws_consumer_fwd
    ~stmts:"           MOVE N TO GRP.\n           GOBACK RETURNING A.\n"

let src_sel_group_rev =
  prog_select ~id:"WSF-SEL-GROUP-REV" ~select_name:"N"
    ~ws:sel_ws_consumer_rev
    ~stmts:"           MOVE n TO GRP.\n           GOBACK RETURNING A.\n"

let src_sel_direct_fwd =
  prog_select ~id:"WSF-SEL-DIRECT-FWD" ~select_name:"n" ~ws:sel_ws_n
    ~stmts:"           GOBACK RETURNING N.\n"

let src_sel_direct_rev =
  prog_select ~id:"WSF-SEL-DIRECT-REV" ~select_name:"N" ~ws:sel_ws_lower_n
    ~stmts:"           GOBACK RETURNING n.\n"

let ref_txin =
  "Constr 0 [Constr 0 [B \
   #0000000000000000000000000000000000000000000000000000000000000000, I 0], \
   Constr 0 [Constr 0 [Constr 1 [B \
   #cdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcd], Constr 1 \
   []], Map [(B #, Map [(B #, I 5000000)])], Constr 2 [I 7], Constr 1 []]]"

let datum_ref n =
  Printf.sprintf
    "(con data (Constr 0 [Constr 0 [List [], List [%s], List [], I 200000, \
     Map [(B #aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa, Map \
     [(B #4d5949454c44, I 5)])], List [], Map [], Constr 0 [Constr 0 \
     [Constr 0 [], Constr 0 []], Constr 0 [Constr 2 [], Constr 0 []]], List \
     [], Map [], Map [], B \
     #0000000000000000000000000000000000000000000000000000000000000000, Map \
     [], List [], Constr 1 [], Constr 1 []], I %d, Constr 0 [B \
     #aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa]]))"
    ref_txin n

let replace_all s ~sub ~rep =
  let ls = String.length s and lsub = String.length sub in
  if lsub = 0 then s
  else (
    let buf = Buffer.create (String.length s) in
    let rec go i =
      if i + lsub > ls then Buffer.add_substring buf s i (ls - i)
      else if String.sub s i lsub = sub then (
        Buffer.add_string buf rep;
        go (i + lsub))
      else (
        Buffer.add_char buf s.[i];
        go (i + 1))
    in
    go 0;
    Buffer.contents buf)

let first_line s =
  match String.split_on_char '\n' s with h :: _ -> String.trim h | [] -> ""

let compile_path exe path level =
  let out = path ^ ".uplc" in
  let cmd =
    Printf.sprintf "%s compile %s -o %s%s" (Filename.quote exe)
      (Filename.quote path) (Filename.quote out)
      (match level with `O1 -> " -O 1" | `Default -> "")
  in
  let ic = Unix.open_process_in (cmd ^ " 2>&1") in
  let buf = Buffer.create 256 in
  (try
     while true do
       Buffer.add_string buf (input_line ic);
       Buffer.add_char buf '\n'
     done
   with End_of_file -> ());
  let status = Unix.close_process_in ic in
  let rc = match status with Unix.WEXITED n -> n | _ -> 127 in
  let uplc =
    if rc = 0 then (
      let ic = open_in_bin out in
      Fun.protect
        ~finally:(fun () -> close_in_noerr ic)
        (fun () ->
          let n = in_channel_length ic in
          let b = Bytes.create n in
          really_input ic b 0 n;
          Some (Bytes.to_string b)))
    else None
  in
  (try Sys.remove out with Sys_error _ -> ());
  (rc, Buffer.contents buf, uplc)

let eval_uplc uplc_text datum =
  let uplc_path = Filename.temp_file "wsflow_eval_" ".uplc" in
  Fun.protect
    ~finally:(fun () -> (try Sys.remove uplc_path with Sys_error _ -> ()))
    (fun () ->
      let oc = open_out_bin uplc_path in
      Fun.protect
        ~finally:(fun () -> close_out_noerr oc)
        (fun () -> output_string oc uplc_text);
      let cmd =
        Printf.sprintf "pluc --timeout 60 %s --arg '%s' 2>&1"
          (Filename.quote uplc_path) datum
      in
      let ic = Unix.open_process_in cmd in
      let buf = Buffer.create 256 in
      (try
         while true do
           Buffer.add_string buf (input_line ic);
           Buffer.add_char buf '\n'
         done
       with End_of_file -> ());
      let status = Unix.close_process_in ic in
      let rc = match status with Unix.WEXITED n -> n | _ -> 127 in
      (rc, Buffer.contents buf))

let run_exe exe ~label source level datum =
  let path = Filename.temp_file ("wsflow_" ^ label) ".cabol" in
  Fun.protect
    ~finally:(fun () -> (try Sys.remove path with Sys_error _ -> ()))
    (fun () ->
      let oc = open_out_bin path in
      Fun.protect
        ~finally:(fun () -> close_out_noerr oc)
        (fun () -> output_string oc source);
      let rc, out, uplc = compile_path exe path level in
      let norm = replace_all (first_line out) ~sub:path ~rep:"SRC" in
      match (rc, uplc) with
      | 0, Some u -> (
          let erc, eout = eval_uplc u datum in
          match (erc, first_line eout) with
          | 0, "" -> `Eval "<empty stdout>"
          | _, line -> `Eval line)
      | _ -> `Refuse norm)

let levels = [ (`Default, "default"); (`O1, "o1") ]

let starts_with s ~prefix =
  String.length s >= String.length prefix
  && String.sub s 0 (String.length prefix) = prefix

let contains s ~sub =
  let ls = String.length s and lsub = String.length sub in
  if lsub = 0 then true
  else (
    let rec go i =
      if i + lsub > ls then false
      else if String.sub s i lsub = sub then true
      else go (i + 1)
    in
    go 0)

type outcome =
  | Value of string
  | EvalReject
  | Fault of string
  | Refuse of string
      (** Lane 69 r16: the exact located refusal the HEAD exe must emit
          (first compiler-output line with the temp path normalised to
          SRC). Pinned only where the refused token is a REFERENCE
          whose spelling differs from its declaration only in case
          (user decision 2026-11-11, CBL-84); MAIN keeps compiling. *)

let check_outcome tag (desc, result) =
  match (desc, result) with
  | Value prefix, `Eval line ->
      assert_bool
        (Printf.sprintf "%s: value %S lacks prefix %S" tag line prefix)
        (starts_with line ~prefix)
  | Value prefix, `Refuse line ->
      assert_failure
        (Printf.sprintf "%s: refused (%s), want value prefix %S" tag line
           prefix)
  | EvalReject, `Eval line ->
      assert_bool
        (Printf.sprintf "%s: eval %S is not a rejection" tag line)
        (contains line ~sub:"Encountered error term")
  | EvalReject, `Refuse line ->
      assert_failure
        (Printf.sprintf "%s: refused at compile (%s), want eval rejection"
           tag line)
  | Fault sub, `Eval line ->
      assert_bool
        (Printf.sprintf "%s: eval %S lacks fault %S" tag line sub)
        (contains line ~sub)
  | Fault sub, `Refuse line ->
      assert_failure
        (Printf.sprintf "%s: refused at compile (%s), want eval fault %S" tag
           line sub)
  | Refuse sub, `Refuse line ->
      assert_bool
        (Printf.sprintf "%s: refusal %S lacks %S" tag line sub)
        (contains line ~sub)
  | Refuse sub, `Eval line ->
      assert_failure
        (Printf.sprintf "%s: compiled with value %S, want refusal %S" tag
           line sub)

let check_cell name ~source ~datum ~head ~main _ =
  require_pluc ();
  let _head = require_head () in
  List.iter
    (fun (level, lname) ->
      let tag = name ^ "-" ^ lname in
      let h = run_exe _head ~label:(name ^ "-h") source level datum in
      check_outcome ("HEAD " ^ tag) (head, h);
      let m = run_exe main_exe ~label:(name ^ "-m") source level datum in
      check_outcome ("MAIN " ^ tag) (main, m))
    levels

let accept_unit = Value "(program 1.1.0 (con unit"
let datum_nested = ctx (mint_val policy myield 5) "Constr 0 [Constr 0 [I 9]]"
let data_9 = Value "(program 1.1.0 (con data (I 9)"
let data_999 = Value "(program 1.1.0 (con data (I 999)"
let data_7 = Value "(program 1.1.0 (con data (I 7)"
let data_fault = Fault "Type mismatch: Expected data constant"
let int_fault = Fault "Type mismatch: Expected integer constant"

let suite =
  "ws-databind-flows"
  >::: [
         (* MOVE LINKAGE-bytes into a value-less WS leaf, then use it:
            both reject via the ZERO error term (the moved policy bytes
            never match the token name). *)
         "move-name-hit" >:: check_cell "move-name-hit" ~source:src_move_name
           ~datum:datum_hit ~head:EvalReject ~main:EvalReject;
         "move-name-miss" >:: check_cell "move-name-miss" ~source:src_move_name
           ~datum:datum_miss_name ~head:EvalReject ~main:EvalReject;
         (* MOVE into a USAGE DATA leaf: same verdicts. *)
         "move-data-hit" >:: check_cell "move-data-hit" ~source:src_move_data_leaf
           ~datum:datum_hit ~head:EvalReject ~main:EvalReject;
         "move-data-miss" >:: check_cell "move-data-miss" ~source:src_move_data_leaf
           ~datum:datum_miss_name ~head:EvalReject ~main:EvalReject;
         (* MOVE CURRENT-POLICY-ID plus MOVE POLICY-SYMBOL: same. *)
         "move-current-hit" >:: check_cell "move-current-hit"
           ~source:src_move_current ~datum:datum_hit ~head:EvalReject
           ~main:EvalReject;
         "move-current-miss" >:: check_cell "move-current-miss"
           ~source:src_move_current ~datum:datum_miss_name ~head:EvalReject
           ~main:EvalReject;
         (* MOVE LINKAGE-bytes into the POLICY position with a VALUE
            name: the hit context accepts. HEAD accepts; MAIN faults
            (the VALUE-initialised name reaches equalsData raw). *)
         "move-policy-hit" >:: check_cell "move-policy-hit"
           ~source:src_move_policy ~datum:datum_hit ~head:accept_unit
           ~main:data_fault;
         "move-policy-miss" >:: check_cell "move-policy-miss"
           ~source:src_move_policy ~datum:datum_miss_name ~head:EvalReject
           ~main:data_fault;
         (* Lane 80: chained MOVE of a VALUE-initialised leaf into
            a valueless leaf. The reaching representation at the CALL
            USING read is proven (`MOVE WS-TMP TO WS-NAME` stores
            bytes), so the lift wraps with `bData` instead of passing
            the native value raw: hit accepts (the moved MYIELD name
            matches) and miss rejects cleanly by the ZERO error term,
            as the round-2 cells pinned. MAIN (859baa83d) still
            faults with the Data-type mismatch on both rows. Was a
            RECORDED GAP (lane 59 r6, ruling G3); fixed by the
            flow-sensitive record (lane 76) read at operand lifts
            (lane 80). *)
         "move-chain-hit" >:: check_cell "move-chain-hit" ~source:src_move_chain
           ~datum:datum_hit ~head:accept_unit ~main:data_fault;
         "move-chain-miss" >:: check_cell "move-chain-miss"
           ~source:src_move_chain ~datum:datum_miss_name ~head:EvalReject
           ~main:data_fault;
         (* MOVE CURRENT-POLICY-ID into the POLICY position: hit accepts
            on HEAD (the moved Data passes through); MAIN faults on the
            VALUE name in both rows. *)
         "move-curpol-hit" >:: check_cell "move-curpol-hit"
           ~source:src_move_current_policy ~datum:datum_hit ~head:accept_unit
           ~main:data_fault;
         "move-curpol-miss" >:: check_cell "move-curpol-miss"
           ~source:src_move_current_policy ~datum:datum_miss_name
           ~head:EvalReject ~main:data_fault;
         (* MOVE LINKAGE-int into a WS scalar, then compare: identical
            verdicts on both exes. *)
         "move-int-hit" >:: check_cell "move-int-hit" ~source:src_move_int
           ~datum:datum_hit7 ~head:accept_unit ~main:accept_unit;
         "move-int-miss" >:: check_cell "move-int-miss" ~source:src_move_int
           ~datum:datum_hit8 ~head:EvalReject ~main:EvalReject;
         (* Mixed int-vs-Data comparison: both exes take the same
            machine-fault path (no divergence). *)
         "mixed-int-data" >:: check_cell "mixed-int-data"
           ~source:src_mixed_int_data ~datum:datum_hit7 ~head:int_fault
           ~main:int_fault;
         (* MOVE of a Data-returning builtin FUNCTION result: identical
            Data values on both exes. *)
         "move-idata" >:: check_cell "move-idata" ~source:src_move_idata
           ~datum:datum_hit ~head:data_999 ~main:data_999;
         (* Table element MOVE, then compare: identical accepts. *)
         "table-move" >:: check_cell "table-move" ~source:src_table_move
           ~datum:datum_hit ~head:accept_unit ~main:accept_unit;
         (* Direct table-element comparison: identical accepts. *)
         "table-direct" >:: check_cell "table-direct" ~source:src_table_direct
           ~datum:datum_hit ~head:accept_unit ~main:accept_unit;
         (* PERFORM variants observe the same verdicts. *)
         "move-name-perform-hit" >:: check_cell "move-name-perform-hit"
           ~source:src_move_name_perform ~datum:datum_hit ~head:EvalReject
           ~main:EvalReject;
         "move-name-perform-miss" >:: check_cell "move-name-perform-miss"
           ~source:src_move_name_perform ~datum:datum_miss_name ~head:EvalReject
           ~main:EvalReject;
         "move-int-perform-hit" >:: check_cell "move-int-perform-hit"
           ~source:src_move_int_perform ~datum:datum_hit7 ~head:accept_unit
           ~main:accept_unit;
         "move-int-perform-miss" >:: check_cell "move-int-perform-miss"
           ~source:src_move_int_perform ~datum:datum_hit8 ~head:EvalReject
           ~main:EvalReject;
         (* CALL-bind in IF + CALL-arg use: chained constr reads give
            I 9 on both exes. *)
         "call-if-use" >:: check_cell "call-if-use" ~source:src_call_bind_if_use
           ~datum:datum_nested ~head:data_9 ~main:data_9;
         (* CALL-bind in loop + CALL-arg use (CU-005 BID shape): I 9 on
            both exes. *)
         "call-loop-use" >:: check_cell "call-loop-use"
           ~source:src_call_bind_loop_use ~datum:datum_nested ~head:data_9
           ~main:data_9;
         (* Chained Data MOVE into the policy position: hit accepts on
            both exes; miss rejects on both. *)
         "chain-data-hit" >:: check_cell "chain-data-hit"
           ~source:src_chained_data ~datum:datum_hit ~head:accept_unit
           ~main:data_fault;
         "chain-data-miss" >:: check_cell "chain-data-miss"
           ~source:src_chained_data ~datum:datum_miss_name ~head:EvalReject
           ~main:data_fault;
         (* Lane 59 r5: the r2-finding write forms keep MAIN's mark, so
            HEAD and MAIN accept identically. *)
         "r5-compute-function" >:: check_cell "r5-compute-function"
           ~source:src_r5_compute_function ~datum:datum_hit ~head:accept_unit
           ~main:accept_unit;
         "r5-compute-multi" >:: check_cell "r5-compute-multi"
           ~source:src_r5_compute_multi ~datum:datum_hit ~head:accept_unit
           ~main:accept_unit;
         "r5-set-linkage" >:: check_cell "r5-set-linkage"
           ~source:src_r5_set_linkage ~datum:datum_hit ~head:accept_unit
           ~main:accept_unit;
         "r5-set-linkage-raw" >:: check_cell "r5-set-linkage-raw"
           ~source:src_r5_set_linkage_raw ~datum:datum_hit ~head:accept_unit
           ~main:accept_unit;
         "r5-call-choose-unit" >:: check_cell "r5-call-choose-unit"
           ~source:src_r5_call_choose_unit ~datum:datum_hit ~head:accept_unit
           ~main:accept_unit;
         "r5-call-choose-data" >:: check_cell "r5-call-choose-data"
           ~source:src_r5_call_choose_data ~datum:datum_hit ~head:accept_unit
           ~main:accept_unit;
         "r5-varying-from-data" >:: check_cell "r5-varying-from-data"
           ~source:src_r5_varying_from_data ~datum:datum_hit ~head:accept_unit
           ~main:accept_unit;
         (* Lane 59 r5: the implicit-target chain compiles and returns
            Data 7 on both exes (no declaration-count cap). *)
         "r5-chain-implicit" >:: check_cell "r5-chain-implicit"
           ~source:src_r5_chain_implicit ~datum:datum_hit ~head:data_7
           ~main:data_7;
         (* Lane 69 r16 (user decision 2026-11-11: names are
            case-sensitive): each mixed-case pair below writes through
            one spelling and reads through the other, so the HEAD
            reference (the MOVE target at the pinned span) is a located
            CBL-84 naming the declared spelling, at default and -O1.
            Each refusal below was confirmed to sit on a REFERENCE
            (never on a declaration or binder introduction): the MOVE
            target resolving to the WS declaration of the other
            spelling. MAIN (pre-lane-69) keeps compiling with its
            decision value. *)
         "case-fn-mixed" >:: check_cell "case-fn-mixed"
           ~source:src_case_fn_mixed ~datum:datum_hit
           ~head:
             (Refuse
                "SRC:35:40: error: [CBL-84] n is not declared; did you \
                 mean N (declared at 11:11)? Names are case-sensitive.")
           ~main:(Value "(program 1.1.0 (con data (List [I 7]");
         "case-fn-rev" >:: check_cell "case-fn-rev" ~source:src_case_fn_rev
           ~datum:datum_hit
           ~head:
             (Refuse
                "SRC:35:40: error: [CBL-84] N is not declared; did you \
                 mean n (declared at 11:11)? Names are case-sensitive.")
           ~main:(Value "(program 1.1.0 (con data (List [I 7]");
         "case-call-mixed" >:: check_cell "case-call-mixed"
           ~source:src_case_call_mixed ~datum:datum_hit
           ~head:
             (Refuse
                "SRC:36:40: error: [CBL-84] n is not declared; did you \
                 mean N (declared at 11:11)? Names are case-sensitive.")
           ~main:(Value "(program 1.1.0 (con integer 1)");
         "case-group-mixed" >:: check_cell "case-group-mixed"
           ~source:src_case_group_mixed ~datum:datum_hit
           ~head:
             (Refuse
                "SRC:37:40: error: [CBL-84] n is not declared; did you \
                 mean N (declared at 11:11)? Names are case-sensitive.")
           ~main:(Value "(program 1.1.0 (con integer 1)");
         "case-dtbl-mixed" >:: check_cell "case-dtbl-mixed"
           ~source:src_case_dtbl_mixed ~datum:datum_hit
           ~head:
             (Refuse
                "SRC:36:40: error: [CBL-84] n is not declared; did you \
                 mean N (declared at 11:11)? Names are case-sensitive.")
           ~main:(Value "(program 1.1.0 (con data (I 7)");
         "case-direct-mixed" >:: check_cell "case-direct-mixed"
           ~source:src_case_direct_mixed ~datum:datum_hit
           ~head:
             (Refuse
                "SRC:35:40: error: [CBL-84] n is not declared; did you \
                 mean N (declared at 11:11)? Names are case-sensitive.")
           ~main:(Value "(program 1.1.0 (con integer 7)");
         (* Lane 69 r16 (user decision 2026-11-11: names are
            case-sensitive): each mixed/reverse row below reads through
            one spelling while the SELECT binder in scope carries the
            other, so the HEAD read (FUNCTION argument, CALL operand,
            MOVE source/destination, GOBACK operand at the pinned span)
            is a located CBL-84 naming the SELECT binder's spelling, at
            default and -O1. Each refusal below was confirmed to sit on
            a REFERENCE: the SELECT introduction itself (lane 69 r9
            rule FIX-3, a binding site) is never refused, and no row
            declares the same WS name twice (which would keep CBL-77).
            The same-spelling row still binds the SELECT TLet and is
            unchanged. MAIN (pre-lane-69) keeps compiling with the
            native VALUE. *)
         "sel-fn-mixed" >:: check_cell "sel-fn-mixed"
           ~source:src_sel_fn_mixed ~datum:spend_datum
           ~head:
             (Refuse
                "SRC:15:48: error: [CBL-84] N is not declared; did you \
                 mean n (declared at 4:8)? Names are case-sensitive.")
           ~main:(Value "(program 1.1.0 (con data (List [I 7]");
         "sel-fn-rev" >:: check_cell "sel-fn-rev" ~source:src_sel_fn_rev
           ~datum:spend_datum
           ~head:
             (Refuse
                "SRC:15:48: error: [CBL-84] n is not declared; did you \
                 mean N (declared at 4:8)? Names are case-sensitive.")
           ~main:(Value "(program 1.1.0 (con data (List [I 7]");
         "sel-fn-same" >:: check_cell "sel-fn-same"
           ~source:src_sel_fn_same ~datum:spend_datum
           ~head:
             (Value
                "(program 1.1.0 (con data (List [B \
                 #abcdefabcdefabcdefabcdefabcdefabcdefabcdefabcdefabcdef12]")
           ~main:
             (Value
                "(program 1.1.0 (con data (List [B \
                 #abcdefabcdefabcdefabcdefabcdefabcdefabcdefabcdefabcdef12]");
         "sel-call-fwd" >:: check_cell "sel-call-fwd"
           ~source:src_sel_call_fwd ~datum:spend_datum
           ~head:
             (Refuse
                "SRC:19:37: error: [CBL-84] N is not declared; did you \
                 mean n (declared at 4:8)? Names are case-sensitive.")
           ~main:(Value "(program 1.1.0 (con integer 1)");
         "sel-call-rev" >:: check_cell "sel-call-rev"
           ~source:src_sel_call_rev ~datum:spend_datum
           ~head:
             (Refuse
                "SRC:19:37: error: [CBL-84] n is not declared; did you \
                 mean N (declared at 4:8)? Names are case-sensitive.")
           ~main:(Value "(program 1.1.0 (con integer 1)");
         "sel-store-fwd" >:: check_cell "sel-store-fwd"
           ~source:src_sel_store_fwd ~datum:spend_datum
           ~head:
             (Refuse
                "SRC:19:17: error: [CBL-84] N is not declared; did you \
                 mean n (declared at 4:8)? Names are case-sensitive.")
           ~main:(Value "(program 1.1.0 (con data (I 7)");
         "sel-store-rev" >:: check_cell "sel-store-rev"
           ~source:src_sel_store_rev ~datum:spend_datum
           ~head:
             (Refuse
                "SRC:19:17: error: [CBL-84] n is not declared; did you \
                 mean N (declared at 4:8)? Names are case-sensitive.")
           ~main:(Value "(program 1.1.0 (con data (I 7)");
         "sel-group-fwd" >:: check_cell "sel-group-fwd"
           ~source:src_sel_group_fwd ~datum:spend_datum
           ~head:
             (Refuse
                "SRC:19:17: error: [CBL-84] N is not declared; did you \
                 mean n (declared at 4:8)? Names are case-sensitive.")
           ~main:(Value "(program 1.1.0 (con integer 1)");
         "sel-group-rev" >:: check_cell "sel-group-rev"
           ~source:src_sel_group_rev ~datum:spend_datum
           ~head:
             (Refuse
                "SRC:19:17: error: [CBL-84] n is not declared; did you \
                 mean N (declared at 4:8)? Names are case-sensitive.")
           ~main:(Value "(program 1.1.0 (con integer 1)");
         "sel-direct-fwd" >:: check_cell "sel-direct-fwd"
           ~source:src_sel_direct_fwd ~datum:spend_datum
           ~head:
             (Refuse
                "SRC:15:29: error: [CBL-84] N is not declared; did you \
                 mean n (declared at 4:8)? Names are case-sensitive.")
           ~main:(Value "(program 1.1.0 (con integer 7)");
         "sel-direct-rev" >:: check_cell "sel-direct-rev"
           ~source:src_sel_direct_rev ~datum:spend_datum
           ~head:
             (Refuse
                "SRC:15:29: error: [CBL-84] n is not declared; did you \
                 mean N (declared at 4:8)? Names are case-sensitive.")
           ~main:(Value "(program 1.1.0 (con integer 7)");
         (* Lane 59 r6 (controller ruling G1): the SELECT
            REFERENCE-INPUT shadow. FEED is environment-installed, so
            it keeps MAIN's mark and both exes accept on both
            redeemers (both levels). *)
         "r6-ref-shadow-0" >:: check_cell "r6-ref-shadow-0"
           ~source:src_r6_ref_shadow ~datum:(datum_ref 0) ~head:accept_unit
           ~main:accept_unit;
         "r6-ref-shadow-1" >:: check_cell "r6-ref-shadow-1"
           ~source:src_r6_ref_shadow ~datum:(datum_ref 1) ~head:accept_unit
           ~main:accept_unit;
       ]

let () = run_test_tt_main suite
