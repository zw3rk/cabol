(** Feature tests for CABOL *)

open OUnit2
open Cabol_cps.Cps_ast
module Ast = Cabol_common.Ast
module Uplc_ast = Cabol_uplc.Uplc_ast

let rec count_primop target = function
  | TLocated (_, term) -> count_primop target term
  | Cabol_cps.Cps_ast.TPrimApp (op, args, _) ->
      (if op = target then 1 else 0)
      + List.fold_left (fun acc term -> acc + count_primop target term) 0 args
  | TLet (_, bound, body) -> count_primop target bound + count_primop target body
  | TLetCont (_, _, handler, body) ->
      count_primop target handler + count_primop target body
  | TApp (fn, args) ->
      count_primop target fn
      + List.fold_left (fun acc term -> acc + count_primop target term) 0 args
  | TContApp (_, args) ->
      List.fold_left (fun acc term -> acc + count_primop target term) 0 args
  | TIf (cond, then_term, else_term) ->
      count_primop target cond
      + count_primop target then_term
      + count_primop target else_term
  | TSelect (term, _) -> count_primop target term
  | THalt term -> count_primop target term
  | TConstr (_, fields) ->
      List.fold_left (fun acc t -> acc + count_primop target t) 0 fields
  | TCase (s, branches) ->
      count_primop target s
      + List.fold_left (fun acc t -> acc + count_primop target t) 0 branches
  | TValue _ | TVar _ | TError _ -> 0

let assert_compiles source =
  match Cabol_parser.Parse.parse_string source with
  | Ok ast ->
      let cps = Cir_fixture.lower ast in
      let field_info = Cabol_cps.Field_analysis.collect_field_info ast in
      let _ = Cabol_uplc.Codegen_textual.generate_validator_program_with_field_info
        field_info cps.params cps.body in
      ()
  | Error err ->
      assert_failure (Cabol_parser.Parse.format_error err)

let assert_contains ~msg haystack needle =
  assert_bool msg
    (try
       ignore (Str.search_forward (Str.regexp_string needle) haystack 0);
       true
     with Not_found -> false)

(* CO lane (CBL-33 boundary (a)): `IF <datum> IS [NOT] OMITTED`
   lowering. The probe reads a Maybe-encoded optional datum field's
   Constr tag (Nothing = Constr 1 [] ⇒ omitted). These tests pin the
   CPS shape and the fail-closed refusals; the concrete-case accept /
   reject semantics live in test_call_cps (reference CEK on real V3
   fixtures). *)

(* Locked-fixture-shaped SPENDING LINKAGE: VESTING-DATUM is the S-02A
   purpose payload (the top-level optional), and CLAIM-WINDOW is a
   second optional nested INSIDE the payload — the shape whose probe
   is fully evaluated at runtime. *)
let co_omission_source guard_stmt =
  Printf.sprintf {|
IDENTIFICATION DIVISION.
CONTRACT-ID. CO-OMIT.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
LINKAGE SECTION.
01 SCRIPT-CONTEXT USAGE DATA TAG 0.
   02 TX-INFO USAGE DATA TAG 0.
      03 FILLER USAGE DATA.
   02 REDEEMER USAGE DATA.
   02 SPENDING-INFO USAGE DATA TAG SPENDING.
      03 SPENDING-REF USAGE DATA TAG 0.
         04 TX-ID PIC X(32) USAGE BYTE-STRING.
         04 TX-INDEX USAGE INTEGER.
      03 VESTING-DATUM USAGE DATA TAG 0 OPTIONAL.
         04 BENEFICIARY PIC X(28) USAGE PAYMENT-KEY-HASH.
         04 CLAIM-WINDOW USAGE DATA TAG 0 OPTIONAL.
      03 SIGNATORY PIC X(28) USAGE PAYMENT-KEY-HASH OCCURS DYNAMIC.
      03 BAG USAGE DATA OCCURS 3 TIMES.

PROCEDURE DIVISION USING SCRIPT-CONTEXT.
    CLAIM.
%s
END CONTRACT CO-OMIT.
|} guard_stmt

(* The omission probe's machinery, visible at CPS level on the nested
   field: adding the `IS NOT OMITTED` IF adds the variant-match
   probe splits beyond the preamble's own probes. Structural here;
   the CEK tests prove the semantics on concrete fixtures. *)
(* The probe-count source uses a valid two-field SPENDING-INFO
   (SPENDING-REF + VESTING-DATUM): the shared refusal template above
   declares four ScriptInfo children, which the CIR route's
   datum-piece detection does not treat as a tagged spending info,
   so its probe share collapses to the baseline. The refusal tests
   keep that template; this one needs the evaluated probe. *)
let co_probe_source guard_stmt =
  Printf.sprintf {|
IDENTIFICATION DIVISION.
CONTRACT-ID. CO-OMIT-PROBE.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
LINKAGE SECTION.
01 SCRIPT-CONTEXT USAGE DATA TAG 0.
   02 TX-INFO USAGE DATA TAG 0.
      03 FILLER USAGE DATA.
   02 REDEEMER USAGE DATA.
   02 SPENDING-INFO USAGE DATA TAG SPENDING.
      03 SPENDING-REF USAGE DATA TAG 0.
         04 TX-ID PIC X(32) USAGE BYTE-STRING.
         04 TX-INDEX USAGE INTEGER.
      03 VESTING-DATUM USAGE DATA TAG 0 OPTIONAL.
         04 BENEFICIARY PIC X(28) USAGE PAYMENT-KEY-HASH.
         04 CLAIM-WINDOW USAGE DATA TAG 0 OPTIONAL.

PROCEDURE DIVISION USING SCRIPT-CONTEXT.
    CLAIM.
%s
END CONTRACT CO-OMIT-PROBE.
|} guard_stmt

let co_cps_counts guard_stmt =
  let source = co_probe_source guard_stmt in
  match Cabol_parser.Parse.parse_string source with
  | Error err -> assert_failure (Cabol_parser.Parse.format_error err)
  | Ok ast ->
      let cps = Cir_fixture.lower ast in
      (count_primop PUnConstrData cps.body, count_primop PFstPair cps.body)

let test_co_omitted_probe_lowers_constr_tag_check _ =
  let probe_if =
    {|
        IF CLAIM-WINDOW IS NOT OMITTED
            ACCEPT
        ELSE
            REJECT BECAUSE "CLAIM WINDOW OMITTED"
        END-IF.
|}
  in
  let with_probe = co_cps_counts probe_if in
  let without_probe = co_cps_counts "        ACCEPT." in
  (* On the Cardano IR route the probe is a variant match over the
     decoded datum, lowering to five UnConstrData/FstPair splits
     over the preamble-only baseline. *)
  assert_equal
    ~msg:"the IS NOT OMITTED IF adds the variant-match probe splits"
    (fst without_probe + 5) (fst with_probe);
  assert_equal
    ~msg:"the probe reads the wrapper tags via FstPair"
    (snd without_probe + 5) (snd with_probe)

