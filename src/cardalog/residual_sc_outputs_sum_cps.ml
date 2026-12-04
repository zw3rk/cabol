(** Private OX-H12 outputs-sum CPS builders.

    Layout numbers come from [Cabol_kernel.Script_context.Layout]. This
    module does not copy ledger integers into a private table. The public
    Relcore surface must not export these builders. *)

open Cabol_backend
module C = Cabol_cps.Cps_ast
module Layout = Cabol_kernel.Script_context.Layout

let shape_reject = "residual sc-outputs-sum: malformed ScriptContext"
let overflow_reject = "residual sc-outputs-sum: output list exceeds max_outputs"

let fix3 ~self ~xs ~acc body =
  C.TApp
    ( C.TValue (C.VBuiltin "fix"),
      [
        C.TApp
          ( C.TValue (C.VBuiltin "lambda"),
            [
              C.TVar self;
              C.TApp
                ( C.TValue (C.VBuiltin "lambda"),
                  [
                    C.TVar xs;
                    C.TApp
                      ( C.TValue (C.VBuiltin "lambda"),
                        [ C.TVar acc; body ] );
                  ] );
            ] );
      ] )

(** Count the whole outputs list against [max_outputs] before any threshold
    success. Remaining ≤ 0 on a cons cell is overflow. *)
let preflight sp ~list_var ~max_outputs ~on_ok =
  let walk_body =
    Cps_builder.letcont sp "h12pf_nil_k" [ "h12pf_nil" ]
      (Cps_builder.if_ sp (Cps_builder.var sp "h12pf_nil") on_ok
         (Cps_builder.letcont sp "h12pf_over_k" [ "h12pf_over" ]
            (Cps_builder.if_ sp (Cps_builder.var sp "h12pf_over")
               (Cps_builder.error sp overflow_reject)
               (Cps_builder.letcont sp "h12pf_tl_k" [ "h12pf_tl" ]
                  (Cps_builder.letcont sp "h12pf_rem2_k" [ "h12pf_rem2" ]
                     (C.TApp
                        ( C.TVar "h12pf_self",
                          [
                            Cps_builder.var sp "h12pf_tl";
                            Cps_builder.var sp "h12pf_rem2";
                          ] ))
                     (Cps_builder.prim sp C.PSub
                        [
                          Cps_builder.var sp "h12pf_rem";
                          Cps_builder.int sp 1;
                        ]
                        "h12pf_rem2_k"))
                  (Cps_builder.prim sp C.PTailList
                     [ Cps_builder.var sp "h12pf_xs" ] "h12pf_tl_k")))
            (Cps_builder.prim sp C.PLte
               [ Cps_builder.var sp "h12pf_rem"; Cps_builder.int sp 0 ]
               "h12pf_over_k")))
      (Cps_builder.prim sp C.PNullList
         [ Cps_builder.var sp "h12pf_xs" ] "h12pf_nil_k")
  in
  C.TLet
    ( "h12pf_loop",
      fix3 ~self:"h12pf_self" ~xs:"h12pf_xs" ~acc:"h12pf_rem" walk_body,
      C.TApp
        ( C.TVar "h12pf_loop",
          [
            Cps_builder.var sp list_var;
            Cps_builder.int sp max_outputs;
          ] ) )

