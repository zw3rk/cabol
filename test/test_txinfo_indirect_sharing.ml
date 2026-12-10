(** TxInfo indirect-rebinding disables preamble sharing
    (cabol-context-once round 2).

    The round-1 whole-program write scan recorded surface destinations
    and missed actual lowered writes: implicit SEARCH / SEARCH ALL
    indices ([<table>_IDX]), MOVE CORRESPONDING qualified targets
    ([<record>_q_<field>]), REDEFINES bases, and a preamble datum
    binding shadowing the TxInfo name. Each cell below is a reviewer
    round-2 probe: entry TxInfo range [1000,2000), EXPIRY 3000, then
    [VALIDATE TIME-RANGE IS BEFORE EXPIRY. ACCEPT.] after the
    rebinding. Each pins the baseline verdict and rejection kind, so
    a resurrected sharing bug fails here (pre-fix: 16 spurious
    accepts, 4 spurious accepts on late datums, 4 spurious check
    rejections on valid datums).

    Every scenario runs at checked/unchecked x O0/O3 through the
    reference CEK: 7 reviewer scenarios x 4 configurations = 28
    cells, plus 4 branch-precision scenarios (taken-arm writes stay
    legacy under discriminating redeemers) x 4 configurations = 16
    cells, plus 4 round-3 name-capture scenarios (case-distinct and
    exact-spelling collisions, promotion on and off) x 4
    configurations = 16 cells.

    CBL-57 (user decision 2026-10-24) made 20 of these cells illegal
    programs: redefines-window-root writes CORRUPT-DIGIT, which
    REDEFINES the LINKAGE item TX-INFO, and the four branch/evaluate
    taken-arm scenarios MOVE REDEEMER TO TX-INFO, a direct write to a
    LINKAGE item. Those 20 cells now pin the located CBL-57 compile
    refusal (rule code, written item, exact line:col) instead of an
    evaluator fault or a check rejection. The remaining
    rejection/fault cells are legal programs with no LINKAGE write
    and still reach the sharing check. *)

open OUnit2

module U = Cabol_uplc.Uplc_ast

let i n = U.I (Z.of_int n)
let constr tag fields = (U.Constr (Z.of_int tag, fields) : U.data)

(* Closure booleans are Data constrs: True = Constr 1, False = Constr 0. *)
let finite time = constr 1 [ i time ]
let bound extended closed = constr 0 [ extended; constr (if closed then 1 else 0) [] ]

(* Half-open [lower, upper): closed finite lower bound, open finite
   upper bound — the shape scripts/cost/contexts.py builds. *)
let interval_half_open lower upper =
  constr 0 [ bound (finite lower) true; bound (finite upper) false ]

let txinfo upper =
  let fields = List.init 16 (fun _ -> i 0) in
  let with_range =
    List.mapi (fun index field -> if index = 7 then interval_half_open 1000 upper else field) fields
  in
  constr 0 with_range

let tx_out_ref = constr 0 [ U.B (Bytes.make 32 '\000'); i 0 ]
let just datum = constr 0 [ datum ]
let spending_info datum = constr 1 [ tx_out_ref; just datum ]

(* The reviewer's vesting_claim-shaped datum: an inline datum, not a
   TxInfo, so reading the shadowed root faults at TailList. *)
let probe_datum = constr 0 [ U.B (Bytes.make 28 'b'); i 1000 ]

let script_context_datum entry_upper datum =
  constr 0 [ txinfo entry_upper; i 0; spending_info datum ]

(* Reviewer scan shape: the redeemer slot carries a TxInfo while the
   datum is the vesting_claim inline datum. *)
let script_context_redeemer entry_upper redeemer =
  constr 0 [ txinfo entry_upper; redeemer; spending_info probe_datum ]

let search_source = {|
       IDENTIFICATION DIVISION.
       CONTRACT-ID. REBOUND-TXINFO.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       77 EXPIRY PIC S9(18) USAGE COMP-5 VALUE 3000.
       01 WS-TABLE.
          05 NUMS PIC 9(5) OCCURS 1 TIMES VALUE ZERO.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
          05 NUMS_IDX USAGE DATA.
          05 REDEEMER USAGE DATA.
          05 SCRIPT-INFO USAGE DATA.
       PROCEDURE DIVISION USING SCRIPT-CONTEXT.
       MAIN.
           SEARCH NUMS
               WHEN 1 = 1
                   CONTINUE
           END-SEARCH.
           VALIDATE TIME-RANGE IS BEFORE EXPIRY.
           ACCEPT.
       END CONTRACT REBOUND-TXINFO.
|}