(* Expect the omission probe to refuse [source] with a Located
   diagnostic whose message contains [needle] and whose position is
   the [IF] statement's line. *)
let co_expect_located_refusal ~line ~needle source =
  match Cabol_parser.Parse.parse_string source with
  | Error err ->
      assert_failure (Cabol_parser.Parse.format_error err)
  | Ok ast -> (
      match Cir_fixture.lower ast with
      | exception Cabol_cps.Transform_error.Error
          (Cabol_cps.Transform_error.Located (Some loc, msg)) ->
          assert_equal
            ~msg:
              (Printf.sprintf
                 "refusal carries the IF's line (got line %d col %d: %s)"
                 loc.Cabol_common.Ast.line_start
                 loc.Cabol_common.Ast.col_start msg)
            line loc.Cabol_common.Ast.line_start;
          assert_contains
            ~msg:("refusal message names the malformed shape: " ^ needle)
            msg needle
      | exception Cabol_cps.Transform_error.Error other ->
          assert_failure
            (Printf.sprintf "expected located refusal %s, got: %s" needle
               (Cabol_cps.Transform_error.to_string other))
      | _cps ->
          assert_failure
            (Printf.sprintf
               "expected the omission probe to refuse (%s), but the \
                program lowered" needle))

let test_co_omitted_wrong_usage_located_refusal _ =
  co_expect_located_refusal ~line:28
    ~needle:"requires a USAGE DATA (optional datum) field"
    (co_omission_source "        IF SIGNATORY IS OMITTED REJECT BECAUSE \"X\" END-IF.")

let test_co_omitted_occurs_located_refusal _ =
  co_expect_located_refusal ~line:28
    ~needle:"declared OCCURS"
    (co_omission_source "        IF BAG IS OMITTED REJECT BECAUSE \"X\" END-IF.")

let test_co_omitted_record_itself_located_refusal _ =
  co_expect_located_refusal ~line:28
    ~needle:"is always present"
    (co_omission_source
       "        IF SCRIPT-CONTEXT IS OMITTED REJECT BECAUSE \"X\" END-IF.")

(* R2 fix evidence (review finding 1, cases 2-4): the TX-INFO and
   REDEEMER roots are always-present script arguments whose shape no
   preamble pins to the Maybe convention — an omission test on either
   refuses at compile, located at the IF (a Constr-1 redeemer
   previously read as "omitted", an integer redeemer errored at
   runtime, a TX-INFO probe read the TxInfo constr tag). The refusal
   is runtime-shape-independent; both spellings refuse. *)
let test_co_omitted_txinfo_root_located_refusal _ =
  co_expect_located_refusal ~line:28
    ~needle:"tx-info argument, which is always present"
    (co_omission_source
       "        IF TX-INFO IS NOT OMITTED REJECT BECAUSE \"X\" END-IF.")

let test_co_omitted_redeemer_root_located_refusal _ =
  co_expect_located_refusal ~line:28
    ~needle:"redeemer argument, which is always present"
    (co_omission_source
       "        IF REDEEMER IS OMITTED REJECT BECAUSE \"X\" END-IF.")

(* A name that resolves to nothing keeps the pre-lowering refusal
   class (UndefinedCondition), now naming the omission spelling. *)
let test_co_omitted_unknown_name_undefined_condition _ =
  match
    Cabol_parser.Parse.parse_string
      (co_omission_source
         "        IF NO-SUCH-DATUM IS OMITTED REJECT BECAUSE \"X\" END-IF.")
  with
  | Error err -> assert_failure (Cabol_parser.Parse.format_error err)
  | Ok ast -> (
      match Cir_fixture.lower ast with
      | exception Cabol_cps.Transform_error.Error
          (Cabol_cps.Transform_error.UndefinedCondition (var, cond)) ->
          assert_equal ~msg:"variable named in the refusal" "NO-SUCH-DATUM"
            var;
          assert_equal ~msg:"omission spelling named in the refusal"
            "OMITTED" cond
      | exception Cabol_cps.Transform_error.Error other ->
          assert_failure
            (Printf.sprintf "expected UndefinedCondition, got: %s"
               (Cabol_cps.Transform_error.to_string other))
      | _cps ->
          assert_failure "expected UndefinedCondition for the unknown name")

(* Additive-only: a genuinely declared 88-level condition named OMITTED
   keeps its historical condition-name lowering — `IF WS-FLAG IS
   OMITTED` compares WS-FLAG to its 88 value; no Constr probe. The
   datum probe and the 88 comparison coexist in one program: dropping
   the WS-FLAG IF must not change the term's UnConstrData count. *)
let co_88_omitted_source ~ws_if =
  let ws_block =
    if ws_if then
      {|
        IF WS-FLAG IS OMITTED
            REJECT BECAUSE "FLAG SET"
        END-IF.
|}
    else ""
  in
  Printf.sprintf {|
IDENTIFICATION DIVISION.
CONTRACT-ID. CO-OMIT-88.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-FLAG PIC 9 VALUE 0.
   88 OMITTED VALUE 1.

LINKAGE SECTION.
01 SCRIPT-CONTEXT USAGE DATA TAG 0.
   02 TX-INFO USAGE DATA TAG 0.
      03 FILLER USAGE DATA.
   02 REDEEMER USAGE DATA.
   02 SPENDING-INFO USAGE DATA TAG SPENDING.
      03 FILLER USAGE DATA.
      03 VESTING-DATUM USAGE DATA TAG 0 OPTIONAL.

PROCEDURE DIVISION USING SCRIPT-CONTEXT.
    MAIN.
%s        IF VESTING-DATUM IS NOT OMITTED
            ACCEPT
        END-IF.
END CONTRACT CO-OMIT-88.
|} ws_block

let test_co_declared_88_omitted_keeps_condition_name_path _ =
  let count source =
    match Cabol_parser.Parse.parse_string source with
    | Error err -> assert_failure (Cabol_parser.Parse.format_error err)
    | Ok ast ->
        count_primop PUnConstrData
          (Cir_fixture.lower ast).body
  in
  let with_ws_if = count (co_88_omitted_source ~ws_if:true) in
  let without_ws_if = count (co_88_omitted_source ~ws_if:false) in
  assert_equal
    ~msg:
      "the 88 OMITTED condition added no probe: `IF WS-FLAG IS OMITTED` \
       lowered as the condition-name comparison" without_ws_if with_ws_if

let test_basic_parse _ =
  let source = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. TestBasic.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 FILLER PIC X(1).
05 SCRIPT-INFO.
10 CONTRACT-DATUM.
   15 AMOUNT PIC 9(10).

PROCEDURE DIVISION.
MAIN-LOGIC.
    IF AMOUNT > 100
        REJECT
    END-IF.
    GO-BACK.

END CONTRACT TestBasic.
|} in
  match Cabol_parser.Parse.parse_string source with
  | Ok ast ->
      assert_equal "TestBasic" ast.identification.node.contract_id
  | Error err ->
      assert_failure ("Parse failed: " ^ Cabol_parser.Parse.format_error err)

let test_cps_transform _ =
  let source = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. TestCPS.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

PROCEDURE DIVISION.
MAIN-LOGIC.
    GO-BACK.

END CONTRACT TestCPS.
|} in
  match Cabol_parser.Parse.parse_string source with
  | Ok ast ->
      let _cps_prog = Cir_fixture.lower ast in
      assert_bool "CPS transform succeeded" true
  | Error err ->
      assert_failure (Cabol_parser.Parse.format_error err)

let test_compiler_target_cardano_parse _ =
  let source = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. TargetCardano.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

PROCEDURE DIVISION.
MAIN.
    ACCEPT.

END CONTRACT TargetCardano.
|} in
  match Cabol_parser.Parse.parse_string source with
  | Ok ast ->
      assert_equal Cabol_common.Ast.CardanoUplcV3
        ast.environment.node.compiler_target
  | Error err ->
      assert_failure (Cabol_parser.Parse.format_error err)

let test_compiler_target_midnight_parse _ =
  let source = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. TargetMidnight.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

PROCEDURE DIVISION.
MAIN.
    ACCEPT.

END CONTRACT TargetMidnight.
|} in
  match Cabol_parser.Parse.parse_string source with
  | Ok ast ->
      assert_equal Cabol_common.Ast.MidnightZkirV1
        ast.environment.node.compiler_target
  | Error err ->
      assert_failure (Cabol_parser.Parse.format_error err)

let test_compiler_target_required _ =
  let source = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. MissingTarget.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.

PROCEDURE DIVISION.
MAIN.
    ACCEPT.

END CONTRACT MissingTarget.
|} in
  match Cabol_parser.Parse.parse_string source with
  | Ok _ -> assert_failure "parse unexpectedly accepted missing COMPILER-TARGET"
  | Error err ->
      assert_equal ~msg:"missing target diagnostic code"
        (Some "CABOL-TARGET-MISSING") err.diagnostic_code;
      assert_contains ~msg:"diagnostic should mention COMPILER-TARGET"
        err.message "COMPILER-TARGET"

let test_compiler_target_rejects_plutus_uplc_alias _ =
  let source = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. PlutusAlias.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. PLUTUS-UPLC-V3.

PROCEDURE DIVISION.
MAIN.
    ACCEPT.

END CONTRACT PlutusAlias.
|} in
  match Cabol_parser.Parse.parse_string source with
  | Ok _ -> assert_failure "parse unexpectedly accepted PLUTUS-UPLC-V3 alias"
  | Error err ->
      assert_equal ~msg:"PLUTUS alias diagnostic code"
        (Some "CABOL-TARGET-UNSUPPORTED") err.diagnostic_code;
      assert_contains ~msg:"diagnostic should name rejected alias"
        err.message "Unknown COMPILER-TARGET PLUTUS-UPLC-V3";
      assert_contains ~msg:"diagnostic should say PLUTUS-UPLC-V3 is not alias"
        err.message "PLUTUS-UPLC-V3 is not an alias";
      assert_contains ~msg:"diagnostic should mention CARDANO-UPLC-V3"
        err.message "CARDANO-UPLC-V3";
      assert_contains ~msg:"diagnostic should mention MIDNIGHT-ZKIR-V1"
        err.message "MIDNIGHT-ZKIR-V1"

let test_midnight_disclose_alias_parse _ =
  let source = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. DisclosureAlias.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
LEDGER-STORAGE SECTION.
01 BOARD-STATE.
   05 CURRENT-MESSAGE PIC X(64).
LINKAGE SECTION.
01 POST-INPUTS.
   05 PASSING-MESSAGE PIC X(64).

PROCEDURE DIVISION.
ENTRY-POINT POST-MESSAGE USING PASSING-MESSAGE.
    DISCLOSE PASSING-MESSAGE TO CURRENT-MESSAGE.
    EXIT-CIRCUIT.

END CONTRACT DisclosureAlias.
|} in
  match Cabol_parser.Parse.parse_string source with
  | Ok ast -> (
      match ast.procedure.node.entry_points with
      | [ entry ] -> (
          match entry.node.entry_sentences with
          | [ [ stmt ]; _ ] -> (
              match stmt.node with
              | Cabol_common.Ast.MoveDisclosureStmt (src, dest) ->
                  assert_equal
                    (Cabol_common.Ast.OpIdentifier "PASSING-MESSAGE")
                    src.node;
                  assert_equal
                    (Cabol_common.Ast.OpIdentifier "CURRENT-MESSAGE")
                    dest
              | _ ->
                  assert_failure
                    "DISCLOSE source TO target should parse as MoveDisclosureStmt")
          | _ -> assert_failure "unexpected entry-point sentence shape")
      | _ -> assert_failure "expected one entry point")
  | Error err ->
      assert_failure (Cabol_parser.Parse.format_error err)

let test_midnight_disclose_from_rejected _ =
  let source = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. DisclosureFrom.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.

PROCEDURE DIVISION.
ENTRY-POINT POST-MESSAGE.
    DISCLOSE CURRENT-MESSAGE FROM PASSING-MESSAGE.
    EXIT-CIRCUIT.

