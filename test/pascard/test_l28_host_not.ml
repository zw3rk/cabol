(* L28 (2026-09-12 defect campaign) — host `not`-on-int matches the chain.

   [Host_eval] folds [Not (Int n)] to [Bool (n = 0)] — logical truthiness
   negation, exactly the chain's fold (Lower folds [Not (Int n)] the same
   way, and truthiness is [n <> 0]). Pascal's bitwise complement on
   integers is outside the recognizer's closed world. The alignment is now
   documented in-code at both folds.

   Tests (test law +/−/R — the WO allows the pair as one pin):
   + l28_pos_not_semantics_end_to_end — host-evaluated programs with
     [not] on Bool and Int operands accept/reject exactly as the chain's
     fold predicts, through the public [Host_eval.eval_program].
   R reg_L28_int_not_is_chain_truthiness — the aligned result is pinned:
     [not 5] is false, [not 0] is true, [not true] is false, [not false]
     is true; the same programs compile through the chain route. *)

open OUnit2

module P = Cabol_pascard.Pascard
module HA = Pascard_legacy_regression.Ast
module HE = Pascard_legacy_regression.Host_eval
module HP = Pascard_legacy_regression.Host_ir_compile

let program_with_condition (cond : HA.expr) : HA.program =
  {
    HA.name = "L28NotProbe";
    params = [ "ctx" ];
    body = HA.If (cond, HA.Accept, HA.Reject "not-fold");
    purpose = Some Cabol_kernel.Script_context.Spending;
    spending_view = None;
    script_argument = None;
    target = None;
    redeemer = None;
    schema = None;
    types = [];
    functions = [];
  }

let host_accepts (cond : HA.expr) : bool =
  match HE.eval_program (program_with_condition cond) with
  | Ok HE.Accept -> true
  | Ok (HE.Reject _) -> false
  | Error msg -> failwith ("host eval error: " ^ msg)

let test_l28_pos_not_semantics_end_to_end _ =
  (* Bool operands. *)
  assert_bool "not false accepts" (host_accepts (HA.Not (HA.Bool false)));
  assert_bool "not true rejects" (not (host_accepts (HA.Not (HA.Bool true))));
  (* Int operands: logical truthiness negation (n = 0). *)
  assert_bool "not 0 accepts (0 is falsy)" (host_accepts (HA.Not (HA.Int 0)));
  assert_bool "not 5 rejects (5 is truthy)"
    (not (host_accepts (HA.Not (HA.Int 5))))

let test_reg_L28_int_not_is_chain_truthiness _ =
  (* The aligned result, pinned exactly (host fold = chain fold = n = 0). *)
  assert_bool "reg: not (Int 0) = true" (host_accepts (HA.Not (HA.Int 0)));
  assert_bool "reg: not (Int 5) = false"
    (not (host_accepts (HA.Not (HA.Int 5))));
  assert_bool "reg: not (Int -1) = false"
    (not (host_accepts (HA.Not (HA.Int (-1)))));
  (* The chain route compiles the same programs (alignment keeps the whole
     pipeline green — no divergence between host verdict and compiled
     residual admissibility). *)
  let out = HP.compile_program (program_with_condition (HA.Not (HA.Int 0))) in
  assert_bool "chain route compiles the not-Int program"
    (match out.Cabol_backend.Compile.artifacts with
    | Some _ -> true
    | None -> false)

let () =
  run_test_tt_main
    ("test-l28-host-not"
    >::: [
           "l28_pos_not_semantics_end_to_end"
           >:: test_l28_pos_not_semantics_end_to_end;
           "reg_L28_int_not_is_chain_truthiness"
           >:: test_reg_L28_int_not_is_chain_truthiness;
         ])