let search_all_source = {|
       IDENTIFICATION DIVISION.
       CONTRACT-ID. REBOUND-TXINFO.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       77 EXPIRY PIC S9(18) USAGE COMP-5 VALUE 3000.
       01 WS-TABLE.
          05 NUMS PIC 9(5) OCCURS 1 TIMES VALUE ZERO.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
          05 NUMS_IDX USAGE DATA.
          05 REDEEMER USAGE DATA.
          05 SCRIPT-INFO USAGE DATA.
       PROCEDURE DIVISION USING SCRIPT-CONTEXT.
       MAIN.
           SEARCH ALL NUMS
               WHEN 1 = 1
                   CONTINUE
           END-SEARCH.
           VALIDATE TIME-RANGE IS BEFORE EXPIRY.
           ACCEPT.
       END CONTRACT REBOUND-TXINFO.
|}

let move_corresponding_source = {|
       IDENTIFICATION DIVISION.
       CONTRACT-ID. REBOUND-TXINFO.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       77 EXPIRY PIC S9(18) USAGE COMP-5 VALUE 3000.
       01 SRC.
          05 F PIC 9 VALUE 0.
       01 DST.
          05 F PIC 9 VALUE 0.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
          05 DST_q_F USAGE DATA.
          05 REDEEMER USAGE DATA.
          05 SCRIPT-INFO USAGE DATA.
       PROCEDURE DIVISION USING SCRIPT-CONTEXT.
       MAIN.
           MOVE CORRESPONDING SRC TO DST.
           VALIDATE TIME-RANGE IS BEFORE EXPIRY.
           ACCEPT.
       END CONTRACT REBOUND-TXINFO.
|}

let redefines_window_source = {|
       IDENTIFICATION DIVISION.
       CONTRACT-ID. REBOUND-TXINFO.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       77 EXPIRY PIC S9(18) USAGE COMP-5 VALUE 3000.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
          05 TX-INFO PIC 9 USAGE DATA.
          05 REDEEMER USAGE DATA.
          05 SCRIPT-INFO USAGE DATA.
          05 OVERLAY REDEFINES TX-INFO.
             10 PREFIX-DIGIT PIC 9.
             10 CORRUPT-DIGIT PIC 9.
       PROCEDURE DIVISION USING SCRIPT-CONTEXT.
       MAIN.
           MOVE 0 TO CORRUPT-DIGIT.
           VALIDATE TIME-RANGE IS BEFORE EXPIRY.
           ACCEPT.
       END CONTRACT REBOUND-TXINFO.
|}

let branch_then_source = {|
       IDENTIFICATION DIVISION.
       CONTRACT-ID. REBOUND-TXINFO.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       77 EXPIRY PIC S9(18) USAGE COMP-5 VALUE 3000.
       77 COUNT-I PIC 9(4) VALUE 0.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
          05 TX-INFO USAGE DATA.
          05 REDEEMER USAGE DATA.
          05 SCRIPT-INFO USAGE DATA.
       PROCEDURE DIVISION USING SCRIPT-CONTEXT.
       MAIN.
           IF 1 = 1
               MOVE REDEEMER TO TX-INFO
           END-IF.
           VALIDATE TIME-RANGE IS BEFORE EXPIRY.
           ACCEPT.
       END CONTRACT REBOUND-TXINFO.
|}

let ordinary_evaluate_source = {|
       IDENTIFICATION DIVISION.
       CONTRACT-ID. REBOUND-TXINFO.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       77 EXPIRY PIC S9(18) USAGE COMP-5 VALUE 3000.
       77 COUNT-I PIC 9(4) VALUE 0.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
          05 TX-INFO USAGE DATA.
          05 REDEEMER USAGE DATA.
          05 SCRIPT-INFO USAGE DATA.
       PROCEDURE DIVISION USING SCRIPT-CONTEXT.
       MAIN.
           EVALUATE COUNT-I WHEN 0 MOVE REDEEMER TO TX-INFO WHEN OTHER CONTINUE END-EVALUATE.
           VALIDATE TIME-RANGE IS BEFORE EXPIRY.
           ACCEPT.
       END CONTRACT REBOUND-TXINFO.
|}

let payload_source = {|
       IDENTIFICATION DIVISION.
       CONTRACT-ID. REBOUND-TXINFO.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       77 EXPIRY PIC S9(18) USAGE COMP-5 VALUE 3000.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
          05 TX-INFO USAGE DATA.
          05 REDEEMER USAGE DATA.
          05 SCRIPT-INFO.
             10 TX-INFO USAGE DATA.
       PROCEDURE DIVISION USING SCRIPT-CONTEXT.
       MAIN.
           VALIDATE TIME-RANGE IS BEFORE EXPIRY.
           ACCEPT.
       END CONTRACT REBOUND-TXINFO.
|}

