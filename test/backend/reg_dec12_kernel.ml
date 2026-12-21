(** Review 2026-12-12 regressions #4 and #5 (kernel probes).

    #4: a fused fold-tree shortcut must preserve left-to-right
    evaluation. [elem || acc] / [elem && acc] evaluate the child
    recursion (which may reject) before the accumulator can absorb
    the step; only the accumulator-first orders [acc || elem] /
    [acc && elem] may short-circuit.

    #5: representation inference for an inlined helper must use the
    actual argument representations at each call site, not a cached
    return computed for unified (possibly different) argument reps.
    A shared caller returning an inline identity call over a
    native-constructor ([Rep_sop]) producer must agree with its
    callers about SOP vs encoded Data. *)

open OUnit2
open Cir_test_support

let mini ?purpose ?(params = []) ?(fns = []) name body =
  {
    IR.prog_name = name; language_id = None;
    purpose;
    script_params = params;
    check_policy = IR.Lenient_lengths;
    source_path = "wave4a2.cabol";
    fns;
    body;
  }

let bare_ctx ?scriptinfo ?redeemer ?datum ?(inputs = []) () =
  let datum_data =
    match datum with Some d -> d | None -> uC 0 [ uB (Bytes.of_string "seller") ]
  in
  ctx_of ~inputs ~outputs:[]
    ~range:(interval (bound neginf true) (bound posinf true))
    ~sigs:[]
    ~redeemer:(match redeemer with Some r -> r | None -> uC 1 [])
    ~scriptinfo:
      (match scriptinfo with
      | Some si -> si
      | None -> scriptinfo_spending spent_ref datum_data)
    ()