let sum_walk sp ~list_var ~threshold ~reject_message =
  let walk_body =
    Cps_builder.letcont sp "h12sum_nil_k" [ "h12sum_nil" ]
      (Cps_builder.if_ sp (Cps_builder.var sp "h12sum_nil")
         (Cps_builder.letcont sp "h12sum_ge_k" [ "h12sum_ok" ]
            (Cps_builder.if_ sp (Cps_builder.var sp "h12sum_ok")
               (Cps_builder.halt sp (Cps_builder.unit sp))
               (Cps_builder.error sp reject_message))
            (Cps_builder.prim sp C.PLte
               [
                 Cps_builder.int sp threshold;
                 Cps_builder.var sp "h12sum_acc";
               ]
               "h12sum_ge_k"))
         (Cps_builder.letcont sp "h12sum_hd_k" [ "h12sum_txout" ]
            (Canonical_value_cps.project_txout_ada_into sp ~prefix:"h12to"
               ~txout_var:"h12sum_txout" ~reject:shape_reject
               ~k_have:"h12sum_have_k"
               (Cps_builder.letcont sp "h12sum_tl_k" [ "h12sum_tl" ]
                  (Cps_builder.letcont sp "h12sum_add_k" [ "h12sum_acc2" ]
                     (C.TApp
                        ( C.TVar "h12sum_self",
                          [
                            Cps_builder.var sp "h12sum_tl";
                            Cps_builder.var sp "h12sum_acc2";
                          ] ))
                     (Cps_builder.prim sp C.PAdd
                        [
                          Cps_builder.var sp "h12sum_acc";
                          Cps_builder.var sp "have";
                        ]
                        "h12sum_add_k"))
                  (Cps_builder.prim sp C.PTailList
                     [ Cps_builder.var sp "h12sum_xs" ] "h12sum_tl_k")))
            (Cps_builder.prim sp C.PHeadList
               [ Cps_builder.var sp "h12sum_xs" ] "h12sum_hd_k")))
      (Cps_builder.prim sp C.PNullList
         [ Cps_builder.var sp "h12sum_xs" ] "h12sum_nil_k")
  in
  C.TLet
    ( "h12sum_loop",
      fix3 ~self:"h12sum_self" ~xs:"h12sum_xs" ~acc:"h12sum_acc" walk_body,
      C.TApp
        ( C.TVar "h12sum_loop",
          [ Cps_builder.var sp list_var; Cps_builder.int sp 0 ] ) )

let after_txinfo_fields sp ~threshold ~(max_outputs : int option) ~reject_message =
  let summed =
    sum_walk sp ~list_var:"h12_out_list" ~threshold ~reject_message
  in
  let walked =
    match max_outputs with
    | None -> summed
    | Some max_outputs ->
        preflight sp ~list_var:"h12_out_list" ~max_outputs ~on_ok:summed
  in
  Canonical_value_cps.exact_list sp ~from_var:"h12ti_fields"
    ~expected:(Layout.TxInfo.treasury_donation + 1) ~reject:shape_reject
    ~prefix:"h12ti"
    ~project:(fun index ->
      if index = Layout.TxInfo.outputs then Some ("h12ti_outs_k", "h12ti_outs")
      else None)
    (Cps_builder.letcont sp "h12ti_unlist_k" [ "h12_out_list" ]
       walked
       (Cps_builder.prim sp C.PUnListData
          [ Cps_builder.var sp "h12ti_outs" ] "h12ti_unlist_k"))

let after_spending_fields sp ~threshold ~(max_outputs : int option) ~reject_message =
  Cps_builder.letcont sp "h12ti_uc_k" [ "h12ti_pair" ]
    (Cps_builder.letcont sp "h12ti_tag_k" [ "h12ti_tag" ]
       (Cps_builder.letcont sp "h12ti_tag_ok_k" [ "h12ti_tag_ok" ]
          (Cps_builder.if_ sp (Cps_builder.var sp "h12ti_tag_ok")
             (Cps_builder.letcont sp "h12ti_fields_k" [ "h12ti_fields" ]
                (after_txinfo_fields sp ~threshold ~max_outputs
                   ~reject_message)
                (Cps_builder.prim sp C.PSndPair
                   [ Cps_builder.var sp "h12ti_pair" ] "h12ti_fields_k"))
             (Cps_builder.error sp shape_reject))
          (Cps_builder.prim sp C.PEq
             [
               Cps_builder.var sp "h12ti_tag";
               Cps_builder.int sp Layout.TxInfo.constr_tag;
             ]
             "h12ti_tag_ok_k"))
       (Cps_builder.prim sp C.PFstPair
          [ Cps_builder.var sp "h12ti_pair" ] "h12ti_tag_k"))
    (Cps_builder.prim sp C.PUnConstrData
       [ Cps_builder.var sp "h12sc_txinfo" ] "h12ti_uc_k")