END CONTRACT DisclosureFrom.
|} in
  match Cabol_parser.Parse.parse_string source with
  | Ok _ ->
      assert_failure "parse unexpectedly accepted DISCLOSE target FROM source"
  | Error err ->
      assert_equal ~msg:"reversed DISCLOSE diagnostic code"
        (Some "CABOL-DISCLOSURE-DIRECTION") err.diagnostic_code;
      assert_contains ~msg:"diagnostic should explain reversed DISCLOSE"
        err.message "DISCLOSE target FROM source is invalid";
      assert_contains ~msg:"diagnostic should suggest DISCLOSE source TO target"
        err.message "DISCLOSE source TO target";
      assert_contains ~msg:"diagnostic should suggest MOVE WITH DISCLOSURE"
        err.message "MOVE source TO target WITH DISCLOSURE"

let test_midnight_arithmetic_disclosure_parse _ =
  let source = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. ArithmeticDisclosure.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
LEDGER-STORAGE SECTION.
01 BOARD-STATE.
   05 COUNTER PIC 9 VALUE 0.

PROCEDURE DIVISION.
ENTRY-POINT RUN.
    ADD 1 TO COUNTER WITH DISCLOSURE.
    SUBTRACT 1 FROM COUNTER WITH DISCLOSURE.
    EXIT-CIRCUIT.

END CONTRACT ArithmeticDisclosure.
|} in
  match Cabol_parser.Parse.parse_string source with
  | Ok ast -> (
      match ast.procedure.node.entry_points with
      | [ entry ] -> (
          match entry.node.entry_sentences with
          | [ [ add_stmt ]; [ subtract_stmt ]; _ ] -> (
              match (add_stmt.node, subtract_stmt.node) with
              | ( Cabol_common.Ast.AddStmt { disclosure = true; _ },
                  Cabol_common.Ast.SubtractStmt { disclosure = true; _ } ) ->
                  ()
              | _ ->
                  assert_failure
                    "arithmetic WITH DISCLOSURE should set the AST disclosure bit")
          | _ -> assert_failure "unexpected entry-point sentence shape")
      | _ -> assert_failure "expected one entry point")
  | Error err ->
      assert_failure (Cabol_parser.Parse.format_error err)

let test_midnight_reject_transaction_requires_code _ =
  let source = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. RejectWithoutCode.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.

PROCEDURE DIVISION.
ENTRY-POINT RUN.
    REJECT-TRANSACTION BECAUSE "NO STRUCTURED CODE".

END CONTRACT RejectWithoutCode.
|} in
  match Cabol_parser.Parse.parse_string source with
  | Ok _ ->
      assert_failure "parse unexpectedly accepted REJECT-TRANSACTION without CODE"
  | Error _ -> ()

let test_cardano_low_values_initializer_compiles _ =
  assert_compiles {|
IDENTIFICATION DIVISION.
CONTRACT-ID. CARDANO-LOW-VALUES.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 ZERO-BYTES PIC X(4) VALUE LOW-VALUES.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 CONTRACT-TRANSACTION.
   10 FILLER PIC X(1).
05 CONTRACT-REDEEMER.
   10 FILLER PIC X(1).
05 SCRIPT-INFO.
10 CONTRACT-DATUM.
   15 FILLER PIC X(1).

PROCEDURE DIVISION.
MAIN.
    ACCEPT.

END CONTRACT CARDANO-LOW-VALUES.
|}

let test_reference_input_script_hash_binding _ =
  assert_compiles {|
IDENTIFICATION DIVISION.
CONTRACT-ID. REF-INPUT-BINDING.
SCRIPT-PURPOSE. SPENDING.
ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
ON-CHAIN-IO SECTION.
REFERENCE-SCRIPT-CONTROL.
    SELECT ORACLE-SCRIPT ASSIGN TO
        SCRIPT-HASH
        "abababababababababababababababababababababababababababab".
REFERENCE-INPUT-CONTROL.
    SELECT PRICE-FEED ASSIGN TO REFERENCE-INPUT
        AT SCRIPT-HASH ORACLE-SCRIPT
        CONTAINING ASSET REF-POLICY REF-NAME
        WITH DATUM-FIELD 0 EQUAL TO ROUND-ID.
DATA DIVISION.
WORKING-STORAGE SECTION.
01 WS-FILTERS.
   05 REF-POLICY PIC X(1) VALUE "".
   05 REF-NAME   PIC X(1) VALUE "".
   05 ROUND-ID   PIC S9(18) USAGE COMP-5 VALUE 7.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 STATE-TRANSACTION.
   10 FILLER PIC X(1).
05 STATE-REDEEMER.
   10 FILLER PIC X(1).
05 SCRIPT-INFO.
10 STATE-DATUM.
   15 FILLER PIC X(1).
01 PRICE-FEED.
   05 FEED-ROUND PIC S9(18) USAGE COMP-5.
   05 FEED-PRICE PIC S9(18) USAGE COMP-5.
PROCEDURE DIVISION.
MAIN.
    ACCEPT.
END CONTRACT REF-INPUT-BINDING.
|}

let test_reference_input_script_hash_literal_regression _ =
  assert_compiles {|
IDENTIFICATION DIVISION.
CONTRACT-ID. REF-INPUT-LITERAL.
SCRIPT-PURPOSE. SPENDING.
ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
ON-CHAIN-IO SECTION.
REFERENCE-INPUT-CONTROL.
    SELECT PRICE-FEED ASSIGN TO REFERENCE-INPUT
        AT SCRIPT-HASH
        "abababababababababababababababababababababababababababab"
        WITH DATUM-FIELD 0 EQUAL TO ROUND-ID.
DATA DIVISION.
WORKING-STORAGE SECTION.
01 WS-FILTERS.
   05 ROUND-ID PIC S9(18) USAGE COMP-5 VALUE 7.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 STATE-TRANSACTION.
   10 FILLER PIC X(1).
05 STATE-REDEEMER.
   10 FILLER PIC X(1).
05 SCRIPT-INFO.
10 STATE-DATUM.
   15 FILLER PIC X(1).
01 PRICE-FEED.
   05 FEED-ROUND PIC S9(18) USAGE COMP-5.
   05 FEED-PRICE PIC S9(18) USAGE COMP-5.
PROCEDURE DIVISION.
MAIN.
    ACCEPT.
END CONTRACT REF-INPUT-LITERAL.
|}

let test_current_policy_id_byte_compare_unwraps_both_operands _ =
  let source = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. POLICY-ID-BYTE-COMPARE.
SCRIPT-PURPOSE. MINTING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 POLICY-TRANSACTION.
   10 FILLER PIC X(1).
05 POLICY-REDEEMER.
   10 EXPECTED-POLICY-ID PIC X(56) USAGE POLICY-ID.

PROCEDURE DIVISION.
MAIN.
    IF CURRENT-POLICY-ID IS EQUAL TO EXPECTED-POLICY-ID OF POLICY-REDEEMER
       ACCEPT
    ELSE
       REJECT BECAUSE "policy mismatch"
    END-IF.

END CONTRACT POLICY-ID-BYTE-COMPARE.
|} in
  match Cabol_parser.Parse.parse_string source with
  | Ok ast ->
      let cps = Cir_fixture.lower ast in
      let unbdata_count =
        count_primop Cabol_cps.Cps_ast.PUnBData cps.body
      in
      let equals_bs_count =
        count_primop Cabol_cps.Cps_ast.PEqualsByteString cps.body
      in
      assert_bool
        "CURRENT-POLICY-ID byte comparison should unwrap both Data operands"
        (unbdata_count >= 2);
      assert_bool
        "CURRENT-POLICY-ID byte comparison should use equalsByteString"
        (equals_bs_count >= 1)
  | Error err ->
      assert_failure (Cabol_parser.Parse.format_error err)

let test_current_spending_utxo_compare_uses_equals_data _ =
  let source = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. SPENDING-UTXO-DATA-COMPARE.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
ON-CHAIN-IO SECTION.
REFERENCE-INPUT-CONTROL.
    SELECT EXPECTED-UTXO ASSIGN TO
        UTXO-REFERENCE
        "111122223333444455556666777788889999aaaabbbbccccddddeeeeffff0000#1".

DATA DIVISION.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 SPEND-TRANSACTION.
   10 FILLER PIC X(1).
05 SPEND-REDEEMER.
   10 FILLER PIC X(1).
05 SCRIPT-INFO.
10 SPEND-DATUM.
   15 FILLER PIC X(1).

PROCEDURE DIVISION.
MAIN.
    IF CURRENT-SPENDING-UTXO IS EQUAL TO EXPECTED-UTXO
       ACCEPT
    ELSE
       REJECT BECAUSE "wrong spending utxo"
    END-IF.

END CONTRACT SPENDING-UTXO-DATA-COMPARE.
|} in
  match Cabol_parser.Parse.parse_string source with
  | Ok ast ->
      let cps = Cir_fixture.lower ast in
      let equals_data_count =
        count_primop Cabol_cps.Cps_ast.PEqualsData cps.body
      in
      assert_bool
        "CURRENT-SPENDING-UTXO comparison should use equalsData"
        (equals_data_count >= 1)
  | Error err ->
      assert_failure (Cabol_parser.Parse.format_error err)

let test_cps_optimizer_preserves_select_binding _ =
  let body =
    TLet ("selected",
      TSelect (TVar "record", "FIELD"),
      TIf (TValue (VBool false), TVar "selected", TValue VUnit))
  in
  let program =
    {
      Cabol_cps.Cps_ast.name = "select-binding";
      params = [];
      body;
      var_encodings = [];
    }
  in
  let optimized =
    Cabol_cps.Optimize.optimize_at_level
      Cabol_common.Optimization_level.O1 program
  in
  match optimized.body with
  | TLet ("selected", TSelect (TVar "record", "FIELD"), _) -> ()
  | _ ->
      assert_failure
        "CPS optimizer must not substitute TSelect across branches"

