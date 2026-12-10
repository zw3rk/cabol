(** reg_A1 — DEF-A-01 / decision D-1(a): COBOL [DIVIDE] truncates toward
    zero, so [PDiv] lowers to [quotientInteger] (truncating) and the UPLC
    constant fold for it uses [Z.div]. Before the fix [PDiv] lowered to
    [divideInteger] (floor) while the CPS fold truncated with OCaml [/],
    so [-7 / 2] evaluated to -4 on-chain when unfolded but was baked in
    as -3 when folded: the program's verdict depended on the -O level.

    + value-level: a contract rejecting unless [-7 / 2 = -3] accepts at
      O0..O3, both with constant operands and with the divisor taken from
      the redeemer;
    − the O0 codegen names [quotientInteger], never [divideInteger];
    R negative-operand unit cases pin both constant folders. *)

open OUnit2

module U = Cabol_uplc.Uplc_ast
module O = Cabol_uplc.Optimize
module Eval = Cabol_backend.Eval_reference
module Fix = Cabol_kernel.Sc_fixture
module Cps_ast = Cabol_cps.Cps_ast

let parse source =
  match Cabol_parser.Parse.parse_string ~filename:"reg-a1.cabol" source with
  | Ok prog -> prog
  | Error err -> assert_failure ("parse: " ^ Cabol_parser.Parse.format_error err)

let compile_at opt source =
  let ast = parse source in
  let cps_prog = Cabol_cps.Transform.transform_program ast in
  let field_info = Cabol_cps.Field_analysis.analyze_program ast cps_prog in
  let input : Cabol_backend.Backend_input.t =
    {
      program = cps_prog;
      source_files = [ { path = "reg-a1.cabol"; content = Some source } ];
      field_strategy = Cabol_backend.Backend_input.Cabol_fields field_info;
      language_id = "cabol";
      language_version = "0.0.0";
      purpose = None;
      source_map_locs = None;
    }
  in
  let config =
    {
      (Cabol_backend.Backend_config.default ()) with
      Cabol_backend.Backend_config.optimization = opt;
    }
  in
  let outcome = Cabol_backend.Compile.compile_from_cps config input in
  match outcome.Cabol_backend.Compile.artifacts with
  | None ->
      assert_failure
        ("compile failed: "
        ^ String.concat "; "
            (List.map Cabol_backend.Diagnostic.to_string outcome.diagnostics))
  | Some arts -> arts

let contains haystack needle =
  let n = String.length needle in
  let rec loop i =
    i + n <= String.length haystack
    && (String.sub haystack i n = needle || loop (i + 1))
  in
  n = 0 || loop 0

(* A contract that accepts iff [-7 / d = -3] — i.e. iff the on-chain
   division truncates toward zero, COBOL-style. RD-DIVISOR is the raw
   redeemer integer (Sc_fixture encodes the redeemer as [I n]). *)
let div_contract ~divisor_line =
  Printf.sprintf
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. reg-a1.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 WS-R PIC S9(4) VALUE 0.

LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 TXN.
   10 FILLER PIC X(1).
05 RD-DIVISOR PIC S9(18) USAGE COMP-5.
05 SCR-INFO.
   10 FILLER PIC X(1).

PROCEDURE DIVISION.
    MAIN.
        COMPUTE WS-R = %s.
        IF WS-R NOT EQUAL TO -3
            REJECT BECAUSE "division not COBOL-truncating"
        END-IF.
        GO-BACK.

END CONTRACT reg-a1.
|}
    divisor_line

let redeemer_context divisor =
  Fix.to_script_context_data
    (Fix.Spending
       { tx_id = "reg-a1";
         out_index = 0;
         redeemer_int = divisor;
         deadline_posix_ms = 1_000;
         lovelace_have = 10;
         lovelace_need = 5;
         datum_beneficiary = "a1b2" })

let assert_accepts ?(context = redeemer_context 2) opt source _ =
  let arts = compile_at opt source in
  let outcome = Eval.evaluate_validator_with_data arts context in
  if not (Eval.is_unit_success outcome) then
    assert_failure
      (Printf.sprintf "O%s must accept (-7 / 2 == -3 on-chain), got %s"
         (Cabol_common.Optimization_level.to_string opt)
         (Eval.string_of_outcome outcome))

(* ---- + value-level: constant operands, every -O level ---- *)

let levels =
  [ Cabol_common.Optimization_level.O0;
    Cabol_common.Optimization_level.O1;
    Cabol_common.Optimization_level.O2;
    Cabol_common.Optimization_level.O3 ]

let test_constant_division_accepts_at_every_level _ =
  let source = div_contract ~divisor_line:"-7 / 2" in
  List.iter
    (fun lvl ->
       assert_accepts ~context:(redeemer_context 0) lvl source ())
    levels

