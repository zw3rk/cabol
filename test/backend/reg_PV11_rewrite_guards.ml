(** PV11 rewrite safety guards (round 2 regression tests).

    The O3-only rewrites in [Cabol_uplc.Optimize] ([ifthenelse_to_case],
    [taillist_chain_to_droplist]) must preserve every program's verdict.
    Each test below pins one guard from the order:

    1. An [ifThenElse] whose branch argument is a failing term (here an
       application that errors: [headList] on []) must NOT become [case];
       the program must still fail.
    2. A condition of unknown type (a variable, and separately a
       non-Bool constant) must not be rewritten; the program still fails
       exactly as strict [ifThenElse] fails it.
    3. A 3-[tailList] chain on a 2-element list must still fail after the
       rewrite, and on a 5-element list must give the same result as the
       unrewritten chain. *)

open OUnit2
open Cabol_backend

module U = Cabol_uplc.Uplc_ast
module Opt = Cabol_uplc.Optimize

let mk_program term = U.mk_program ~version:(1, 1, 0) term

let rec has_case = function
  | U.Case _ -> true
  | U.Apply (f, x) -> has_case f || has_case x
  | U.Force t | U.Delay t -> has_case t
  | U.Lambda (_, b) -> has_case b
  | U.TLocated (_, t) -> has_case t
  | _ -> false

let rec has_droplist = function
  | U.Builtin U.DropList -> true
  | U.Apply (f, x) -> has_droplist f || has_droplist x
  | U.Force t | U.Delay t -> has_droplist t
  | U.Lambda (_, b) -> has_droplist b
  | U.Case (s, bs) -> has_droplist s || List.exists has_droplist bs
  | U.TLocated (_, t) -> has_droplist t
  | _ -> false

let ite cond t e =
  U.Apply
    (U.Apply
       (U.Apply (U.Force (U.Builtin U.IfThenElse), cond), t),
     e)

let assert_fails label term =
  match Eval_reference.run (mk_program term) with
  | Eval_reference.Failure _ -> ()
  | other ->
      assert_failure
        (Printf.sprintf "%s: expected Failure; got %s" label
           (Eval_reference.string_of_outcome other))

(** Guard 1: a branch argument that is an application which errors
    blocks the [case] rewrite, and the program still fails. *)
let test_failing_branch_blocks_case _ =
  let head_empty =
    U.Apply
      ( U.Force (U.Builtin U.HeadList),
        U.Constant (U.List (U.TyInteger, [])) )
  in
  let term =
    ite (U.Constant (U.Bool true))
      (U.Delay (U.Constant U.Unit))
      head_empty
  in
  let rewritten = Opt.ifthenelse_to_case term in
  assert_bool "failing branch: no case node may appear"
    (not (has_case rewritten));
  assert_fails "failing branch: original still fails" term;
  assert_fails "failing branch: rewritten still fails" rewritten

(** Guard 2a: a condition of unknown type (a variable) is not
    rewritten. *)
let test_variable_condition_blocks_case _ =
  let term =
    ite
      (U.Var (U.Name ("cond", 0)))
      (U.Delay (U.Constant U.Unit))
      (U.Delay (U.Constant U.Unit))
  in
  let rewritten = Opt.ifthenelse_to_case term in
  assert_bool "variable condition: no case node may appear"
    (not (has_case rewritten))

(** Guard 2b: a condition known to be a non-Bool (integer) is not
    rewritten either: [case] on an Integer would pick a branch where
    strict [ifThenElse] fails. *)
let test_non_bool_condition_blocks_case _ =
  let term =
    ite
      (U.Constant (U.Integer Z.zero))
      (U.Delay (U.Constant U.Unit))
      (U.Delay (U.Constant U.Unit))
  in
  let rewritten = Opt.ifthenelse_to_case term in
  assert_bool "integer condition: no case node may appear"
    (not (has_case rewritten));
  assert_fails "integer condition: original still fails" term;
  assert_fails "integer condition: rewritten still fails" rewritten

let tail_chain n xs =
  let ints =
    U.Constant
      (U.List (U.TyInteger, List.map (fun i -> U.Integer (Z.of_int i)) xs))
  in
  let rec nest k acc =
    if k = 0 then acc
    else nest (k - 1) (U.Apply (U.Force (U.Builtin U.TailList), acc))
  in
  nest n ints

let assert_int_list label expected term =
  match Eval_reference.run (mk_program term) with
  | Eval_reference.Success (Eval_reference.VConst (U.List (_, got))) ->
      let got =
        List.map
          (function U.Integer z -> Z.to_int z | _ -> -1)
          got
      in
      assert_equal
        ~printer:(fun ns -> String.concat "," (List.map string_of_int ns))
        expected got ~msg:label
  | other ->
      assert_failure
        (Printf.sprintf "%s: expected int list; got %s" label
           (Eval_reference.string_of_outcome other))

(** Guard 3: a 3-[tailList] chain keeps its failure on a short list
    and its value on a long list after the [dropList] rewrite. *)
let test_taillist_chain_guards _ =
  let short = tail_chain 3 [ 1; 2 ] in
  let short_rw = Opt.taillist_chain_to_droplist short in
  assert_bool "3-chain is rewritten through dropList"
    (has_droplist short_rw);
  assert_fails "3-chain on 2-list: original fails" short;
  assert_fails "3-chain on 2-list: rewritten still fails" short_rw;
  let long = tail_chain 3 [ 1; 2; 3; 4; 5 ] in
  let long_rw = Opt.taillist_chain_to_droplist long in
  assert_int_list "3-chain on 5-list: original" [ 4; 5 ] long;
  assert_int_list "3-chain on 5-list: rewritten agrees" [ 4; 5 ] long_rw

let suite =
  "reg_PV11_rewrite_guards"
  >::: [
         "guard: failing branch blocks ifThenElse->case"
         >:: test_failing_branch_blocks_case;
         "guard: variable condition blocks ifThenElse->case"
         >:: test_variable_condition_blocks_case;
         "guard: non-Bool condition blocks ifThenElse->case"
         >:: test_non_bool_condition_blocks_case;
         "guard: 3-tailList chain keeps failure and value"
         >:: test_taillist_chain_guards;
       ]

let () = run_test_tt_main suite
