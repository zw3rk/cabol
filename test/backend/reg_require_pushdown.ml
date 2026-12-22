(** [ERequire] tail-pushdown semantics through pinned pluc.

    A validator lowered to one Boolean expression under a root
    [ERequire] must accept/reject identically after the require is
    pushed to the unit leaves of [And]/[Or]/[If]/[Let]/[MatchVariant]
    — each cell is compiled at [-O0] (no pushdown), [-O2] and [-O3]
    (pushdown) and the verdicts must agree, including short-circuit
    cells whose untaken side would trap if evaluated. *)
open OUnit2
open Cir_test_support

let mini body =
  { IR.prog_name = "pushdown"; language_id = None; purpose = None;
    script_params = []; check_policy = IR.Strict_lengths;
    source_path = "pushdown.cabol"; fns = []; body }

let ctx n =
  ctx_of ~inputs:[] ~outputs:[] ~sigs:[] ~redeemer:(uI n)
    ~range:(interval (bound neginf true) (bound posinf true))
    ~scriptinfo:(scriptinfo_spending spent_ref nothing) ()

let n () = IR.ERedeemer (IR.TInt, fresh_sp ())
let cmp op k = ebinop op (n ()) (eint k)
let both a b = ebinop IR.And a b
let either a b = ebinop IR.Or a b

(** Compile [prog] at [-O0]/[-O2]/[-O3]; every cell must agree. *)
let check3 ~label prog rows =
  let texts =
    [ "O0", compile_text O.O0 prog
    ; "O2", compile_text O.O2 prog
    ; "O3", compile_text O.O3 prog ]
  in
  List.iter
    (fun (value, accept) ->
      List.iter
        (fun (lvl, text) ->
          let lbl = Printf.sprintf "%s [%s] n=%d" label lvl value in
          if accept then assert_pluc_accept ~label:lbl text (ctx value)
          else assert_pluc_reject ~label:lbl text (ctx value))
        texts)
    rows

let and_case _ =
  check3 ~label:"and"
    (mini (erequire (both (cmp IR.Gte 0) (cmp IR.Gte 10))))
    [ 10, true; 5, false; -1, false ]

let or_case _ =
  check3 ~label:"or"
    (mini (erequire (either (cmp IR.Lt 0) (cmp IR.Gt 100))))
    [ -1, true; 101, true; 50, false ]

let short_circuit _ =
  (* Untaken sides divide by the redeemer: evaluating them at [n = 0]
     would trap, so acceptance proves short-circuit order. *)
  let div_eq k = ebinop IR.Eq (ebinop IR.Quot (eint 10) (n ())) (eint k) in
  check3 ~label:"or short-circuit"
    (mini (erequire (either (cmp IR.Gte 0) (div_eq 999))))
    [ 0, true; 5, true ];
  check3 ~label:"and short-circuit"
    (mini (erequire (both (cmp IR.Gt 0) (div_eq 5))))
    [ 2, true; 3, false ]

let if_case _ =
  let cond = eif (cmp IR.Gte 0) (cmp IR.Gt 5) (cmp IR.Lt (-5)) in
  check3 ~label:"if" (mini (erequire cond))
    [ 6, true; 3, false; -6, true; -3, false ]

let let_case _ =
  let let_body =
    elet "x" IR.TInt (ebinop IR.Add (n ()) (eint 1))
      (erequire
         (both
            (ebinop IR.Gt (evar "x") (eint 3))
            (ebinop IR.Lt (evar "x") (eint 10))))
  in
  check3 ~label:"let" (mini let_body) [ 5, true; 1, false; 20, false ]

let not_case _ =
  check3 ~label:"not"
    (mini (erequire (eunop IR.Not (cmp IR.Gte 0))))
    [ -1, true; 0, false ]

let nested_case _ =
  let expr =
    both
      (either (cmp IR.Lt 0) (cmp IR.Gt 10))
      (eif (cmp IR.Gte 0) (cmp IR.Lt 100) (cmp IR.Gt (-100)))
  in
  check3 ~label:"nested" (mini (erequire expr))
    [ 50, true; 5, false; -50, true; -200, false ]

let match_case _ =
  let vty =
    IR.TVariant
      { name = "V"
      ; arms =
          [ { IR.arm_tag = 0; arm_name = "A"; arm_fields = [ "b", IR.TInt ] }
          ; { IR.arm_tag = 1; arm_name = "B"; arm_fields = [] } ] }
  in
  let scrut = emake_variant vty 0 [ n () ] in
  let arms =
    [ { IR.arm_tag = 0; binders = [ "b", IR.TInt ]
      ; arm_body =
          both
            (ebinop IR.Gt (evar "b") (eint 0))
            (ebinop IR.Lt (evar "b") (eint 10)) }
    ; { IR.arm_tag = 1; binders = []; arm_body = ebool false } ]
  in
  check3 ~label:"match"
    (mini (erequire (ematch scrut arms)))
    [ 5, true; 50, false; -1, false ]

let trivial_case _ =
  check3 ~label:"true" (mini (erequire (ebool true))) [ 0, true ];
  check3 ~label:"false" (mini (erequire (ebool false))) [ 0, false ]

let sequential_case _ =
  check3 ~label:"sequential"
    (mini (req (cmp IR.Gte 0) (erequire (cmp IR.Gt 3))))
    [ 5, true; 2, false; -1, false ]

let structural _ =
  let prog =
    mini
      (erequire
         (both (either (cmp IR.Gt 0) (cmp IR.Lt 0))
            (eif (cmp IR.Gte 0) (ebool true) (cmp IR.Lt (-10)))))
  in
  let pushed = Cabol_backend.Cardano_ir_effects.pushdown_requires prog in
  (match IR.validate pushed with
   | Ok () -> ()
   | Error ds ->
       assert_failure
         ("pushed program must validate: "
          ^ String.concat ";"
              (List.map (fun d -> d.Cabol_backend.Diagnostic.message) ds)));
  let rec has_require_and e =
    match e with
    | IR.EBinop (IR.And, _, _, _) -> false
    | IR.ERequire (IR.EBinop (IR.And, _, _, _), _) -> true
    | IR.ERequire (c, _) -> has_require_and c
    | IR.EBinop (_, a, b, _) -> has_require_and a || has_require_and b
    | IR.EIf (a, b, c, _) ->
        has_require_and a || has_require_and b || has_require_and c
    | IR.ELet (_, _, a, b, _) -> has_require_and a || has_require_and b
    | _ -> false
  in
  assert_bool "no ERequire(And) survives pushdown"
    (not (has_require_and pushed.IR.body))

let () =
  run_test_tt_main
    ("require-pushdown"
     >::: [ "and" >:: and_case
          ; "or" >:: or_case
          ; "short-circuit" >:: short_circuit
          ; "if" >:: if_case
          ; "let" >:: let_case
          ; "not" >:: not_case
          ; "nested" >:: nested_case
          ; "match" >:: match_case
          ; "trivial" >:: trivial_case
          ; "sequential" >:: sequential_case
          ; "structural" >:: structural ])
