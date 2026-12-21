(** IR helper demand, strict effects and guard placement through pinned pluc. *)
open OUnit2
open Cir_test_support

let mini fns body =
  { IR.prog_name = "effects"; language_id = None; purpose = None; script_params = [];
    check_policy = IR.Strict_lengths; source_path = "effects.cabol"; fns; body }

let ctx n =
  ctx_of ~inputs:[] ~outputs:[] ~sigs:[] ~redeemer:(uI n)
    ~range:(interval (bound neginf true) (bound posinf true))
    ~scriptinfo:(scriptinfo_spending spent_ref nothing) ()

let helper fn_name fn_body =
  { IR.fn_name; fn_body; fn_params = ["n", IR.TInt]; fn_return = IR.TInt;
    fn_span = fresh_sp () }

let arg = IR.ERedeemer (IR.TInt, fresh_sp ())
let eq = ebinop IR.Eq
let call n = ecall "outer" [n]

let helpers =
  [helper "outer" (ecall "inner" [evar "n"]);
   helper "inner" (req (ebinop IR.Gte (evar "n") (eint 0))
       (ebinop IR.Add (evar "n") (eint 91234567)))]

let void _ =
  let p = progs (mini helpers (elet "a" IR.TInt (call arg)
            (elet "b" IR.TInt (call (eint 4)) eunit))) in
  check_accept ~label:"discarded return" p (ctx 1);
  check_reject ~label:"discarded return keeps require" p (ctx (-1));
  assert_bool "unused return operation survives O3" (not (includes p.plain "91234567"))

let retained _ =
  let p = progs (mini helpers (elet "a" IR.TInt (call arg)
           (erequire (eq (call (eint 4)) (eint 91234571))))) in
  check_accept ~label:"live call keeps transitive result" p (ctx 0);
  check_reject ~label:"dead call still checks" p (ctx (-1))

let strict_arg _ =
  let f = helper "outer" (eint 42) in
  let bad = ebinop IR.Quot (eint 5) arg in
  let p = progs (mini [f] (elet "ignored" IR.TInt (call bad) eunit)) in
  check_accept ~label:"strict arg nonzero" p (ctx 2);
  List.iter (fun code ->
    let r = pluc_run_args ~label:"strict arg" code [ctx 0] in
    let msg = pluc_blob r in
    assert_bool msg (r.Pluc.status <> Pluc.Exited 0 && includes msg "zero"))
    [p.plain; p.dbg]

let strict_return _ =
  let f = helper "outer" (ebinop IR.Quot (eint 7) (evar "n")) in
  let nested = elet "ignored" IR.TInt (call arg) eunit in
  let branch = eif (ebinop IR.Gte arg (eint 0)) nested eunit in
  let p = progs (mini [f] (elet "outer_result" IR.TUnit branch eunit)) in
  check_accept ~label:"untaken call" p (ctx (-1));
  check_accept ~label:"discarded division succeeds" p (ctx 1);
  List.iter (fun code ->
    let r = pluc_run_args ~label:"discarded division" code [ctx 0] in
    let msg = pluc_blob r in
    assert_bool msg (r.Pluc.status <> Pluc.Exited 0 && includes msg "zero"))
    [p.plain; p.dbg]

let guard _ =
  let init = ebinop IR.Add (evar "x") (eint 10) in
  let body = elet "x" IR.TInt arg (elet "v" IR.TInt init
      (req (ebinop IR.Gte (evar "x") (eint 0))
        (erequire (eq (evar "v") (eint 12))))) in
  let p = progs (mini [] body) in
  check_accept ~label:"use pure binding after guard" p (ctx 2);
  check_reject ~label:"guard fails" p (ctx (-1));
  check_reject ~label:"guard succeeds but result fails" p (ctx 3)

let guard_order _ =
  (* Neither a partial operation nor an already forced projection
     may be delayed until the successful branch. *)
  let init = eunop IR.UnBData (IR.ERedeemer (IR.TOpaqueData, fresh_sp ())) in
  let body = elet "v" IR.TBytes init (req (ebool false)
      (erequire (eq (evar "v") (ebytes Bytes.empty)))) in
  let r = pluc_run_args ~label:"first failure" (compile_text O.O3 (mini [] body)) [ctx 0] in
  let msg = pluc_blob r in
  assert_bool msg (r.Pluc.status <> Pluc.Exited 0 && includes msg "unBData")

let shadow _ =
  let init = ebinop IR.Add (evar "x") (eint 10) in
  let body = elet "x" IR.TInt arg (elet "v" IR.TInt init
      (elet "x" IR.TUnit (erequire (ebinop IR.Gte arg (eint 0)))
         (erequire (eq (evar "v") (eint 12))))) in
  let p = progs (mini [] body) in
  check_accept ~label:"guard cannot capture initializer" p (ctx 2);
  check_reject ~label:"guard still rejects" p (ctx (-1))

let () = run_test_tt_main ("effects" >::: [
  "void" >:: void; "live" >:: retained; "strict" >:: strict_arg;
  "strict return" >:: strict_return; "sink" >:: guard;
  "guard order" >:: guard_order; "shadow" >:: shadow ])