(* ------------------------------------------------------------------ *)
(* #4: fused fold-tree effect ordering.                               *)
(* ------------------------------------------------------------------ *)

let tree_prog ~init ~expected leaf0_body arm_body =
  let arm ta_tag ta_fields ta_body =
    { IR.ta_tag; ta_fields; ta_body; ta_arity = IR.Exact_arity }
  in
  let fold =
    IR.EFold
      ( {
          IR.fold_coll = IR.UserList (evar "children");
          fold_elem = "elem";
          fold_index = "i";
          fold_acc = "acc";
          fold_acc_ty = IR.TBool;
          fold_acc_init = ebool init;
          fold_pred = None;
          fold_body = arm_body;
        },
        fresh_sp () )
  in
  let t =
    IR.EFoldTree
      ( {
          IR.ft_root = IR.ERedeemer (IR.TOpaqueData, fresh_sp ());
          ft_result_ty = IR.TBool;
          ft_arms =
            [
              arm 0 [] leaf0_body;
              arm 1 [] (ereject IR.TBool "leaf reject");
              arm 2 [ IR.TfChildList "children" ] fold;
            ];
        },
        fresh_sp () )
  in
  mini "tree"
    (elet "tres" IR.TBool t
       (erequire (ebinop IR.Eq (evar "tres") (ebool expected))))

let tree_ctx =
  bare_ctx ~redeemer:(uC 2 [ uL [ uC 0 []; uC 1 [] ] ]) ()

let test_tree_or_elem_first_rejects _ =
  let p =
    tree_prog ~init:false ~expected:true (ebool true)
      (ebinop IR.Or (evar "elem") (evar "acc"))
  in
  check_reject ~expect:"leaf reject" ~label:"or elem-first" (progs p)
    tree_ctx

let test_tree_or_acc_first_shortcuts _ =
  let p =
    tree_prog ~init:false ~expected:true (ebool true)
      (ebinop IR.Or (evar "acc") (evar "elem"))
  in
  check_accept ~label:"or acc-first" (progs p) tree_ctx

let test_tree_and_elem_first_rejects _ =
  let p =
    tree_prog ~init:true ~expected:false (ebool false)
      (ebinop IR.And (evar "elem") (evar "acc"))
  in
  check_reject ~expect:"leaf reject" ~label:"and elem-first" (progs p)
    tree_ctx

let test_tree_and_acc_first_shortcuts _ =
  let p =
    tree_prog ~init:true ~expected:false (ebool false)
      (ebinop IR.And (evar "acc") (evar "elem"))
  in
  check_accept ~label:"and acc-first" (progs p) tree_ctx

let test_tree_elem_first_all_true_accepts _ =
  let ctx =
    bare_ctx ~redeemer:(uC 2 [ uL [ uC 0 []; uC 0 [] ] ]) ()
  in
  let p_or =
    tree_prog ~init:false ~expected:true (ebool true)
      (ebinop IR.Or (evar "elem") (evar "acc"))
  in
  check_accept ~label:"or elem-first all-true" (progs p_or) ctx;
  let p_and =
    tree_prog ~init:true ~expected:true (ebool true)
      (ebinop IR.And (evar "elem") (evar "acc"))
  in
  check_accept ~label:"and elem-first all-true" (progs p_and) ctx

(* ------------------------------------------------------------------ *)
(* #5: representation inference for inline helpers.                   *)
(* ------------------------------------------------------------------ *)

let xy_ty =
  IR.TRecord
    {
      name = "XY";
      constr_tag = 0;
      arity = IR.Exact_arity;
      fields = [ "x", IR.TInt ];
    }

let rep_fn fn_name fn_params fn_body =
  { IR.fn_name; fn_params; fn_return = xy_ty; fn_body; fn_span = fresh_sp () }

let mk_fn = rep_fn "mk" [] (emake_record xy_ty [ eint 5 ])
let id_fn = rep_fn "id" [ "a", xy_ty ] (evar "a")

let rep_body last =
  elet "check1" IR.TUnit
    (erequire (ebinop IR.Eq (eproject (ecall "outer" []) 0) (eint 5)))
    (elet "check2" IR.TUnit
       (erequire (ebinop IR.Eq (eproject (ecall "outer" []) 0) (eint 5)))
       last)

let test_rep_inline_identity _ =
  let outer =
    rep_fn "outer" [] (ecall "id" [ ecall "mk" [] ])
  in
  let body =
    rep_body
      (erequire (ebinop IR.Eq (eproject (ecall "mk" []) 0) (eint 5)))
  in
  check_accept ~label:"rep inline id"
    (progs (mini ~fns:[ mk_fn; id_fn; outer ] "rep" body))
    (bare_ctx ())

let test_rep_direct_control _ =
  let outer = rep_fn "outer" [] (ecall "mk" []) in
  let body =
    rep_body
      (erequire (ebinop IR.Eq (eproject (ecall "mk" []) 0) (eint 5)))
  in
  check_accept ~label:"rep direct control"
    (progs (mini ~fns:[ mk_fn; id_fn; outer ] "control" body))
    (bare_ctx ())

let test_rep_inline_data_arg _ =
  (* The same inline identity over a wire-decoded ([Rep_data]) argument:
      inference must follow the actual argument in both directions. *)
  let body =
    erequire
      (ebinop IR.Eq
         (eproject
            (ecall "id" [ IR.EDatum (xy_ty, fresh_sp ()) ])
            0)
         (eint 5))
  in
  check_accept ~label:"rep inline data arg"
    (progs (mini ~purpose:SC.Spending ~fns:[ mk_fn; id_fn ] "repdata" body))
    (bare_ctx ~datum:(uC 0 [ uI 5 ]) ())

let test_rep_shared_identity _ =
  (* Identity called twice (shared) from a shared caller: caller and
      callee must still agree on the representation. *)
  let outer =
    rep_fn "outer" []
      (elet "a" xy_ty (ecall "id" [ ecall "mk" [] ])
         (elet "b" xy_ty (ecall "id" [ ecall "mk" [] ]) (evar "a")))
  in
  let body =
    rep_body
      (erequire (ebinop IR.Eq (eproject (ecall "mk" []) 0) (eint 5)))
  in
  check_accept ~label:"rep shared id"
    (progs (mini ~fns:[ mk_fn; id_fn; outer ] "repshared" body))
    (bare_ctx ())

let suite =
  "dec12-kernel"
  >::: [
         "tree or elem-first rejects" >:: test_tree_or_elem_first_rejects;
         "tree or acc-first shortcuts" >:: test_tree_or_acc_first_shortcuts;
         "tree and elem-first rejects" >:: test_tree_and_elem_first_rejects;
         "tree and acc-first shortcuts" >:: test_tree_and_acc_first_shortcuts;
         "tree elem-first all-true accepts" >::
         test_tree_elem_first_all_true_accepts;
         "rep inline identity accepts" >:: test_rep_inline_identity;
         "rep direct control accepts" >:: test_rep_direct_control;
         "rep inline data arg accepts" >:: test_rep_inline_data_arg;
         "rep shared identity accepts" >:: test_rep_shared_identity;
       ]

let () = run_test_tt_main suite