(** Round-3 name-capture cells (REVIEW-R3 F1a/F1b): the reviewer's
    capture reproducers verbatim. No TxInfo write and no branch
    ambiguity; entry range [1000,2000), expiry 3000, so every cell
    accepts. Pre-fix the case-distinct spelling faulted (the sharing
    substitution rewrote the WS integer together with the generated
    field list) and the exact spelling faulted (the generated decode
    binder shadowed the WS integer). *)

let capture_upper_source = {|
       IDENTIFICATION DIVISION.
       CONTRACT-ID. REBOUND-TXINFO.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       77 TXFIELDS_28 PIC S9(18) USAGE COMP-5 VALUE 3000.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
          05 TX-INFO USAGE DATA.
          05 REDEEMER USAGE DATA.
          05 SCRIPT-INFO USAGE DATA.
       PROCEDURE DIVISION USING SCRIPT-CONTEXT.
       MAIN.
           VALIDATE TIME-RANGE IS BEFORE TXFIELDS_28.
           ACCEPT.
       END CONTRACT REBOUND-TXINFO.
|}

let capture_lower_source = {|
       IDENTIFICATION DIVISION.
       CONTRACT-ID. REBOUND-TXINFO.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       77 txfields_28 PIC S9(18) USAGE COMP-5 VALUE 3000.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
          05 TX-INFO USAGE DATA.
          05 REDEEMER USAGE DATA.
          05 SCRIPT-INFO USAGE DATA.
       PROCEDURE DIVISION USING SCRIPT-CONTEXT.
       MAIN.
           VALIDATE TIME-RANGE IS BEFORE txfields_28.
           ACCEPT.
       END CONTRACT REBOUND-TXINFO.
|}

(** Promotion-disabled controls: rebinding the shared field-list name
    before the read keeps the legacy decode. Both spellings accept;
    the exact spelling faulted pre-fix even with promotion off. *)

let capture_disabled_upper_source = {|
       IDENTIFICATION DIVISION.
       CONTRACT-ID. REBOUND-TXINFO.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       77 TXFIELDS_28 PIC S9(18) USAGE COMP-5 VALUE 3000.
       77 v3_txinfo_fields PIC 9 VALUE 0.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
          05 TX-INFO USAGE DATA.
          05 REDEEMER USAGE DATA.
          05 SCRIPT-INFO USAGE DATA.
       PROCEDURE DIVISION USING SCRIPT-CONTEXT.
       MAIN.
           MOVE 0 TO v3_txinfo_fields.
           VALIDATE TIME-RANGE IS BEFORE TXFIELDS_28.
           ACCEPT.
       END CONTRACT REBOUND-TXINFO.
|}

let capture_disabled_lower_source = {|
       IDENTIFICATION DIVISION.
       CONTRACT-ID. REBOUND-TXINFO.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       77 txfields_28 PIC S9(18) USAGE COMP-5 VALUE 3000.
       77 v3_txinfo_fields PIC 9 VALUE 0.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
          05 TX-INFO USAGE DATA.
          05 REDEEMER USAGE DATA.
          05 SCRIPT-INFO USAGE DATA.
       PROCEDURE DIVISION USING SCRIPT-CONTEXT.
       MAIN.
           MOVE 0 TO v3_txinfo_fields.
           VALIDATE TIME-RANGE IS BEFORE txfields_28.
           ACCEPT.
       END CONTRACT REBOUND-TXINFO.
|}

type outcome =
  | Accept
  | Reject of string
  | Compile_failed of string
  | Unsupported of string

type config = {
  label : string;
  check_cli : Cabol_common.Check_policy.cli;
  opt : Cabol_common.Optimization_level.t;
}

let checked_cli = Cabol_common.Check_policy.empty_cli

let unchecked_cli =
  {
    Cabol_common.Check_policy.empty_cli with
    unchecked = [ Cabol_common.Check_policy.Ledger_context ];
  }

let configs =
  [
    {
      label = "checked-O0";
      check_cli = checked_cli;
      opt = Cabol_common.Optimization_level.O0;
    };
    {
      label = "checked-O3";
      check_cli = checked_cli;
      opt = Cabol_common.Optimization_level.O3;
    };
    {
      label = "unchecked-O0";
      check_cli = unchecked_cli;
      opt = Cabol_common.Optimization_level.O0;
    };
    {
      label = "unchecked-O3";
      check_cli = unchecked_cli;
      opt = Cabol_common.Optimization_level.O3;
    };
  ]

