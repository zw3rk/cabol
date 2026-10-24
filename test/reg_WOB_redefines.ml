(* reg_WOB_redefines — DEF-B-03.

   Numeric REDEFINES was broken three ways:
   1. generate_numeric_extraction computed (n / 10^offset) mod 10^length —
      a RIGHT-anchored window — so `YEAR REDEFINES DATE-FULL` over
      9(8) VALUE 20241231 read 1231 instead of 2024 (COBOL overlays from
      the left).
   2. build_redefines_map only admitted entries with their OWN redefines
      clause, so the elementary subordinates of a group REDEFINES never
      got extraction entries and read as 0-initialized WS variables.
   3. The write path never consulted ctx.redefines: MOVE/ADD/SUBTRACT/
      COMPUTE into a REDEFINES field rebound the shadow name, invisible
      to the extraction reads.

   Value-level regressions (packet §4): compile, evaluate in the host
   evaluator, assert the on-chain outcome. *)

open OUnit2
open Cabol_common.Ast

let parse source =
  match Cabol_parser.Parse.parse_string ~filename:"reg-wob-redefines.cabol" source with
  | Ok prog -> prog
  | Error err ->
      assert_failure ("parse: " ^ Cabol_parser.Parse.format_error err)

let compile_and_eval ?(level = Cabol_common.Optimization_level.O0) source =
  let ast = parse source in
  let cps_prog = Cabol_cps.Transform.transform_program ast in
  let field_info = Cabol_cps.Field_analysis.analyze_program ast cps_prog in
  let input : Cabol_backend.Backend_input.t =
    {
      program = cps_prog;
      source_files = [];
      field_strategy = Cabol_backend.Backend_input.Cabol_fields field_info;
      language_id = "cabol";
      language_version = "0.0.0";
      purpose = None;
      source_map_locs = None;
    }
  in
  let c = Cabol_backend.Backend_config.default () in
  let config = { c with Cabol_backend.Backend_config.optimization = level } in
  match (Cabol_backend.Compile.compile_from_cps config input).artifacts with
  | None -> `Compile_failed
  | Some arts ->
      let sc = Cabol_kernel.Sc_fixture.to_script_context_data
          (Cabol_kernel.Sc_fixture.c01_accept_fixture ()) in
      (match
         Cabol_backend.Eval_reference.evaluate_validator_with_data arts sc
       with
       | Cabol_backend.Eval_reference.Success _ -> `Accepted
       | Cabol_backend.Eval_reference.Failure msg -> `Rejected msg
       | Cabol_backend.Eval_reference.Unsupported msg -> `Rejected msg)