let after_script_info sp ~threshold ~(max_outputs : int option) ~reject_message =
  Cps_builder.letcont sp "h12si_uc_k" [ "h12si_pair" ]
    (Cps_builder.letcont sp "h12si_tag_k" [ "h12si_tag" ]
       (Cps_builder.letcont sp "h12si_tag_ok_k" [ "h12si_tag_ok" ]
          (Cps_builder.if_ sp (Cps_builder.var sp "h12si_tag_ok")
             (Cps_builder.letcont sp "h12si_fields_k" [ "h12si_fields" ]
                (Canonical_value_cps.exact_list sp ~from_var:"h12si_fields"
                   ~expected:(Layout.ScriptInfo.Spending.maybe_datum_idx + 1)
                   ~reject:shape_reject ~prefix:"h12si"
                   ~project:(fun _ -> None)
                   (after_spending_fields sp ~threshold ~max_outputs
                      ~reject_message))
                (Cps_builder.prim sp C.PSndPair
                   [ Cps_builder.var sp "h12si_pair" ] "h12si_fields_k"))
             (Cps_builder.error sp shape_reject))
          (Cps_builder.prim sp C.PEq
             [
               Cps_builder.var sp "h12si_tag";
               Cps_builder.int sp Layout.ScriptInfo.spending_tag;
             ]
             "h12si_tag_ok_k"))
       (Cps_builder.prim sp C.PFstPair
          [ Cps_builder.var sp "h12si_pair" ] "h12si_tag_k"))
    (Cps_builder.prim sp C.PUnConstrData
       [ Cps_builder.var sp "h12sc_si" ] "h12si_uc_k")

let body (sp : Cps_builder.span) ~(reject_message : string) ~(threshold : int)
    ~(max_outputs : int option) : C.term =
  Cps_builder.letcont sp "h12sc_uc_k" [ "h12sc_pair" ]
    (Cps_builder.letcont sp "h12sc_tag_k" [ "h12sc_tag" ]
       (Cps_builder.letcont sp "h12sc_tag_ok_k" [ "h12sc_tag_ok" ]
          (Cps_builder.if_ sp (Cps_builder.var sp "h12sc_tag_ok")
             (Cps_builder.letcont sp "h12sc_fields_k" [ "h12sc_fields" ]
                (Canonical_value_cps.exact_list sp ~from_var:"h12sc_fields"
                   ~expected:(Layout.ScriptContext.script_info_idx + 1)
                   ~reject:shape_reject ~prefix:"h12sc"
                   ~project:(fun index ->
                     if index = Layout.ScriptContext.txinfo_idx then
                       Some ("h12sc_txinfo_k", "h12sc_txinfo")
                     else if index = Layout.ScriptContext.script_info_idx then
                       Some ("h12sc_si_k", "h12sc_si")
                     else None)
                   (after_script_info sp ~threshold ~max_outputs
                      ~reject_message))
                (Cps_builder.prim sp C.PSndPair
                   [ Cps_builder.var sp "h12sc_pair" ] "h12sc_fields_k"))
             (Cps_builder.error sp shape_reject))
          (Cps_builder.prim sp C.PEq
             [
               Cps_builder.var sp "h12sc_tag";
               Cps_builder.int sp Layout.ScriptContext.constr_tag;
             ]
             "h12sc_tag_ok_k"))
       (Cps_builder.prim sp C.PFstPair
          [ Cps_builder.var sp "h12sc_pair" ] "h12sc_tag_k"))
    (Cps_builder.prim sp C.PUnConstrData
       [ Cps_builder.var sp "ctx" ] "h12sc_uc_k")