let eval_source config source context =
  match Cabol_parser.Parse.parse_string ~filename:"indirect_txinfo.cabol" source with
  | Error err -> Compile_failed ("parse: " ^ Cabol_parser.Parse.format_error err)
  | Ok ast -> (
      try
        let cps_prog = Cabol_cps.Transform.transform_program ~check_cli:config.check_cli ast in
        let field_info = Cabol_cps.Field_analysis.analyze_program ast cps_prog in
        let input : Cabol_backend.Backend_input.t =
          { program = cps_prog;
            source_files = [];
            field_strategy = Cabol_backend.Backend_input.Cabol_fields field_info;
            language_id = "cabol";
            language_version = "0.0.0";
            purpose = None;
            source_map_locs = None }
        in
        let backend_config =
          { (Cabol_backend.Backend_config.default ()) with optimization = config.opt }
        in
        match
          (Cabol_backend.Compile.compile_from_cps backend_config input).artifacts
        with
        | None -> Compile_failed "compile produced no artifacts"
        | Some arts -> (
            match Cabol_backend.Eval_reference.evaluate_validator_with_data arts context with
            | result when Cabol_backend.Eval_reference.is_unit_success result -> Accept
            | Cabol_backend.Eval_reference.Success _ -> Reject "non-unit success"
            | Cabol_backend.Eval_reference.Failure msg -> Reject msg
            | Cabol_backend.Eval_reference.Unsupported msg -> Unsupported msg)
      with Cabol_cps.Transform_error.Error e ->
        Compile_failed (Cabol_cps.Transform_error.to_string e))

let contains haystack needle =
  try
    ignore (Str.search_forward (Str.regexp_string needle) haystack 0);
    true
  with Not_found -> false

let expect_accept config ~scenario source context =
  let label = scenario ^ " " ^ config.label in
  match eval_source config source context with
  | Accept -> ()
  | Reject msg | Compile_failed msg | Unsupported msg ->
      assert_failure (Printf.sprintf "%s: expected accept, got %s" label msg)

(* The reference evaluator renders an explicit program rejection
   ([TError], the pluc `check` kind) as "error term" and a builtin
   fault (the pluc `evaluator` kind) with the builtin's message, so
   the two rejection kinds pin exactly. *)
let expect_check_reject config ~scenario source context =
  let label = scenario ^ " " ^ config.label in
  match eval_source config source context with
  | Reject "error term" -> ()
  | Reject msg ->
      assert_failure (Printf.sprintf "%s: expected check rejection, got fault %S" label msg)
  | Accept ->
      assert_failure (Printf.sprintf "%s: expected check rejection, got accept" label)
  | Compile_failed msg | Unsupported msg ->
      assert_failure (Printf.sprintf "%s: expected check rejection, got %s" label msg)

(* Decoding a rebound native integer as Data faults in UnConstrData;
   projecting a short datum list faults in TailList. Either way the
   fault must stay a fault and not masquerade as the program's
   explicit expiry check. *)
let expect_evaluator_fault config ~scenario ~builtin source context =
  let label = scenario ^ " " ^ config.label in
  match eval_source config source context with
  | Reject msg when contains msg builtin -> ()
  | Reject msg ->
      assert_failure (Printf.sprintf "%s: expected evaluator fault, got %S" label msg)
  | Accept ->
      assert_failure (Printf.sprintf "%s: expected evaluator fault, got accept" label)
  | Compile_failed msg | Unsupported msg ->
      assert_failure (Printf.sprintf "%s: expected evaluator fault, got %s" label msg)

(* CBL-57 (user decision 2026-10-24): a procedure write to a LINKAGE
   item is a located compile error, so these scenarios never reach
   evaluation. Pin the rule code, the written item phrase, and the
   exact line:col of the refusal. *)
let expect_cbl57_refusal config ~scenario ~item ~loc source context =
  let label = scenario ^ " " ^ config.label in
  match eval_source config source context with
  | Compile_failed msg
    when contains msg "[CBL-57]" && contains msg item && contains msg loc -> ()
  | Compile_failed msg ->
      assert_failure
        (Printf.sprintf "%s: expected [CBL-57] %s at %s, got %s" label item
           loc msg)
  | Reject msg | Unsupported msg ->
      assert_failure
        (Printf.sprintf "%s: expected [CBL-57] refusal, got %s" label msg)
  | Accept ->
      assert_failure
        (Printf.sprintf "%s: expected [CBL-57] refusal, got accept" label)