let test_midnight_boolean_value_initializer_parse _ =
  let source = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. BoolValueInit.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 TRUE-FLAG PIC BOOLEAN VALUE TRUE.
01 FALSE-FLAG PIC BOOLEAN VALUE FALSE.

PROCEDURE DIVISION.
MAIN.
    ACCEPT.

END CONTRACT BoolValueInit.
|} in
  match Cabol_parser.Parse.parse_string source with
  | Ok ast ->
      let find_value name =
        match
          ast.Ast.data.node.working_storage
          |> List.find_opt (fun entry ->
               match entry.Ast.node with
               | Ast.DataDescription dd -> String.equal dd.name name
               | _ -> false)
        with
        | Some { Ast.node = Ast.DataDescription dd; _ } -> dd.value
        | _ -> assert_failure ("missing parsed declaration " ^ name)
      in
      assert_equal ~msg:"TRUE initializer should parse as OpBool true"
        (Some (Ast.OpBool true)) (find_value "TRUE-FLAG");
      assert_equal ~msg:"FALSE initializer should parse as OpBool false"
        (Some (Ast.OpBool false)) (find_value "FALSE-FLAG")
  | Error err ->
      assert_failure (Cabol_parser.Parse.format_error err)

(** FILLER occupies the TxInfo 05 slot; VALIDATE TIME-RANGE must still
    see the preamble's default txInfo binder (not a free v3txInfo). *)
let test_filler_txinfo_time_range_compiles _ =
  assert_compiles {|
IDENTIFICATION DIVISION.
CONTRACT-ID. FILLER-TXINFO-TIME.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 FILLER PIC X(1).
05 SCRIPT-INFO.
10 TIME-DATUM.
   15 DEADLINE PIC S9(18).

PROCEDURE DIVISION.
MAIN.
    VALIDATE TIME-RANGE IS AFTER DEADLINE.
    ACCEPT.

END CONTRACT FILLER-TXINFO-TIME.
|}

(* I-C gap-closure own-script identity (WO-I-C, gap-closure-2026-10-03):
   the whole identity surface must survive parse → CPS → UPLC codegen,
   and unsupported purposes must be rejected with a located
   (file:line:col) diagnostic, not a silent mislowering. *)
let test_ic_own_script_identity_surface_compiles _ =
  assert_compiles {|
IDENTIFICATION DIVISION.
CONTRACT-ID. IC-IDENTITY-SURFACE.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-OWN-CRED PIC X(200).
77 WS-OWN-HASH PIC X(56).
77 WS-IS-MINE PIC S9(18) USAGE COMP-5 VALUE 0.
77 WS-CONTINUE-COUNT PIC S9(18) USAGE COMP-5 VALUE 0.
77 WS-PAID PIC S9(18) USAGE TOKEN-AMOUNT VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 SPEND-TRANSACTION.
   10 SCR-INPUTS FIELD-INDEX INPUTS OCCURS 2 TIMES.
   10 SCR-OUTPUTS FIELD-INDEX OUTPUTS OCCURS 3 TIMES.
05 SPEND-REDEEMER.
   10 EXPECTED-POLICY-ID PIC X(56) USAGE POLICY-ID.
   10 EXPECTED-ASSET-NAME PIC X(64) USAGE ASSET-NAME.
05 SCRIPT-INFO.
10 SPEND-DATUM.
   15 ROLE-CREDENTIAL USAGE DATA.

PROCEDURE DIVISION.
    MAIN.
        CALL "own-script-credential" RETURNING WS-OWN-CRED.
        CALL "own-script-hash" RETURNING WS-OWN-HASH.
        IF WS-IS-MINE IS NOT EQUAL TO 1
           REJECT BECAUSE "output not at this script"
        END-IF.
        CALL "script-credential-equals"
             USING ROLE-CREDENTIAL OF SPEND-DATUM WS-OWN-CRED
             RETURNING WS-IS-MINE.
        CALL "count-tx-outputs-at-own-script" RETURNING WS-CONTINUE-COUNT.
        IF WS-CONTINUE-COUNT IS LESS THAN 1
           REJECT BECAUSE "no continuing output at own script"
        END-IF.
        CALL "value-paid-to-own-script"
             USING EXPECTED-POLICY-ID EXPECTED-ASSET-NAME
             RETURNING WS-PAID.
        ACCEPT.

END CONTRACT IC-IDENTITY-SURFACE.
|}

let test_ic_own_script_identity_purpose_reject_located _ =
  let source = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. IC-IDENTITY-WRONG-PURPOSE.
SCRIPT-PURPOSE. CERTIFYING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-OWN-CRED PIC X(200).

PROCEDURE DIVISION.
    MAIN.
        CALL "own-script-credential" RETURNING WS-OWN-CRED.
        ACCEPT.

END CONTRACT IC-IDENTITY-WRONG-PURPOSE.
|} in
  match Cabol_parser.Parse.parse_string source with
  | Ok ast ->
      (try
         ignore (Cir_fixture.lower ast);
         assert_failure
           "own-script-credential under CERTIFYING must be a compile-time reject"
       with
       | Cabol_cps.Transform_error.Error
           (Cabol_cps.Transform_error.Located (Some loc, msg)) ->
           assert_bool
             "the purpose reject must point at the CALL statement line"
             (loc.Ast.line_start = 16);
           assert_bool
             "the purpose reject must point at the CALL statement column"
             (loc.Ast.col_start = 8);
           assert_bool
             "the purpose reject must name the purpose"
             (try
                ignore (Str.search_forward
                          (Str.regexp_string "CERTIFYING ScriptInfo carries no own credential")
                          msg 0);
                true
              with Not_found -> false)
       | Cabol_cps.Transform_error.Error other ->
           assert_failure
             ("expected a Located error, got: "
              ^ Cabol_cps.Transform_error.to_string other))
  | Error err ->
      assert_failure (Cabol_parser.Parse.format_error err)

(* XR gap-closure (WO-XR-cabol): the rewarding boundary compiles
   end-to-end through codegen (the CEK value-level accept/reject on
   concrete V3 fixtures lives in test_call_cps.ml, which links the
   backend evaluator), and reward-credential is a compile-time located
   reject under any non-REWARDING declared purpose. *)
let test_xr_rewarding_boundary_surface_compiles _ =
  assert_compiles {|
IDENTIFICATION DIVISION.
CONTRACT-ID. XR-REWARD-BOUNDARY.
SCRIPT-PURPOSE. REWARDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-STAKE-CRED PIC X(200).
77 WS-CLAIM-COUNT PIC S9(18) USAGE COMP-5 VALUE 0.
77 WS-CLAIM-AMOUNT PIC S9(18) USAGE COMP-5 VALUE 0.
77 WS-TOTAL PIC S9(18) USAGE COMP-5 VALUE 0.
77 WS-IS-EXPECTED PIC S9(18) USAGE COMP-5 VALUE 0.
77 WS-ENTRY-COUNT PIC S9(18) USAGE COMP-5 VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 REWARD-TRANSACTION.
   10 FILLER PIC X(1).
05 REWARD-REDEEMER.
   10 EXPECTED-CRED USAGE DATA.

PROCEDURE DIVISION.
    MAIN.
        CALL "reward-credential" RETURNING WS-STAKE-CRED.
        CALL "script-credential-equals"
             USING EXPECTED-CRED OF REWARD-REDEEMER WS-STAKE-CRED
             RETURNING WS-IS-EXPECTED.
        IF WS-IS-EXPECTED IS NOT EQUAL TO 1
           REJECT BECAUSE "reward paid to unexpected stake credential"
        END-IF.
        CALL "count-tx-withdrawals" RETURNING WS-ENTRY-COUNT.
        IF WS-ENTRY-COUNT IS LESS THAN 1
           REJECT BECAUSE "no reward claimed by this transaction"
        END-IF.
        CALL "count-tx-withdrawals-at-credential"
             USING WS-STAKE-CRED
             RETURNING WS-CLAIM-COUNT.
        IF WS-CLAIM-COUNT IS LESS THAN 1
           REJECT BECAUSE "reward not claimed at the stake credential"
        END-IF.
        CALL "withdrawal-lovelace-at-credential"
             USING WS-STAKE-CRED
             RETURNING WS-CLAIM-AMOUNT.
        IF WS-CLAIM-AMOUNT IS LESS THAN 1000000
           REJECT BECAUSE "reward amount below policy floor"
        END-IF.
        CALL "sum-withdrawal-lovelace" RETURNING WS-TOTAL.
        ACCEPT.

END CONTRACT XR-REWARD-BOUNDARY.
|}

let test_xr_reward_credential_wrong_purpose_reject_located _ =
  let source = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. XR-REWARD-WRONG-PURPOSE.
SCRIPT-PURPOSE. CERTIFYING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-STAKE-CRED PIC X(200).

PROCEDURE DIVISION.
    MAIN.
        CALL "reward-credential" RETURNING WS-STAKE-CRED.
        ACCEPT.

