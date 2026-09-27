(* reg_WOB_optimizer_parity — DEFECT-REMEDIATION-PACKET-2026-09-27 WO-B.

   DEF-B-02: O3 [shrink_term] rule 2D dropped [TLet (x, t1, t2)] when
   [uses x = 0] and [cps_contains_error t1] was false — but that gate is
   blind to [THalt] (GO-BACK), out-of-domain primops, and fix-combinator
   loops. A mid-sequence [IF c THEN GO-BACK ELSE PERFORM VARYING … END-IF.]
   whose loop body aborts on-chain (divide by a zero-valued variable, no
   [TError] node) was deleted wholesale at O3: the abort vanished and the
   contract accepted where O0 rejects.

   DEF-B-11: [mul_no_overflow] and the [PDiv] fold passed [min_int * -1]
   through the wrap-detecting quotient check, baking a wrong constant
   ([min_int] instead of +2^62) at O2/O3.

   Both tests are value-level (packet §4): compile the source, evaluate the
   produced UPLC in the in-tree host evaluator, and assert accept/reject at
   O0/O1/O2/O3 parity. *)

open OUnit2
open Cabol_cps.Cps_ast

let parse source =
  match Cabol_parser.Parse.parse_string ~filename:"reg-wob-parity.cabol" source with
  | Ok prog -> prog
  | Error err ->
      assert_failure ("parse: " ^ Cabol_parser.Parse.format_error err)

(* Compile [source] at optimization level [level] and evaluate the
   resulting validator against a throwaway ScriptContext. These contracts
   never touch LINKAGE, so the argument value is irrelevant. *)
let compile_and_eval ~level source =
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
  let config =
    let c = Cabol_backend.Backend_config.default () in
    { c with Cabol_backend.Backend_config.optimization = level }
  in
  match (Cabol_backend.Compile.compile_from_cps config input).artifacts with
  | None ->
      assert_failure
        ("compile_from_cps failed at "
         ^ Cabol_common.Optimization_level.to_string level ^ ": "
         ^ "no artifacts")
  | Some arts ->
      let sc = Cabol_kernel.Sc_fixture.to_script_context_data
          (Cabol_kernel.Sc_fixture.c01_accept_fixture ()) in
      Cabol_backend.Eval_reference.evaluate_validator_with_data arts sc

let accepted = function
  | Cabol_backend.Eval_reference.Success _ -> true
  | _ -> false

let outcome_string o =
  Cabol_backend.Eval_reference.string_of_outcome o

let levels =
  [ Cabol_common.Optimization_level.O0;
    Cabol_common.Optimization_level.O1;
    Cabol_common.Optimization_level.O2;
    Cabol_common.Optimization_level.O3 ]

(* ------------------------------------------------------------------ *)
(* DEF-B-02                                                            *)
(* ------------------------------------------------------------------ *)

(* The ELSE arm's loop body divides by a zero VALUED variable: it aborts
   the script on-chain (quotientInteger out of domain) yet contains no
   [TError] node, so pre-fix rule 2D judged the whole mid-sequence IF
   droppable and deleted the loop at O3 — the contract accepted where O0
   rejects. The GO-BACK arm carries the THalt the packet calls out.
   ([THalt] lowers to its value, so a GO-BACK in a mid-sequence IF branch
   returns and the following ACCEPT runs — identical pre-existing O0
   semantics; the contract here is O0/O3 parity.) *)
let shrink_contract ws_i_value =
  Printf.sprintf
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. review-wob-shrink.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 WS-I PIC 9 VALUE %s.
01 WS-Z PIC 9 VALUE 7.
01 WS-ZERO PIC 9 VALUE 0.
01 WS-Y PIC 9 VALUE 0.

PROCEDURE DIVISION.
    MAIN.
        IF WS-I = 5
            GO-BACK
        ELSE
            PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > 3
                COMPUTE WS-Y = WS-Z / WS-ZERO
            END-PERFORM
        END-IF.
        ACCEPT.

END CONTRACT review-wob-shrink.
|}
    ws_i_value

(* Condition false: the loop runs and the out-of-domain divide must
   abort at every level. Pre-fix O3 silently accepted here. *)
let shrink_cfalse_source = shrink_contract "0"

(* Condition true: GO-BACK arm, accept at every level. *)
let shrink_ctrue_source = shrink_contract "5"

let test_b02_cfalse_case_matches_across_levels _ =
  List.iter
    (fun level ->
       let outcome = compile_and_eval ~level shrink_cfalse_source in
       assert_bool
         (Printf.sprintf
            "DEF-B-02: loop with failing body must abort at %s; got %s"
            (Cabol_common.Optimization_level.to_string level)
            (outcome_string outcome))
         (not (accepted outcome)))
    levels

