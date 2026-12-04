(** Canonical Plutus V3 Value → ADA CPS decoder (private).

    Layout numbers come from [Cabol_kernel.Script_context.Layout]. This
    module does not copy ledger integers into a private table. *)

open Cabol_backend
module C = Cabol_cps.Cps_ast
module Layout = Cabol_kernel.Script_context.Layout

let exact_list sp ~from_var ~expected ~reject ~prefix ~project body =
  let rec build current index =
    if index >= expected then
      let null_k = prefix ^ "_null_k" in
      let is_null = prefix ^ "_is_null" in
      Cps_builder.letcont sp null_k [ is_null ]
        (Cps_builder.if_ sp (Cps_builder.var sp is_null) body
           (Cps_builder.error sp reject))
        (Cps_builder.prim sp C.PNullList
           [ Cps_builder.var sp current ] null_k)
    else
      let tail_k = Printf.sprintf "%s_tk_%d" prefix index in
      let tail = Printf.sprintf "%s_t_%d" prefix index in
      let rest = build tail (index + 1) in
      let after_tail =
        Cps_builder.letcont sp tail_k [ tail ] rest
          (Cps_builder.prim sp C.PTailList
             [ Cps_builder.var sp current ] tail_k)
      in
      match project index with
      | None -> after_tail
      | Some (field_k, field_var) ->
          Cps_builder.letcont sp field_k [ field_var ] after_tail
            (Cps_builder.prim sp C.PHeadList
               [ Cps_builder.var sp current ] field_k)
  in
  build from_var 0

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

let project_value_ada_into sp ~prefix ~value_var ~k_have have_body =
  let n s = prefix ^ "_" ^ s in
  let ada_symbol =
    Cps_builder.value sp (C.VByteString (Bytes.of_string ""))
  in
  let tn_self = n "tn_self" in
  let tn_xs = n "tn_xs" in
  let tn_acc = n "tn_acc" in
  let tn_loop = n "tn_loop" in
  let resume_k = n "resume" in
  let inner_total = n "inner_total" in
  let inner_walk_body =
    Cps_builder.letcont sp (n "tn_nil_k") [ n "tn_nil" ]
      (Cps_builder.if_ sp (Cps_builder.var sp (n "tn_nil"))
         (Cps_builder.cont_app sp resume_k
            [ Cps_builder.var sp tn_acc ])
         (Cps_builder.letcont sp (n "tn_head_k") [ n "tn_head" ]
            (Cps_builder.letcont sp (n "tn_tail_k") [ n "tn_tail" ]
               (Cps_builder.letcont sp (n "tn_data_k") [ n "tn_data" ]
                  (Cps_builder.letcont sp (n "tn_k") [ n "tn" ]
                     (Cps_builder.letcont sp (n "tn_ok_k") [ n "tn_ok" ]
                        (Cps_builder.if_ sp (Cps_builder.var sp (n "tn_ok"))
                           (Cps_builder.letcont sp (n "qty_data_k")
                              [ n "qty_data" ]
                              (Cps_builder.letcont sp (n "qty_k") [ n "qty" ]
                                 (Cps_builder.letcont sp (n "tn_add_k")
                                    [ n "tn_acc2" ]
                                    (C.TApp
                                       ( C.TVar tn_self,
                                         [
                                           Cps_builder.var sp (n "tn_tail");
                                           Cps_builder.var sp (n "tn_acc2");
                                         ] ))
                                    (Cps_builder.prim sp C.PAdd
                                       [
                                         Cps_builder.var sp tn_acc;
                                         Cps_builder.var sp (n "qty");
                                       ]
                                       (n "tn_add_k")))
                                 (Cps_builder.prim sp C.PUnIData
                                    [ Cps_builder.var sp (n "qty_data") ]
                                    (n "qty_k")))
                              (Cps_builder.prim sp C.PSndPair
                                 [ Cps_builder.var sp (n "tn_head") ]
                                 (n "qty_data_k")))
                           (* Skip nonempty token names without decoding qty. *)
                           (C.TApp
                              ( C.TVar tn_self,
                                [
                                  Cps_builder.var sp (n "tn_tail");
                                  Cps_builder.var sp tn_acc;
                                ] )))
                        (Cps_builder.prim sp C.PEqualsByteString
                           [ ada_symbol; Cps_builder.var sp (n "tn") ]
                           (n "tn_ok_k")))
                     (Cps_builder.prim sp C.PUnBData
                        [ Cps_builder.var sp (n "tn_data") ] (n "tn_k")))
                  (Cps_builder.prim sp C.PFstPair
                     [ Cps_builder.var sp (n "tn_head") ] (n "tn_data_k")))
               (Cps_builder.prim sp C.PTailList
                  [ Cps_builder.var sp tn_xs ] (n "tn_tail_k")))
            (Cps_builder.prim sp C.PHeadList
               [ Cps_builder.var sp tn_xs ] (n "tn_head_k"))))
      (Cps_builder.prim sp C.PNullList
         [ Cps_builder.var sp tn_xs ] (n "tn_nil_k"))
  in
  let inner_walk = fix3 ~self:tn_self ~xs:tn_xs ~acc:tn_acc inner_walk_body in
  let sym_self = n "sym_self" in
  let sym_xs = n "sym_xs" in
  let sym_acc = n "sym_acc" in
  let sym_loop = n "sym_loop" in
  let outer_walk_body =
    Cps_builder.letcont sp (n "sym_nil_k") [ n "sym_nil" ]
      (Cps_builder.if_ sp (Cps_builder.var sp (n "sym_nil"))
         (Cps_builder.cont_app sp k_have [ Cps_builder.var sp sym_acc ])
         (Cps_builder.letcont sp (n "sym_head_k") [ n "sym_head" ]
            (Cps_builder.letcont sp (n "sym_tail_k") [ n "sym_tail" ]
               (Cps_builder.letcont sp resume_k [ inner_total ]
                  (Cps_builder.letcont sp (n "sym_add_k") [ n "sym_acc2" ]
                     (C.TApp
                        ( C.TVar sym_self,
                          [
                            Cps_builder.var sp (n "sym_tail");
                            Cps_builder.var sp (n "sym_acc2");
                          ] ))
                     (Cps_builder.prim sp C.PAdd
                        [
                          Cps_builder.var sp sym_acc;
                          Cps_builder.var sp inner_total;
                        ]
                        (n "sym_add_k")))
                  (Cps_builder.letcont sp (n "sym_data_k") [ n "sym_data" ]
                     (Cps_builder.letcont sp (n "sym_k") [ n "sym" ]
                        (Cps_builder.letcont sp (n "inner_map_k")
                           [ n "inner_map" ]
                           (Cps_builder.letcont sp (n "sym_ok_k") [ n "sym_ok" ]
                              (Cps_builder.if_ sp
                                 (Cps_builder.var sp (n "sym_ok"))
                                 (Cps_builder.letcont sp (n "inner_k")
                                    [ n "inner" ]
                                    (C.TLet
                                       ( tn_loop,
                                         inner_walk,
                                         C.TApp
                                           ( C.TVar tn_loop,
                                             [
                                               Cps_builder.var sp (n "inner");
                                               Cps_builder.int sp 0;
                                             ] ) ))
                                    (Cps_builder.prim sp C.PUnMapData
                                       [ Cps_builder.var sp (n "inner_map") ]
                                       (n "inner_k")))
                                 (* Skip non-ADA currency without inner unMapData. *)
                                 (C.TApp
                                    ( C.TVar sym_self,
                                      [
                                        Cps_builder.var sp (n "sym_tail");
                                        Cps_builder.var sp sym_acc;
                                      ] )))
                              (Cps_builder.prim sp C.PEqualsByteString
                                 [ ada_symbol; Cps_builder.var sp (n "sym") ]
                                 (n "sym_ok_k")))
                           (Cps_builder.prim sp C.PSndPair
                              [ Cps_builder.var sp (n "sym_head") ]
                              (n "inner_map_k")))
                        (Cps_builder.prim sp C.PUnBData
                           [ Cps_builder.var sp (n "sym_data") ] (n "sym_k")))
                     (Cps_builder.prim sp C.PFstPair
                        [ Cps_builder.var sp (n "sym_head") ]
                        (n "sym_data_k"))))
               (Cps_builder.prim sp C.PTailList
                  [ Cps_builder.var sp sym_xs ] (n "sym_tail_k")))
            (Cps_builder.prim sp C.PHeadList
               [ Cps_builder.var sp sym_xs ] (n "sym_head_k"))))
      (Cps_builder.prim sp C.PNullList
         [ Cps_builder.var sp sym_xs ] (n "sym_nil_k"))
  in
  let outer_walk = fix3 ~self:sym_self ~xs:sym_xs ~acc:sym_acc outer_walk_body in
  Cps_builder.letcont sp k_have [ "have" ] have_body
    (Cps_builder.letcont sp (n "value_map_k") [ n "value_map" ]
       (C.TLet
          ( sym_loop,
            outer_walk,
            C.TApp
              ( C.TVar sym_loop,
                [
                  Cps_builder.var sp (n "value_map");
                  Cps_builder.int sp 0;
                ] ) ))
       (Cps_builder.prim sp C.PUnMapData
          [ Cps_builder.var sp value_var ] (n "value_map_k")))

