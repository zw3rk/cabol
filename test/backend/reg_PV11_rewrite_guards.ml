(** PV11 rewrite safety guards (round 2 regression tests, extended in
    round 3 for review findings F1).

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
       unrewritten chain.
    4. (F1) A branch that forces a monomorphic builtin (e.g.
       [addInteger]) fails under strict [ifThenElse] but would be
       skipped by [case]: no rewrite, and pluc fails before and after.
    5. (F1) Bare (unforced) [ifThenElse]/[tailList] heads fail for their
       missing type instantiation while the rewritten program would
       succeed: no rewrite, and pluc fails before and after — including
       a mixed chain of valid and invalid tail heads, and one full
       [optimize_at_level O3] run. *)

open OUnit2
open Cabol_backend

module U = Cabol_uplc.Uplc_ast
module Opt = Cabol_uplc.Optimize
module Pluc = Cabol_backend.Pluc_process

let pluc_on_path () = Sys.command "command -v pluc >/dev/null 2>&1" = 0

let pp_closed_program term =
  Format.asprintf "%a@." Cabol_uplc.Uplc_pp.pp_program
    (U.mk_program ~version:(1, 1, 0) term)

(** Exit code of the real pluc on the closed program [term] applied to
    [args] (each already in pluc text form). Fails the test when pluc
    itself cannot run; a program failure is an [Ok] nonzero code. *)
let pluc_exit ~label term args =
  match
    Pluc.with_temp_files ~prefix:"pv11_f1_" (fun input _output ->
        match Pluc.try_write_text input (pp_closed_program term) with
        | Error message -> Error message
        | Ok () -> (
            let argv =
              Array.of_list
                ("pluc" :: "--costs-stdout" :: input
                :: List.concat_map (fun a -> [ "--arg"; a ]) args)
            in
            match
              Pluc.run_contained ~program:"pluc" ~argv
                ~environment:(Unix.environment ()) ~cwd:(Sys.getcwd ())
                ~stdin:Pluc.Dev_null_stdin ~wall_seconds:20.0
                ~term_grace_seconds:0.25 ~kill_grace_seconds:0.5
                ~output_bytes:Pluc.max_output_bytes
            with
            | Error failure -> Error (Pluc.contained_failure_message failure)
            | Ok result -> (
                match result.Pluc.status with
                | Pluc.Exited code -> Ok code
                | Pluc.Signaled signal ->
                    Error (Printf.sprintf "pluc signaled %d" signal))))
  with
  | Error message -> assert_failure (label ^ ": " ^ message)
  | Ok code -> code

(** pluc must fail both before and after the rewrite: a failure turning
    into a success would be the unsound flip F1 describes. Skipped
    when pluc is not on PATH. *)
let assert_no_flip ~label before after args =
  if pluc_on_path () then (
    let rc_before = pluc_exit ~label:(label ^ " before") before args in
    let rc_after = pluc_exit ~label:(label ^ " after") after args in
    assert_bool
      (Printf.sprintf "%s: pluc must fail before (rc=%d)" label rc_before)
      (rc_before <> 0);
    assert_bool
      (Printf.sprintf "%s: pluc must still fail after (rc=%d)" label rc_after)
      (rc_after <> 0))
  else skip_if true "pluc not on PATH"

let probe_loc : Cabol_common.Ast.loc =
  {
    Cabol_common.Ast.filename = "probe";
    line_start = 1;
    line_end = 1;
    col_start = 0;
    col_end = 1;
  }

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

(** F1: a branch forcing a monomorphic builtin blocks the [case]
    rewrite — strict [ifThenElse] evaluates (and fails) it, [case]
    would skip it. The [TLocated]-wrapped force is blocked too. *)
let test_forced_monomorphic_branch_blocks_case _ =
  let known_bool =
    U.Apply
      ( U.Apply
          ( U.Builtin U.EqualsInteger,
            U.Constant (U.Integer Z.zero) ),
        U.Constant (U.Integer Z.one) )
  in
  let reachable =
    ite known_bool
      (U.Force (U.Builtin U.AddInteger))
      (U.Delay (U.Constant U.Unit))
  in
  let reachable_rw = Opt.ifthenelse_to_case reachable in
  assert_bool "forced monomorphic branch: no case node may appear"
    (not (has_case reachable_rw));
  assert_no_flip ~label:"forced monomorphic branch" reachable reachable_rw [];
  let located =
    ite known_bool
      (U.TLocated (probe_loc, U.Force (U.Builtin U.AddInteger)))
      (U.Delay (U.Constant U.Unit))
  in
  let located_rw = Opt.ifthenelse_to_case located in
  assert_bool "located forced monomorphic branch: no case node may appear"
    (not (has_case located_rw));
  assert_no_flip ~label:"located forced monomorphic branch" located
    located_rw []

(** F1: bare (unforced) [ifThenElse] heads — and over-forced ones —
    fail for their missing type instantiation while the rewritten
    [case] would succeed, so they are never rewritten. *)
let test_bare_ifthenelse_head_blocks_case _ =
  let cond =
    U.Apply
      ( U.Apply
          (U.Builtin U.EqualsInteger, U.Constant (U.Integer Z.zero)),
        U.Constant (U.Integer Z.one) )
  in
  let bare_app head =
    U.Apply
      (U.Apply (U.Apply (head, cond), U.Delay (U.Constant U.Unit)),
       U.Delay (U.Constant U.Unit))
  in
  let bare = bare_app (U.Builtin U.IfThenElse) in
  let bare_rw = Opt.ifthenelse_to_case bare in
  assert_bool "bare ifThenElse head: no case node may appear"
    (not (has_case bare_rw));
  assert_no_flip ~label:"bare ifThenElse head" bare bare_rw [];
  let over = bare_app (U.Force (U.Force (U.Builtin U.IfThenElse))) in
  let over_rw = Opt.ifthenelse_to_case over in
  assert_bool "twice-forced ifThenElse head: no case node may appear"
    (not (has_case over_rw))