(* Entry range [1000,2000), redeemer Integer 0: the rebound root is a
   native integer, so the read faults instead of accepting on the
   entry range. *)
let fault_context = script_context_datum 2000 (i 0)

(* Entry range [1000,2000), expiry 3000: the predicate holds, so the
   round-3 capture cells accept. *)
let accept_context = script_context_datum 2000 (i 0)

let test_scenario ~scenario source context expect =
  List.map
    (fun config ->
      (scenario ^ " " ^ config.label) >:: fun _ -> expect config ~scenario source context)
    configs

let suite =
  "txinfo-indirect-sharing"
  >::: List.concat
         [
           test_scenario ~scenario:"search-root" search_source
             fault_context (fun c -> expect_evaluator_fault c ~builtin:"unConstrData");
           test_scenario ~scenario:"search-all-root" search_all_source
             fault_context (fun c -> expect_evaluator_fault c ~builtin:"unConstrData");
           test_scenario ~scenario:"move-corresponding-root"
             move_corresponding_source fault_context (fun c ->
               expect_evaluator_fault c ~builtin:"unConstrData");
           test_scenario ~scenario:"redefines-window-root"
             redefines_window_source fault_context (fun c ->
               expect_cbl57_refusal c
                 ~item:"CORRUPT-DIGIT redefines LINKAGE item TX-INFO"
                 ~loc:"indirect_txinfo.cabol:21:22");
           (* The preamble datum shadows the root: the entry range is
              never read. The inline datum is too short for field 7. *)
           test_scenario ~scenario:"payload-root" payload_source
             (script_context_datum 2000 probe_datum)
             (fun c -> expect_evaluator_fault c ~builtin:"tailList");
           (* Entry [1000,2000), datum range [1000,4000): the predicate
              applies to the datum value and rejects. *)
           test_scenario ~scenario:"payload-late-datum" payload_source
             (script_context_datum 2000 (txinfo 4000))
             (fun c -> expect_check_reject c);
           (* Entry [1000,4000), datum range [1000,2000): the datum
              value satisfies the predicate. *)
           test_scenario ~scenario:"payload-valid-datum" payload_source
             (script_context_datum 4000 (txinfo 2000))
             (fun c -> expect_accept c);
           (* Branch precision: the taken arm writes the root, so its
              copy of the read stays legacy, while the clean arm
              promotes. IF duplicates the join into each arm, so a
              per-path binder walk is exact. *)
           test_scenario ~scenario:"branch-taken-int" branch_then_source
             (script_context_redeemer 2000 (i 0))
             (fun c ->
               expect_cbl57_refusal c ~item:"TX-INFO is a LINKAGE item"
                 ~loc:"indirect_txinfo.cabol:20:33");
           test_scenario ~scenario:"branch-taken-late" branch_then_source
             (script_context_redeemer 2000 (txinfo 4000))
             (fun c ->
               expect_cbl57_refusal c ~item:"TX-INFO is a LINKAGE item"
                 ~loc:"indirect_txinfo.cabol:20:33");
           test_scenario ~scenario:"evaluate-taken-int" ordinary_evaluate_source
             (script_context_redeemer 2000 (i 0))
             (fun c ->
               expect_cbl57_refusal c ~item:"TX-INFO is a LINKAGE item"
                 ~loc:"indirect_txinfo.cabol:19:53");
           test_scenario ~scenario:"evaluate-taken-late" ordinary_evaluate_source
             (script_context_redeemer 2000 (txinfo 4000))
             (fun c ->
               expect_cbl57_refusal c ~item:"TX-INFO is a LINKAGE item"
                 ~loc:"indirect_txinfo.cabol:19:53");
           (* Round 3 name capture: a WS expiry whose spelling collides
              with the generated decode temporaries keeps denoting the
              integer, with sharing on and with sharing disabled. *)
           test_scenario ~scenario:"capture-upper" capture_upper_source
             accept_context (fun c -> expect_accept c);
           test_scenario ~scenario:"capture-lower" capture_lower_source
             accept_context (fun c -> expect_accept c);
           test_scenario ~scenario:"capture-disabled-upper"
             capture_disabled_upper_source accept_context (fun c ->
               expect_accept c);
           test_scenario ~scenario:"capture-disabled-lower"
             capture_disabled_lower_source accept_context (fun c ->
               expect_accept c);
         ]

let () = run_test_tt_main suite