let test_redeemer_divisor_accepts_at_every_level _ =
  let source = div_contract ~divisor_line:"-7 / RD-DIVISOR" in
  List.iter (fun lvl -> assert_accepts lvl source ()) levels

(* ---- − the emitted surface names quotientInteger ---- *)

let test_o0_emits_quotient_integer _ =
  let arts = compile_at Cabol_common.Optimization_level.O0 (div_contract ~divisor_line:"-7 / 2") in
  assert_bool
    "O0 codegen must emit quotientInteger for COBOL DIVIDE"
    (contains arts.Cabol_backend.Backend_artifacts.uplc_text "quotientInteger");
  assert_bool
    "O0 codegen must not emit divideInteger for COBOL DIVIDE"
    (not (contains arts.Cabol_backend.Backend_artifacts.uplc_text "divideInteger"))

(* ---- R negative-operand unit cases for both constant folders ---- *)

let rec view = function U.TLocated (_, term) -> view term | term -> term

let int n = U.Constant (U.Integer (Z.of_int n))

let redex b a n =
  U.Apply (U.Apply (U.Builtin b, int a), int n)

let folded_quotient opt a b =
  match view (O.optimize_at_level opt (redex U.QuotientInteger a b)) with
  | U.Constant (U.Integer z) -> z
  | _ ->
      assert_failure
        (Printf.sprintf
           "QuotientInteger (%d) (%d) expected to fold at %s"
           a b
           (Cabol_common.Optimization_level.to_string opt))

let test_uplc_fold_truncates _ =
  let opt = Cabol_common.Optimization_level.O2 in
  assert_equal ~msg:"quotientInteger (-7) 2 truncates to -3" (Z.of_int (-3))
    (folded_quotient opt (-7) 2);
  assert_equal ~msg:"quotientInteger 7 (-2) truncates to -3" (Z.of_int (-3))
    (folded_quotient opt 7 (-2));
  assert_equal ~msg:"quotientInteger (-7) (-2) truncates to 3" (Z.of_int 3)
    (folded_quotient opt (-7) (-2))

let test_cps_fold_truncates _ =
  (* fold_constants PDiv (-7) 2 must bake the truncating -3, matching the
     new quotientInteger lowering. *)
  let term =
    Cps_ast.TLetCont
      ( "k_after",
        [ "r" ],
        Cps_ast.THalt (Cps_ast.TValue Cps_ast.VUnit),
        Cps_ast.TPrimApp
          ( Cps_ast.PDiv,
            [ Cps_ast.TValue (Cps_ast.VInt (-7));
              Cps_ast.TValue (Cps_ast.VInt 2);
            ],
            "k_after" ) )
  in
  let rec contains_vint n = function
    | Cps_ast.TLocated (_, t) -> contains_vint n t
    | Cps_ast.TValue (Cps_ast.VInt got) -> got = n
    | Cps_ast.TLet (_, t1, t2) | Cps_ast.TLetCont (_, _, t1, t2) ->
        contains_vint n t1 || contains_vint n t2
    | Cps_ast.TIf (c, t, e) -> contains_vint n c || contains_vint n t || contains_vint n e
    | Cps_ast.TSelect (t, _) | Cps_ast.THalt t -> contains_vint n t
    | Cps_ast.TApp (f, args) ->
        contains_vint n f || List.exists (contains_vint n) args
    | Cps_ast.TContApp (_, args) -> List.exists (contains_vint n) args
    | Cps_ast.TPrimApp (_, args, _) -> List.exists (contains_vint n) args
    | Cps_ast.TConstr (_, fields) -> List.exists (contains_vint n) fields
    | Cps_ast.TCase (s, branches) ->
        contains_vint n s || List.exists (contains_vint n) branches
    | Cps_ast.TVar _ | Cps_ast.TValue _ | Cps_ast.TError _ -> false
  in
  assert_bool
    "CPS PDiv (-7) 2 must fold to the truncating -3"
    (contains_vint (-3) (Cabol_cps.Optimize.fold_constants term))

let () =
  run_test_tt_main
    ("reg-a1-divide-truncating"
    >::: [
           "constant -7/2 accepts at O0..O3" >:: test_constant_division_accepts_at_every_level;
           "redeemer divisor accepts at O0..O3"
           >:: test_redeemer_divisor_accepts_at_every_level;
           "O0 emits quotientInteger, not divideInteger" >:: test_o0_emits_quotient_integer;
           "UPLC quotientInteger fold truncates on negative operands"
           >:: test_uplc_fold_truncates;
           "CPS PDiv fold truncates on negative operands" >:: test_cps_fold_truncates;
         ])