let project_txout_ada_into sp ~prefix ~txout_var ~reject ~k_have have_body =
  let n s = prefix ^ "_" ^ s in
  let pair_k = n "pair_k" in
  let pair = n "pair" in
  let tag_k = n "tag_k" in
  let tag = n "tag" in
  let tag_ok_k = n "tag_ok_k" in
  let tag_ok = n "tag_ok" in
  let fields_k = n "fields_k" in
  let fields = n "fields" in
  let value_k = n "value_k" in
  let value = n "value" in
  let decoded =
    project_value_ada_into sp ~prefix:(prefix ^ "v") ~value_var:value ~k_have
      have_body
  in
  let exact =
    exact_list sp ~from_var:fields
      ~expected:(Layout.TxOut.reference_script + 1) ~reject
      ~prefix:(prefix ^ "shape")
      ~project:(fun index ->
        if index = Layout.TxOut.value then Some (value_k, value) else None)
      decoded
  in
  Cps_builder.letcont sp pair_k [ pair ]
    (Cps_builder.letcont sp tag_k [ tag ]
       (Cps_builder.letcont sp tag_ok_k [ tag_ok ]
          (Cps_builder.if_ sp (Cps_builder.var sp tag_ok)
             (Cps_builder.letcont sp fields_k [ fields ] exact
                (Cps_builder.prim sp C.PSndPair
                   [ Cps_builder.var sp pair ] fields_k))
             (Cps_builder.error sp reject))
          (Cps_builder.prim sp C.PEq
             [
               Cps_builder.var sp tag;
               Cps_builder.int sp Layout.TxOut.constr_tag;
             ]
             tag_ok_k))
       (Cps_builder.prim sp C.PFstPair [ Cps_builder.var sp pair ] tag_k))
    (Cps_builder.prim sp C.PUnConstrData
       [ Cps_builder.var sp txout_var ] pair_k)