END CONTRACT XR-REWARD-WRONG-PURPOSE.
|} in
  match Cabol_parser.Parse.parse_string source with
  | Ok ast ->
      (try
         ignore (Cir_fixture.lower ast);
         assert_failure
           "reward-credential under CERTIFYING must be a compile-time reject"
       with
       | Cabol_cps.Transform_error.Error
           (Cabol_cps.Transform_error.Located (Some loc, msg)) ->
           assert_bool
             "the purpose reject must point at the CALL statement line"
             (loc.Ast.line_start = 16);
           assert_bool
             "the purpose reject must point at the CALL statement column"
             (loc.Ast.col_start = 8);
           assert_bool
             "the purpose reject must name the purpose"
             (try
                ignore (Str.search_forward
                          (Str.regexp_string "CERTIFYING ScriptInfo carries no reward credential")
                          msg 0);
                true
              with Not_found -> false)
       | Cabol_cps.Transform_error.Error other ->
           assert_failure
             ("expected a Located error, got: "
              ^ Cabol_cps.Transform_error.to_string other))
  | Error err ->
      assert_failure (Cabol_parser.Parse.format_error err)

(* MC lane (R3 minting wave): the minting purpose boundary compiles
   end-to-end through codegen — the CBL-04 canonical minting header
   (MINTING-POLICY-OF "TO_BE_FILLED_BY_COMPILER." + SCRIPT-PURPOSE.
   MINTING.), the minted-value views (CALL "value-of-mint-asset" and
   the FUNCTION VALUE-OF-MINT-ASSET spelling, count-mint-assets), the
   bare CURRENT-POLICY-ID identity read, and the I-C identity forms
   under MINTING. The CEK value-level accept/reject on concrete V3
   fixtures lives in test_call_cps.ml. *)
let test_mc_minting_boundary_surface_compiles _ =
  assert_compiles {|
IDENTIFICATION DIVISION.
CONTRACT-ID. MC-MINT-BOUNDARY.
MINTING-POLICY-OF "TO_BE_FILLED_BY_COMPILER".
SCRIPT-PURPOSE. MINTING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-MINTED PIC S9(18) USAGE TOKEN-AMOUNT VALUE 0.
77 WS-FUNCTION-MINTED PIC S9(18) USAGE TOKEN-AMOUNT VALUE 0.
77 WS-ASSET-COUNT PIC S9(18) USAGE COMP-5 VALUE 0.
77 WS-OWN-HASH PIC X(200).
77 WS-OWN-CRED PIC X(200).
77 WS-IS-EXPECTED PIC S9(18) USAGE COMP-5 VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 MINT-TRANSACTION.
   10 FILLER PIC X(1).
05 MINT-REDEEMER.
   10 EXPECTED-ASSET-NAME PIC X(64) USAGE ASSET-NAME.

PROCEDURE DIVISION.
    MAIN.
        CALL "value-of-mint-asset"
             USING CURRENT-POLICY-ID EXPECTED-ASSET-NAME
             RETURNING WS-MINTED.
        MOVE FUNCTION VALUE-OF-MINT-ASSET(
             CURRENT-POLICY-ID,
             EXPECTED-ASSET-NAME OF MINT-REDEEMER)
             TO WS-FUNCTION-MINTED.
        IF WS-MINTED IS NOT EQUAL TO WS-FUNCTION-MINTED
           REJECT BECAUSE "CALL and FUNCTION mint views disagree"
        END-IF.
        CALL "count-mint-assets" RETURNING WS-ASSET-COUNT.
        IF WS-ASSET-COUNT IS NOT EQUAL TO 1
           REJECT BECAUSE "policy mints exactly one asset class"
        END-IF.
        IF CURRENT-POLICY-ID IS NOT EQUAL TO EXPECTED-ASSET-NAME
           REJECT BECAUSE "policy id mismatch"
        END-IF.
        CALL "own-script-hash" RETURNING WS-OWN-HASH.
        CALL "own-script-credential" RETURNING WS-OWN-CRED.
        CALL "script-credential-equals"
             USING WS-OWN-CRED WS-OWN-CRED
             RETURNING WS-IS-EXPECTED.
        IF WS-IS-EXPECTED IS NOT EQUAL TO 1
           REJECT BECAUSE "own credential mismatch"
        END-IF.
        ACCEPT.

END CONTRACT MC-MINT-BOUNDARY.
|}

(* MC: a bare CURRENT-POLICY-ID under a non-MINTING declared purpose is
   a compile-time located reject naming the owning purpose at the
   referencing statement — the identity name is preamble-bound from
   Minting ScriptInfo only (FAM-2), never a substitution. *)
let test_mc_current_policy_id_wrong_purpose_reject_located _ =
  let source = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. MC-POLICYID-WRONG-PURPOSE.
SCRIPT-PURPOSE. CERTIFYING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-MINTED PIC S9(18) USAGE TOKEN-AMOUNT VALUE 0.
77 WS-NAME PIC X(64).

PROCEDURE DIVISION.
    MAIN.
        MOVE FUNCTION VALUE-OF-MINT-ASSET(CURRENT-POLICY-ID, WS-NAME)
             TO WS-MINTED.
        ACCEPT.

END CONTRACT MC-POLICYID-WRONG-PURPOSE.
|} in
  match Cabol_parser.Parse.parse_string source with
  | Ok ast ->
      (try
         ignore (Cir_fixture.lower ast);
         assert_failure
           "CURRENT-POLICY-ID under CERTIFYING must be a compile-time reject"
       with
       | Cabol_cps.Transform_error.Error
           (Cabol_cps.Transform_error.Located (Some loc, msg)) ->
           assert_bool
             "the purpose reject must point at the MOVE statement line"
             (loc.Ast.line_start = 17);
           assert_bool
             "the purpose reject must point at the MOVE statement column"
             (loc.Ast.col_start = 8);
           assert_bool
             "the purpose reject must name the purpose"
             (try
                ignore (Str.search_forward
                          (Str.regexp_string "CERTIFYING ScriptInfo carries no policy id")
                          msg 0);
                true
              with Not_found -> false)
       | Cabol_cps.Transform_error.Error other ->
           assert_failure
             ("expected a Located error, got: "
              ^ Cabol_cps.Transform_error.to_string other))
  | Error err ->
      assert_failure (Cabol_parser.Parse.format_error err)

(* T-C gap-closure (WO-T-C): parse-shape guards for the validity
   upper-bound surface. The new inclusive fence spelling desugars in
   the parser to the validate-time-at-or-before CALL primitive (the
   shared validate_type ADT is outside the lane ACL); the pre-existing
   strict spelling must keep its ValidateStmt shape (additive-only). *)
let test_tc_at_or_before_desugars_to_fence_call _ =
  let source = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. TCDesugar.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-EXPIRY PIC S9(18) USAGE COMP-5 VALUE 1000.

PROCEDURE DIVISION.
MAIN.
    VALIDATE TIME-RANGE IS AT OR BEFORE WS-EXPIRY.
    ACCEPT.

END CONTRACT TCDesugar.
|} in
  match Cabol_parser.Parse.parse_string
          ~filename:"tc_desugar.cabol" source with
  | Ok ast ->
      let proc = ast.procedure.node in
      let stmts =
        let open Ast in
        List.concat
          (List.concat_map (fun p -> p.node.sentences) proc.paragraphs)
      in
      let fences =
        List.filter_map
          (fun s ->
             match s.Ast.node with
             | Ast.CallStmt { call_target = Ast.CallLiteral name;
                              using_params; returning } ->
                 Some (name, using_params, returning, s.Ast.loc)
             | _ -> None)
          stmts
      in
      assert_equal ~printer:string_of_int
        ~msg:"the inclusive fence spelling desugars to one CALL primitive"
        1 (List.length fences);
      (match fences with
       | [ (name, using_params, returning, loc) ] ->
           assert_equal ~printer:(fun s -> s)
             "validate-time-at-or-before" name;
           assert_equal ~printer:string_of_int 1 (List.length using_params);
           assert_bool "no RETURNING on a fence"
             (Option.is_none returning);
           assert_bool "fence node located at its statement line"
             (loc.Ast.line_start > 0)
       | _ -> assert_failure "unexpected fence list")
  | Error err ->
      assert_failure (Cabol_parser.Parse.format_error err)

let test_tc_strict_before_keeps_validate_stmt_shape _ =
  let source = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. TCStrictShape.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-EXPIRY PIC S9(18) USAGE COMP-5 VALUE 1000.

PROCEDURE DIVISION.
MAIN.
    VALIDATE TIME-RANGE IS BEFORE WS-EXPIRY.
    ACCEPT.

END CONTRACT TCStrictShape.
|} in
  match Cabol_parser.Parse.parse_string
          ~filename:"tc_strict_shape.cabol" source with
  | Ok ast ->
      let proc = ast.procedure.node in
      let stmts =
        let open Ast in
        List.concat
          (List.concat_map (fun p -> p.node.sentences) proc.paragraphs)
      in
      let stricts =
        List.filter_map
          (fun s ->
             match s.Ast.node with
             | Ast.ValidateStmt (Ast.ValidateTimeBefore id) -> Some id
             | _ -> None)
          stmts
      in
      assert_equal ~printer:(fun s -> s)
        ~msg:"IS BEFORE keeps its ValidateTimeBefore AST shape (additive-only)"
        "WS-EXPIRY"
        (match stricts with [ id ] -> id | _ -> "<missing>")
  | Error err ->
      assert_failure (Cabol_parser.Parse.format_error err)


(* ------------------------------------------------------------------ *)
(* M-C gap-closure codegen probes (WO-M-C): the arithmetic operators   *)
(* reach the UPLC builtin layer.                                       *)
(*                                                                     *)
(* Each probe compiles a minimal contract through parse -> CPS ->      *)
(* generate_validator_program_with_field_info (the direct codegen      *)
(* entry) and walks the term for the expected builtin:                 *)
(*   *  -> multiplyInteger   /  -> quotientInteger   MOD -> modInteger *)
(* (Sign semantics and the zero-divisor fail-closed law are pinned on  *)
(* the CEK in test_call_cps.ml; the parse-level checks are in          *)
(* test_call_statement.ml.)                                            *)
(* ------------------------------------------------------------------ *)