let accepted = function `Accepted -> true | _ -> false

let header contract_id decls body =
  Printf.sprintf
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. %s.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
%s
PROCEDURE DIVISION.
    MAIN.
%s

END CONTRACT %s.
|}
    contract_id decls body contract_id

(* 1. Direct numeric REDEFINES: YEAR over DATE-FULL must read the LEFT
   four digits of 20241231. Pre-fix it read 1231, the ACCEPT did not
   fire, and the trailing REJECT rejected the transaction. *)
let direct_read_source =
  header "review-wob-redefines-direct"
    "01 DATE-FULL PIC 9(8) VALUE 20241231.
01 YEAR REDEFINES DATE-FULL PIC 9(4).
01 YEAR-ONLY REDEFINES DATE-FULL PIC 9(4).
"
    {|
        IF YEAR NOT = 2024
            REJECT
        END-IF.
        IF YEAR-ONLY NOT = 2024
            REJECT
        END-IF.
        ACCEPT.
|}

(* 2. Group REDEFINES subordinates: YEAR/MONTH/DAY overlay DATE-FULL
   from the left at 0/4/6. Pre-fix they were plain 0-initialized WS
   variables and the contract rejected. *)
let group_read_source =
  header "review-wob-redefines-group"
    {|
01 DATE-FULL PIC 9(8) VALUE 20241231.
01 DATE-REC REDEFINES DATE-FULL.
   05 YEAR PIC 9(4).
   05 MONTH PIC 9(2).
   05 WS-DDD PIC 9(2).
|}
    {|
        IF YEAR NOT = 2024
            REJECT
        END-IF.
        IF MONTH NOT = 12
            REJECT
        END-IF.
        IF WS-DDD NOT = 31
            REJECT
        END-IF.
        ACCEPT.
|}

(* 3a. Write-then-read through a direct REDEFINES: MOVE 5 TO DAY splices
   5 into DATE-FULL's last two digits (20241205). *)
let write_move_source =
  header "review-wob-redefines-write-move"
    {|
01 DATE-FULL PIC 9(8) VALUE 20241231.
01 DATE-REC REDEFINES DATE-FULL.
   05 YEAR PIC 9(4).
   05 MONTH PIC 9(2).
   05 WS-DDD PIC 9(2).
|}
    {|
        MOVE 5 TO WS-DDD.
        IF WS-DDD NOT = 5
            REJECT
        END-IF.
        IF DATE-FULL NOT = 20241205
            REJECT
        END-IF.
        ACCEPT.
|}

(* 3b. ADD through a group REDEFINES: ADD 1 TO YEAR rewrites the left
   four digits (20251231). *)
let write_add_source =
  header "review-wob-redefines-write-add"
    {|
01 DATE-FULL PIC 9(8) VALUE 20241231.
01 DATE-REC REDEFINES DATE-FULL.
   05 YEAR PIC 9(4).
   05 MONTH PIC 9(2).
   05 WS-DDD PIC 9(2).
|}
    {|
        ADD 1 TO YEAR.
        IF YEAR NOT = 2025
            REJECT
        END-IF.
        IF DATE-FULL NOT = 20251231
            REJECT
        END-IF.
        ACCEPT.
|}

(* 3c. SUBTRACT through a REDEFINES: SUBTRACT 12 FROM MONTH → 20241031.
   The window sits mid-field, exercising the high+low splice arms. *)
let write_subtract_source =
  header "review-wob-redefines-write-sub"
    {|
01 DATE-FULL PIC 9(8) VALUE 20241231.
01 DATE-REC REDEFINES DATE-FULL.
   05 YEAR PIC 9(4).
   05 MONTH PIC 9(2).
   05 WS-DDD PIC 9(2).
|}
    {|
        SUBTRACT 12 FROM MONTH.
        IF MONTH NOT = 0
            REJECT
        END-IF.
        IF DATE-FULL NOT = 20240031
            REJECT
        END-IF.
        ACCEPT.
|}

let test_b03_reads_are_left_anchored _ =
  List.iter
    (fun (name, source) ->
       let outcome = compile_and_eval source in
       assert_bool
         (Printf.sprintf
            "DEF-B-03: %s must accept (left-anchored REDEFINES reads); got %s"
            name
            (match outcome with
             | `Rejected msg -> "rejected: " ^ msg
             | `Accepted -> "accepted"
             | `Compile_failed -> "compile failed"))
         (accepted outcome))
    [ ("direct REDEFINES read", direct_read_source);
      ("group REDEFINES read", group_read_source) ]

let test_b03_writes_splice_into_base _ =
  List.iter
    (fun (name, source) ->
       let outcome = compile_and_eval source in
       assert_bool
         (Printf.sprintf
            "DEF-B-03: %s must accept (write spliced into base); got %s"
            name
            (match outcome with
             | `Rejected msg -> "rejected: " ^ msg
             | `Accepted -> "accepted"
             | `Compile_failed -> "compile failed"))
         (accepted outcome))
    [ ("MOVE through REDEFINES", write_move_source);
      ("ADD through REDEFINES", write_add_source);
      ("SUBTRACT through REDEFINES", write_subtract_source) ]

(* The same reads at O3: the redefines extractions must survive the
   optimizer unchanged in behavior (packet §5 parity duty). *)
let test_b03_o3_parity _ =
  List.iter
    (fun source ->
       let outcome =
         compile_and_eval ~level:Cabol_common.Optimization_level.O3 source
       in
       assert_bool
         "DEF-B-03: REDEFINES reads/writes must behave identically at O3"
         (accepted outcome))
    [ direct_read_source; group_read_source; write_move_source;
      write_add_source; write_subtract_source ]

(* Structural: the group subordinates must be registered in the
   redefines map. *)
let test_b03_group_subordinates_registered _ =
  let entries = (parse group_read_source).data.node.working_storage in
  let full = Cabol_common.Redefines_utils.build_full_redefines_map entries in
  (match List.assoc_opt "YEAR" full with
   | Some (base, info) ->
       assert_bool "YEAR must overlay DATE-FULL" (base = "DATE-FULL");
       assert_equal ~printer:string_of_int 0 info.Cabol_common.Redefines_types.offset;
       assert_equal ~printer:string_of_int 4 info.Cabol_common.Redefines_types.length
   | None ->
       assert_failure
         "DEF-B-03: group REDEFINES subordinate YEAR not registered")

let () =
  run_test_tt_main
    ("reg-wob-redefines"
    >::: [
           "B-03: direct and group REDEFINES reads are left-anchored"
             >:: test_b03_reads_are_left_anchored;
           "B-03: MOVE/ADD/SUBTRACT splice into the base field"
             >:: test_b03_writes_splice_into_base;
           "B-03: O0/O3 parity for REDEFINES reads and writes"
             >:: test_b03_o3_parity;
           "B-03: group subordinates registered in the redefines map"
             >:: test_b03_group_subordinates_registered;
         ])