let test_b02_ctrue_case_matches_across_levels _ =
  List.iter
    (fun level ->
       let outcome = compile_and_eval ~level shrink_ctrue_source in
       assert_bool
         (Printf.sprintf
            "DEF-B-02: GO-BACK arm must accept at %s; got %s"
            (Cabol_common.Optimization_level.to_string level)
            (outcome_string outcome))
         (accepted outcome))
    levels

(* ------------------------------------------------------------------ *)
(* DEF-B-11                                                            *)
(* ------------------------------------------------------------------ *)

(* The COMPUTE source route cannot deliver two literal [VInt] operands
   into the PMul/PDiv fold (literals bind as temporaries, so the mul
   sees variables), so this defect is tested at the fold itself:
   [mul_no_overflow] and [fold_constants] are the exported API the O2/O3
   passes call. Pre-fix, [min_int * -1] wrapped back to [min_int], the
   [r / n2 = n1] quotient check divided by -1 a second time (also
   wrapping) and passed, and the folder baked min_int where the true
   product +2^62 is unrepresentable; likewise [min_int / -1] folded to
   [min_int] instead of deferring to the runtime bigint. *)
let test_b11_mul_no_overflow_min_int _ =
  assert_bool
    "DEF-B-11: min_int * -1 must not fold (wraps to min_int)"
    (Cabol_cps.Optimize.mul_no_overflow min_int (-1) = None);
  assert_bool
    "DEF-B-11: -1 * min_int must not fold (wraps to min_int)"
    (Cabol_cps.Optimize.mul_no_overflow (-1) min_int = None);
  assert_bool
    "DEF-B-11: min_int * 2 must not fold (wraps)"
    (Cabol_cps.Optimize.mul_no_overflow min_int 2 = None);
  (* Identity operands remain foldable. *)
  assert_bool
    "DEF-B-11: min_int * 1 is exactly min_int"
    (Cabol_cps.Optimize.mul_no_overflow min_int 1 = Some min_int);
  assert_bool
    "DEF-B-11: max_int * max_int must not fold"
    (Cabol_cps.Optimize.mul_no_overflow max_int max_int = None);
  assert_bool
    "DEF-B-11: ordinary products still fold"
    (Cabol_cps.Optimize.mul_no_overflow 3 4 = Some 12)

let test_b11_fold_constants_min_int_div _ =
  let k = "fold_b11_k" in
  let mul_term =
    Cabol_cps.Optimize.fold_constants
      (TPrimApp
         (PMul,
          [ TValue (VInt min_int);
            TValue (VInt (-1)) ],
          k))
  in
  (match mul_term with
   | TPrimApp (PMul, _, _) -> ()
   | TContApp _ ->
       assert_failure
         "DEF-B-11: min_int * -1 was constant-folded to a wrapped value"
   | other ->
       assert_failure
         ("DEF-B-11: unexpected fold result for min_int * -1: "
          ^ Format.asprintf "%a" Cabol_cps.Cps_pp.pp_term other));
  let div_term =
    Cabol_cps.Optimize.fold_constants
      (TPrimApp
         (PDiv,
          [ TValue (VInt min_int);
            TValue (VInt (-1)) ],
          k))
  in
  match div_term with
  | TPrimApp (PDiv, _, _) -> ()
  | TContApp _ ->
      assert_failure
        "DEF-B-11: min_int / -1 was constant-folded to a wrapped value"
  | other ->
      assert_failure
        ("DEF-B-11: unexpected fold result for min_int / -1: "
         ^ Format.asprintf "%a" Cabol_cps.Cps_pp.pp_term other)

let test_b11_fold_constants_still_folds_safe_divs _ =
  let k = "fold_b11_ok_k" in
  match
    Cabol_cps.Optimize.fold_constants
      (TPrimApp
         (PDiv,
          [ TValue (VInt (-7));
            TValue (VInt 2) ],
          k))
  with
  | TContApp (k', [ TValue (VInt r) ]) ->
      assert_bool
        (Printf.sprintf "DEF-B-11: -7 / 2 must fold to -3, got %d" r)
        (k' = k && r = -3)
  | _ ->
      assert_failure "DEF-B-11: -7 / 2 must still constant-fold (D-1a)"

let suite =
  "reg-wob-optimizer-parity" >::: [
    "B-02: failing loop body aborts at O0..O3"
      >:: test_b02_cfalse_case_matches_across_levels;
    "B-02: GO-BACK arm accepts at O0..O3"
      >:: test_b02_ctrue_case_matches_across_levels;
    "B-11: mul_no_overflow guards min_int"
      >:: test_b11_mul_no_overflow_min_int;
    "B-11: fold_constants leaves min_int mul/div to runtime"
      >:: test_b11_fold_constants_min_int_div;
    "B-11: safe divides still fold truncating"
      >:: test_b11_fold_constants_still_folds_safe_divs;
  ]

let () = run_test_tt_main suite