let contains_builtin target term =
  let rec walk = function
    | Uplc_ast.TLocated (_, t) -> walk t
    | Uplc_ast.Builtin b -> b = target
    | Uplc_ast.Var _ | Uplc_ast.Constant _ | Uplc_ast.Error -> false
    | Uplc_ast.Delay t | Uplc_ast.Force t -> walk t
    | Uplc_ast.Lambda (_, t) -> walk t
    | Uplc_ast.Apply (f, x) -> walk f || walk x
    | Uplc_ast.Constr (_, fs) -> List.exists walk fs
    | Uplc_ast.Case (c, bs) -> walk c || List.exists walk bs
  in
  walk term

let mc_codegen_builtin target computation =
  let source =
    Printf.sprintf
      {|
IDENTIFICATION DIVISION.
CONTRACT-ID. MC-ARITH-CODEGEN.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-OUT PIC S9(18) USAGE COMP-5 VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 FILLER PIC X(1).
05 SCRIPT-INFO.
10 D.
   15 D-N PIC S9(18) USAGE COMP-5.
   15 D-D PIC S9(18) USAGE COMP-5.

PROCEDURE DIVISION.
MAIN.
    COMPUTE WS-OUT = %s.
    ACCEPT.

END CONTRACT MC-ARITH-CODEGEN.
|}
      computation
  in
  match Cabol_parser.Parse.parse_string source with
  | Ok ast ->
      let cps = Cir_fixture.lower ast in
      let field_info = Cabol_cps.Field_analysis.collect_field_info ast in
      let program =
        Cabol_uplc.Codegen_textual.generate_validator_program_with_field_info
          field_info cps.params cps.body
      in
      assert_bool
        (Printf.sprintf "COMPUTE WS-OUT = %s should emit the expected builtin"
           computation)
        (contains_builtin target program.term)
  | Error err -> assert_failure (Cabol_parser.Parse.format_error err)

let test_mc_multiply_glyph_codegen _ =
  mc_codegen_builtin Uplc_ast.MultiplyInteger "D-N * D-D"

let test_mc_divide_glyph_codegen _ =
  mc_codegen_builtin Uplc_ast.QuotientInteger "D-N / D-D"

let test_mc_word_mod_codegen _ =
  mc_codegen_builtin Uplc_ast.ModInteger "D-N MOD D-D"

(* The word form must reach codegen from inside an IF condition too. *)
let test_mc_word_mod_in_condition_codegen _ =
  let source = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. MC-MOD-COND.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 FILLER PIC X(1).
05 SCRIPT-INFO.
10 D.
   15 D-N PIC S9(18) USAGE COMP-5.

PROCEDURE DIVISION.
MAIN.
    IF D-N MOD 2 IS NOT EQUAL TO 0
       REJECT BECAUSE "odd"
    END-IF.
    ACCEPT.

END CONTRACT MC-MOD-COND.
|}
  in
  match Cabol_parser.Parse.parse_string source with
  | Ok ast ->
      let cps = Cir_fixture.lower ast in
      let field_info = Cabol_cps.Field_analysis.collect_field_info ast in
      let program =
        Cabol_uplc.Codegen_textual.generate_validator_program_with_field_info
          field_info cps.params cps.body
      in
      assert_bool "IF D-N MOD 2 condition should emit modInteger"
        (contains_builtin Uplc_ast.ModInteger program.term)
  | Error err -> assert_failure (Cabol_parser.Parse.format_error err)

(* ------------------------------------------------------------------ *)
(* CU-130 (residual-closure R1, 2026-10-07): integer-literal range     *)
(* law. The INTEGER_LITERAL token carries a 63-bit host int; a digit   *)
(* run beyond the bound is refused by the lexer with a located         *)
(* CABOL-LEXICAL-ERROR that names the +/- (2^62-1) boundary — never    *)
(* the uncaught int_of_string Failure the CU-130 corpus artifact hit   *)
(* at `MOVE 9223372036854775807 TO WS-MAX-LQ-CAP` (src/parser/lexer.mll). *)
(* In-range literals keep their exact values through to the compiled   *)
(* UPLC constant.                                                      *)
(* ------------------------------------------------------------------ *)

(* Minimal contract carrying one MOVE of the literal under test. The
   MOVE sits on line 13, the literal's first character at 0-based
   column 9 (4 spaces + "MOVE "). *)
let cd_int_probe literal =
  Printf.sprintf
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. CD-INT-LITERAL.
ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
DATA DIVISION.
WORKING-STORAGE SECTION.
01 WS-REC.
   05 WS-X PIC S9(18) USAGE COMP-5 VALUE 0.
PROCEDURE DIVISION.
MAIN.
    MOVE %s TO WS-X
    ACCEPT.
END CONTRACT CD-INT-LITERAL.
|}
    literal

let message_contains ~what haystack needle =
  assert_bool
    (Printf.sprintf "diagnostic %s must contain %s (got: %s)" what needle
       haystack)
    (try
       ignore (Str.search_forward (Str.regexp_string needle) haystack 0);
       true
     with Not_found -> false)

(* A literal beyond +/- (2^62-1) must produce a located
   CABOL-LEXICAL-ERROR on the literal (line 13, column 9), naming the
   exact digit run, the boundary, and the datum/redeemer alternate —
   and parse_string must return an Error result, never raise. *)
let assert_int_literal_refused literal =
  match Cabol_parser.Parse.parse_string (cd_int_probe literal) with
  | Ok _ ->
      assert_failure
        (Printf.sprintf
           "integer literal %s is out of range and must be refused, but \
            the parse succeeded" literal)
  | Error err ->
      assert_equal
        ~printer:(function
          | Some c -> c
          | None -> "none")
        (Some "CABOL-LEXICAL-ERROR")
        err.diagnostic_code;
      assert_equal ~printer:string_of_int 13 err.line;
      assert_equal ~printer:string_of_int 9 err.column;
      message_contains ~what:"literal" err.message ("literal " ^ literal);
      message_contains ~what:"bound" err.message "4611686018427387903";
      message_contains ~what:"alternate" err.message
        "datum/redeemer operand"

(* The exact CU-130 literal (Spectrum Finance maxLqCap, 2^63-1): the
   regression input of the defect — refused with a located diagnostic,
   not the bare "int_of_string" crash. *)
let test_integer_literal_cu130_located_refusal _ =
  assert_int_literal_refused "9223372036854775807"