(** F1: bare [tailList] heads fail for their missing instantiation
    while the rewritten dropList chain would succeed. A 3-chain of
    bare heads is untouched, and so is a mixed chain with one bare
    head among forced ones. A [TLocated]-wrapped forced 3-chain still
    rewrites (wrappers are transparent to the guard). *)
let test_bare_and_mixed_taillist_heads_block_droplist _ =
  let ints =
    U.Constant
      (U.List
         ( U.TyInteger,
           List.map (fun i -> U.Integer (Z.of_int i)) [ 1; 2; 3; 4 ] ))
  in
  let chain heads x =
    List.fold_left (fun acc head -> U.Apply (head, acc)) x heads
  in
  let forced = U.Force (U.Builtin U.TailList) in
  let bare = U.Builtin U.TailList in
  let all_bare = chain [ bare; bare; bare ] ints in
  let all_bare_rw = Opt.taillist_chain_to_droplist all_bare in
  assert_bool "3 bare tailList heads: no dropList node may appear"
    (not (has_droplist all_bare_rw));
  assert_no_flip ~label:"3 bare tailList heads" all_bare all_bare_rw [];
  let mixed = chain [ forced; forced; bare; forced ] ints in
  let mixed_rw = Opt.taillist_chain_to_droplist mixed in
  assert_bool "mixed valid/invalid tail heads: no dropList node may appear"
    (not (has_droplist mixed_rw));
  assert_no_flip ~label:"mixed tail heads" mixed mixed_rw [];
  let located_head = U.TLocated (probe_loc, forced) in
  let located = chain [ located_head; located_head; located_head ] ints in
  let located_rw = Opt.taillist_chain_to_droplist located in
  assert_bool "located forced 3-chain still rewrites through dropList"
    (has_droplist located_rw)

(** F1: the reviewer's full-pipeline program — [optimize_at_level O3]
    over [(lam n [force ifThenElse] [equalsInteger n 1]
    (force addInteger) unit)] — must not introduce [case], and pluc
    must fail before and after (applied to integer 0). *)
let test_o3_full_run_keeps_failing_instantiation _ =
  let n = U.Name ("n", 0) in
  let cond =
    U.Apply
      ( U.Apply (U.Builtin U.EqualsInteger, U.Var n),
        U.Constant (U.Integer Z.one) )
  in
  let term =
    U.Lambda
      ( n,
        ite cond
          (U.Force (U.Builtin U.AddInteger))
          (U.Constant U.Unit) )
  in
  let optimized =
    Opt.optimize_at_level Cabol_common.Optimization_level.O3 term
  in
  assert_bool "O3 full run: no case node may appear over a failing branch"
    (not (has_case optimized));
  assert_no_flip ~label:"O3 forced monomorphic branch" term optimized
    [ "(con integer 0)" ]

let test_data_roundtrips _ctx =
  skip_if (not (pluc_on_path ())) "pluc not on PATH";
  let open U in
  let opt = Opt.optimize_at_level ~data_roundtrips:true
      Cabol_common.Optimization_level.O3 in
  let x = Name ("x", 0) in
  let call op arg = Apply (Builtin op, arg) in
  let pair enc dec value = call dec (call enc value) in
  (* Removing a native input's type check or a wire input's kind check
     can silently turn a failing script into a successful one. *)
  List.iter (fun (body, arg) ->
    let term = Lambda (x, body) in
    let check t = assert_equal ~printer:string_of_int 6
        (pluc_exit ~label:"invalid round trip" t [arg]) in
    check term;
    check (opt term))
    [ pair IData UnIData (Var x), "(con bytestring #00)";
      pair BData UnBData (Var x), "(con integer 1)";
      pair ListData UnListData (Var x), "(con integer 1)";
      pair UnIData IData (Var x), "(con data (B #00))";
      pair UnListData ListData (Var x), "(con data (I 1))" ];
  let decoded = call UnIData (Var x) in
  let term = Lambda (x, pair IData UnIData decoded) in
  assert_equal ~printer:pp_closed_program (Lambda (x, decoded)) (opt term);
  assert_equal 0 (pluc_exit ~label:"valid integer" (opt term) ["(con data (I 7))"]);
  assert_equal 6 (pluc_exit ~label:"wrong kind" (opt term) ["(con data (B #00))"])

let suite =
  "reg_PV11_rewrite_guards"
  >::: [
         "Data cancellation requires a known native type" >:: test_data_roundtrips;
         "guard: failing branch blocks ifThenElse->case"
         >:: test_failing_branch_blocks_case;
         "guard: variable condition blocks ifThenElse->case"
         >:: test_variable_condition_blocks_case;
         "guard: non-Bool condition blocks ifThenElse->case"
         >:: test_non_bool_condition_blocks_case;
         "guard: 3-tailList chain keeps failure and value"
         >:: test_taillist_chain_guards;
         "F1: forced monomorphic branch blocks ifThenElse->case"
         >:: test_forced_monomorphic_branch_blocks_case;
         "F1: bare/over-forced ifThenElse head blocks case"
         >:: test_bare_ifthenelse_head_blocks_case;
         "F1: bare/mixed tailList heads block dropList"
         >:: test_bare_and_mixed_taillist_heads_block_droplist;
         "F1: O3 full run keeps failing instantiation"
         >:: test_o3_full_run_keeps_failing_instantiation;
       ]

let () = run_test_tt_main suite