(* Negative overflow through the lexer's [ '-' digits ] literal rule. *)
let test_integer_literal_negative_overflow_located_refusal _ =
  assert_int_literal_refused "-9223372036854775807"

(* First out-of-range values on each side of the symmetric bound. *)
let test_integer_literal_range_boundaries_located_refusal _ =
  assert_int_literal_refused "4611686018427387904";
  assert_int_literal_refused "-4611686018427387904"

(* Underscore digit separators must not dodge the bound. *)
let test_integer_literal_separated_overflow_located_refusal _ =
  assert_int_literal_refused "9_223_372_036_854_775_807"

(* Value-level: the in-range boundary literals ±(2^62-1) keep their
   exact values all the way into the compiled UPLC constant. *)
let assert_int_literal_compiles_to_constant literal constant =
  match Cabol_parser.Parse.parse_string (cd_int_probe literal) with
  | Error err -> assert_failure (Cabol_parser.Parse.format_error err)
  | Ok ast ->
      let cps = Cir_fixture.lower ast in
      let field_info = Cabol_cps.Field_analysis.collect_field_info ast in
      let program =
        Cabol_uplc.Codegen_textual.generate_validator_program_with_field_info
          field_info cps.params cps.body
      in
      message_contains
        ~what:"compiled UPLC constant"
        (Cabol_uplc.Uplc_pp.string_of_term program.term)
        ("(con integer " ^ constant ^ ")")

let test_integer_literal_boundary_values_compile_exact _ =
  assert_int_literal_compiles_to_constant "4611686018427387903"
    "4611686018427387903";
  assert_int_literal_compiles_to_constant "-4611686018427387903"
    "-4611686018427387903"

(* CU-130 same-class guard: a picture repetition count beyond the
   63-bit bound is a located Transform_error, not an uncaught
   int_of_string Failure (src/cps/transform.ml, check_pic_value_mismatch). *)
let test_pic_repetition_overflow_located_refusal _ =
  let source =
    Printf.sprintf
      {|
IDENTIFICATION DIVISION.
CONTRACT-ID. CD-PIC-COUNT.
ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
DATA DIVISION.
WORKING-STORAGE SECTION.
01 WS-REC.
   05 WS-F PIC X(%s) VALUE "a".
PROCEDURE DIVISION.
MAIN.
    ACCEPT.
END CONTRACT CD-PIC-COUNT.
|}
      "99999999999999999999"
  in
  match Cabol_parser.Parse.parse_string source with
  | Error err -> assert_failure (Cabol_parser.Parse.format_error err)
  | Ok ast ->
      try
        ignore (Cir_fixture.lower ast);
        assert_failure
          "PIC X(99999999999999999999) repetition count is out of range \
           and must be refused, but the transform succeeded"
      with
      | Cabol_cps.Transform_error.Error
          (Cabol_cps.Transform_error.Located (_, msg)) ->
          message_contains ~what:"form" msg
            "repetition count is out of range";
          message_contains ~what:"bound" msg "4611686018427387903"
      | Cabol_cps.Transform_error.Error _ ->
          assert_failure
            "expected the located repetition-count refusal, got another \
             Transform_error"
      | Failure _ ->
          assert_failure
            "PIC repetition overflow still crashes with an uncaught \
             int_of_string Failure instead of a located Transform_error"


(* ------------------------------------------------------------------ *)
(*  R4-P1/cabol — SCRIPT-PARAMETERS SECTION diagnostics (CBL-41,       *)
(*  lane R4P1C). The spelling admits exactly `LEVEL NAME USAGE DATA.`; *)
(*  every malformation is a located, code-carrying parse refusal.      *)
(* ------------------------------------------------------------------ *)

let sp_parse source =
  Cabol_parser.Parse.parse_string ~filename:"sp_diag.cabol" source

let sp_expect_refusal ~what ~code ~line ?(col = 3) source =
  match sp_parse source with
  | Ok _ ->
      assert_failure
        (Printf.sprintf "%s: expected %s refusal, got a parse" what code)
  | Error err ->
      assert_equal ~msg:(Printf.sprintf "%s: diagnostic code" what)
        (Some code) err.Cabol_parser.Parse.diagnostic_code;
      assert_equal ~msg:(Printf.sprintf "%s: located line" what) line
        err.Cabol_parser.Parse.line;
      assert_equal ~msg:(Printf.sprintf "%s: located column" what) col
        err.Cabol_parser.Parse.column

(* The base fixture body shared by the malformation cases below: the
   entry under test is on source line 9. *)
let sp_program_with entry_lines =
  Printf.sprintf
    {|IDENTIFICATION DIVISION.
CONTRACT-ID. SP-DIAG.
SCRIPT-PURPOSE. SPENDING.
ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
COMPILER-TARGET. CARDANO-UPLC-V3.
DATA DIVISION.
SCRIPT-PARAMETERS SECTION.
%s
WORKING-STORAGE SECTION.
01 WS-KEEPER USAGE DATA.
LINKAGE SECTION.
01 SCRIPT-CONTEXT USAGE DATA TAG 0.
   02 TX-INFO USAGE DATA TAG 0.
      03 SP-TXINFO-FIELDS USAGE DATA.
   02 REDEEMER USAGE DATA.
   02 SPENDING-INFO USAGE DATA TAG SPENDING.
      03 FILLER USAGE DATA.
      03 SP-VESTING USAGE DATA TAG 0 OPTIONAL.
         04 BENEFICIARY PIC X(28) USAGE PAYMENT-KEY-HASH.
PROCEDURE DIVISION USING SCRIPT-CONTEXT.
CLAIM.
    ACCEPT.
END CONTRACT SP-DIAG.
|}
    entry_lines

let test_sp_params_carries_names_and_locations _ =
  match sp_parse (sp_program_with "05 FEE-THRESHOLD USAGE DATA.") with
  | Error err -> assert_failure (Cabol_parser.Parse.format_error err)
  | Ok ast ->
      assert_equal ~msg:"declared names in order"
        [ "FEE-THRESHOLD" ]
        (List.map fst ast.Cabol_common.Ast.script_parameters);
      (match ast.Cabol_common.Ast.script_parameters with
       | [ (_, loc) ] ->
           assert_equal ~msg:"entry line recorded" 9 loc.line_start;
           assert_equal ~msg:"entry column recorded (the name)" 3
             loc.col_start
       | other ->
           assert_failure
             (Printf.sprintf "expected one declaration, got %d entries"
                (List.length other)))

let test_sp_params_additive_empty_by_default _ =
  (* A locked-surface-shaped program without the section carries []. *)
  match
    sp_parse
      {|IDENTIFICATION DIVISION.
CONTRACT-ID. SP-NONE.
ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
COMPILER-TARGET. CARDANO-UPLC-V3.
DATA DIVISION.
LINKAGE SECTION.
01 SCRIPT-CONTEXT USAGE DATA TAG 0.
PROCEDURE DIVISION USING SCRIPT-CONTEXT.
CLAIM.
    ACCEPT.
END CONTRACT SP-NONE.
|}
  with
  | Error err -> assert_failure (Cabol_parser.Parse.format_error err)
  | Ok ast ->
      assert_equal ~msg:"no section → no declarations" []
        ast.Cabol_common.Ast.script_parameters

let test_sp_value_clause_refused_located _ =
  sp_expect_refusal ~what:"VALUE clause" ~code:"PARSE-043" ~line:9
    (sp_program_with "05 FEE-THRESHOLD USAGE DATA VALUE 42.")

let test_sp_pic_clause_refused_located _ =
  sp_expect_refusal ~what:"PIC clause" ~code:"PARSE-043" ~line:9
    (sp_program_with "05 FEE-THRESHOLD PIC 9(4) USAGE DATA.")

let test_sp_occurs_clause_refused_located _ =
  sp_expect_refusal ~what:"OCCURS clause" ~code:"PARSE-043" ~line:9
    (sp_program_with "05 FEE-THRESHOLD USAGE DATA OCCURS 3 TIMES.")

let test_sp_subordinate_refused_located _ =
  sp_expect_refusal ~what:"subordinate entry" ~code:"PARSE-043" ~line:10
    ~col:10
    (sp_program_with
       "05 CONFIG USAGE DATA.\n       10 FIELD-A USAGE DATA.")

let test_sp_condition_name_refused_located _ =
  sp_expect_refusal ~what:"88-level entry" ~code:"PARSE-043" ~line:9 ~col:0
    (sp_program_with "88 FEE-FLAG VALUE IS 1.")

let test_sp_duplicate_name_refused_located _ =
  sp_expect_refusal ~what:"duplicate declaration" ~code:"PARSE-044" ~line:9
    (sp_program_with
       "05 FEE-THRESHOLD USAGE DATA.\n       05 FEE-THRESHOLD USAGE DATA.")

let test_sp_ws_collision_refused_located _ =
  sp_expect_refusal ~what:"WORKING-STORAGE collision" ~code:"PARSE-044"
    ~line:9
    (sp_program_with "05 WS-KEEPER USAGE DATA.")

let test_sp_linkage_collision_refused_located _ =
  sp_expect_refusal ~what:"LINKAGE field collision" ~code:"PARSE-044"
    ~line:9
    (sp_program_with "05 REDEEMER USAGE DATA.")

let test_sp_reserved_ctx_name_refused_located _ =
  sp_expect_refusal ~what:"reserved CTX name" ~code:"PARSE-044" ~line:9
    (sp_program_with "05 CTX USAGE DATA.")

let test_sp_reserved_current_prefix_refused_located _ =
  sp_expect_refusal ~what:"reserved CURRENT- prefix" ~code:"PARSE-044"
    ~line:9
    (sp_program_with "05 CURRENT-POLICY-ID USAGE DATA.")

let test_sp_empty_section_refused_located _ =
  sp_expect_refusal ~what:"empty section" ~code:"PARSE-046" ~line:8 ~col:0
    (sp_program_with "")

let test_sp_header_typo_refused_located _ =
  (* A different identifier in the section-header slot is a located
     PARSE-001 naming the exact expected keyword. *)
  match
    sp_parse
      (Str.global_replace
         (Str.regexp_string "SCRIPT-PARAMETERS SECTION.")
         "SCRIPT-PARAMTER SECTION."
         (sp_program_with "05 FEE-THRESHOLD USAGE DATA."))
  with
  | Ok _ -> assert_failure "a SCRIPT-PARAMETER typo must not parse"
  | Error err ->
      assert_equal ~msg:"typo: diagnostic code"
        (Some "PARSE-001") err.Cabol_parser.Parse.diagnostic_code;
      assert_bool "typo names the expected keyword"
        (try
           ignore
             (Str.search_forward
                (Str.regexp_string "Expected SCRIPT-PARAMETERS")
                (Cabol_parser.Parse.format_error err) 0);
           true
         with Not_found -> false)

let test_sp_midnight_target_refused_located _ =
  sp_expect_refusal ~what:"Midnight target" ~code:"PARSE-045" ~line:9 ~col:3
    (Str.global_replace
       (Str.regexp_string "COMPILER-TARGET. CARDANO-UPLC-V3.")
       "COMPILER-TARGET. MIDNIGHT-ZKIR-V1."
       (sp_program_with "05 FEE-THRESHOLD USAGE DATA."))

let test_sp_write_to_param_refused_located _ =
  (* The write guard is a lowering-time refusal at the statement. *)
  let source =
    Str.global_replace
      (Str.regexp_string "CLAIM.\n    ACCEPT.")
      "CLAIM.\n    MOVE 7 TO FEE-THRESHOLD."
      (sp_program_with "05 FEE-THRESHOLD USAGE DATA.")
  in
  match sp_parse source with
  | Error err -> assert_failure (Cabol_parser.Parse.format_error err)
  | Ok ast -> (
          try
            ignore (Cir_fixture.lower ast);
            assert_failure "a MOVE into a parameter must be refused"
          with
          | Cabol_cps.Transform_error.Error
              (Cabol_cps.Transform_error.Located (Some loc, msg)) ->
              assert_bool "refusal names the compile-time-constant law"
                (try
                   ignore
                     (Str.search_forward
                        (Str.regexp_string "compile-time constant")
                        msg 0);
                   true
                 with Not_found -> false);
              assert_bool "refusal names SUB-PARAM-1"
                (try
                   ignore
                     (Str.search_forward (Str.regexp_string "SUB-PARAM-1") msg 0);
                   true
                 with Not_found -> false);
              assert_bool "refusal is located at the MOVE statement"
                (loc.line_start = 23 && loc.col_start = 4)
          | Cabol_cps.Transform_error.Error _ ->
              assert_failure "expected a located Transform_error")

(* Fix round, R4-P1 review finding 2: the write guard covers INSPECT
   REPLACING targets, INSPECT TALLYING counters and CALL … RETURNING
   receivers — all three lower to a TLet that would rebind the
   parameter's binder, so a procedure could write a compile-time
   constant through these spellings. Reads stay legal. *)
let sp_expect_write_refused ~what statement_text =
  let source =
    Str.global_replace
      (Str.regexp_string "CLAIM.\n    ACCEPT.")
      ("CLAIM.\n    " ^ statement_text)
      (sp_program_with "05 FEE-THRESHOLD USAGE DATA.")
  in
  match sp_parse source with
  | Error err -> assert_failure (Cabol_parser.Parse.format_error err)
  | Ok ast -> (
          try
            ignore (Cir_fixture.lower ast);
            assert_failure
              (Printf.sprintf "a %s into a parameter must be refused" what)
          with
          | Cabol_cps.Transform_error.Error
              (Cabol_cps.Transform_error.Located (Some loc, msg)) ->
              assert_bool "refusal names the compile-time-constant law"
                (try
                   ignore
                     (Str.search_forward
                        (Str.regexp_string "compile-time constant")
                        msg 0);
                   true
                 with Not_found -> false);
              assert_bool "refusal names SUB-PARAM-1"
                (try
                   ignore
                     (Str.search_forward (Str.regexp_string "SUB-PARAM-1")
                        msg 0);
                   true
                 with Not_found -> false);
              assert_bool
                (Printf.sprintf "refusal is located at the %s statement" what)
                (loc.line_start = 23 && loc.col_start = 4)
          | Cabol_cps.Transform_error.Error _ ->
              assert_failure "expected a located Transform_error")

let test_sp_inspect_replacing_write_refused_located _ =
  sp_expect_write_refused ~what:"INSPECT REPLACING"
    {|INSPECT FEE-THRESHOLD REPLACING ALL "X" BY "Y".|}

let test_sp_inspect_tallying_write_refused_located _ =
  (* The TALLYING COUNTER is the write; the inspected item (TX-INFO)
     and the FOR operand (REDEEMER) are reads and stay legal. *)
  sp_expect_write_refused ~what:"INSPECT TALLYING"
    "INSPECT TX-INFO TALLYING FEE-THRESHOLD FOR REDEEMER."

let test_sp_call_returning_write_refused_located _ =
  sp_expect_write_refused ~what:"CALL RETURNING"
    {|CALL "data-equals" USING FEE-THRESHOLD 42 RETURNING FEE-THRESHOLD.|}

let suite =
  "CABOL Tests" >::: [
    "basic parse" >:: test_basic_parse;
    "CPS transform" >:: test_cps_transform;
    "compiler target cardano parse" >:: test_compiler_target_cardano_parse;
    "compiler target midnight parse" >:: test_compiler_target_midnight_parse;
    "compiler target required" >:: test_compiler_target_required;
    "compiler target rejects plutus uplc alias"
    >:: test_compiler_target_rejects_plutus_uplc_alias;
    "midnight disclose alias parse" >:: test_midnight_disclose_alias_parse;
    "midnight disclose from rejected" >:: test_midnight_disclose_from_rejected;
    "midnight arithmetic disclosure parse"
    >:: test_midnight_arithmetic_disclosure_parse;
    "midnight boolean value initializer parse"
    >:: test_midnight_boolean_value_initializer_parse;
    "midnight reject transaction requires code"
    >:: test_midnight_reject_transaction_requires_code;
    "cardano low-values initializer compiles"
    >:: test_cardano_low_values_initializer_compiles;
    "reference input script hash binding" >:: test_reference_input_script_hash_binding;
    "reference input script hash literal regression" >:: test_reference_input_script_hash_literal_regression;
    "current policy id byte compare unwraps both operands"
    >:: test_current_policy_id_byte_compare_unwraps_both_operands;
    "current spending utxo compare uses equalsData"
    >:: test_current_spending_utxo_compare_uses_equals_data;
    "CPS optimizer preserves select binding"
    >:: test_cps_optimizer_preserves_select_binding;
    "FILLER TxInfo still binds VALIDATE TIME-RANGE"
    >:: test_filler_txinfo_time_range_compiles;
    "I-C own-script identity surface compiles"
    >:: test_ic_own_script_identity_surface_compiles;
    "I-C own-script identity rejects unsupported purpose, located"
    >:: test_ic_own_script_identity_purpose_reject_located;
    "CO omission probe lowers the Constr-tag presence check"
    >:: test_co_omitted_probe_lowers_constr_tag_check;
    "CO IS OMITTED on a non-Data field is a located refusal"
    >:: test_co_omitted_wrong_usage_located_refusal;
    "CO IS OMITTED on an OCCURS field is a located refusal"
    >:: test_co_omitted_occurs_located_refusal;
    "CO IS OMITTED on the argument record itself is a located refusal"
    >:: test_co_omitted_record_itself_located_refusal;
    "CO IS NOT OMITTED on the TX-INFO root is a located refusal"
    >:: test_co_omitted_txinfo_root_located_refusal;
    "CO IS OMITTED on the REDEEMER root is a located refusal"
    >:: test_co_omitted_redeemer_root_located_refusal;
    "CO IS OMITTED on an unknown name stays UndefinedCondition"
    >:: test_co_omitted_unknown_name_undefined_condition;
    "CO declared 88 OMITTED keeps the condition-name path"
    >:: test_co_declared_88_omitted_keeps_condition_name_path;
    "T-C inclusive fence desugars to the fence CALL primitive"
    >:: test_tc_at_or_before_desugars_to_fence_call;
    "T-C strict IS BEFORE keeps its ValidateStmt shape"
    >:: test_tc_strict_before_keeps_validate_stmt_shape;
    "M-C multiply glyph emits multiplyInteger" >:: test_mc_multiply_glyph_codegen;
    "M-C divide glyph emits quotientInteger" >:: test_mc_divide_glyph_codegen;
    "M-C word MOD emits modInteger" >:: test_mc_word_mod_codegen;
    "M-C word MOD in IF condition emits modInteger"
    >:: test_mc_word_mod_in_condition_codegen;
    "XR rewarding boundary surface compiles"
    >:: test_xr_rewarding_boundary_surface_compiles;
    "XR reward-credential wrong purpose is a located reject"
    >:: test_xr_reward_credential_wrong_purpose_reject_located;
    "MC minting boundary surface compiles"
    >:: test_mc_minting_boundary_surface_compiles;
    "MC CURRENT-POLICY-ID wrong purpose is a located reject"
    >:: test_mc_current_policy_id_wrong_purpose_reject_located;
    "CU-130 exact 2^63-1 literal is a located range refusal"
    >:: test_integer_literal_cu130_located_refusal;
    "CU-130 negative overflow is a located range refusal"
    >:: test_integer_literal_negative_overflow_located_refusal;
    "CU-130 first out-of-range values on both sides are located refusals"
    >:: test_integer_literal_range_boundaries_located_refusal;
    "CU-130 underscore separators cannot dodge the literal bound"
    >:: test_integer_literal_separated_overflow_located_refusal;
    "CU-130 in-range boundary literals compile to exact UPLC constants"
    >:: test_integer_literal_boundary_values_compile_exact;
    "CU-130 PIC repetition overflow is a located transform refusal"
    >:: test_pic_repetition_overflow_located_refusal;
    "SP declaration carries names and source locations"
    >:: test_sp_params_carries_names_and_locations;
    "SP no section means no declarations (additive default)"
    >:: test_sp_params_additive_empty_by_default;
    "SP VALUE clause is a located refusal" >:: test_sp_value_clause_refused_located;
    "SP PIC clause is a located refusal" >:: test_sp_pic_clause_refused_located;
    "SP OCCURS clause is a located refusal"
    >:: test_sp_occurs_clause_refused_located;
    "SP subordinate entry is a located refusal"
    >:: test_sp_subordinate_refused_located;
    "SP condition-name entry is a located refusal"
    >:: test_sp_condition_name_refused_located;
    "SP duplicate name is a located refusal"
    >:: test_sp_duplicate_name_refused_located;
    "SP WORKING-STORAGE collision is a located refusal"
    >:: test_sp_ws_collision_refused_located;
    "SP LINKAGE collision is a located refusal"
    >:: test_sp_linkage_collision_refused_located;
    "SP reserved CTX name is a located refusal"
    >:: test_sp_reserved_ctx_name_refused_located;
    "SP reserved CURRENT- prefix is a located refusal"
    >:: test_sp_reserved_current_prefix_refused_located;
    "SP empty section is a located refusal"
    >:: test_sp_empty_section_refused_located;
    "SP header typo is a located PARSE-001"
    >:: test_sp_header_typo_refused_located;
    "SP Midnight target is a located refusal"
    >:: test_sp_midnight_target_refused_located;
    "SP MOVE into a parameter is a located refusal"
    >:: test_sp_write_to_param_refused_located;
    "SP INSPECT REPLACING into a parameter is a located refusal"
    >:: test_sp_inspect_replacing_write_refused_located;
    "SP INSPECT TALLYING counter parameter is a located refusal"
    >:: test_sp_inspect_tallying_write_refused_located;
    "SP CALL RETURNING into a parameter is a located refusal"
    >:: test_sp_call_returning_write_refused_located;
  ]

let () = run_test_tt_main suite
