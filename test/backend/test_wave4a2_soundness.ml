(** Wave 4a-2 soundness regressions for the [Cardano_ir_lower]
    optimization pillars (1A–1E):

    - multi-purpose [EDispatch] with a shared (Pillar 1A) helper that
      reads a ledger view through a hidden trailing parameter, plus
      arm-bound subject/ownref checks in the Spending arm;
    - shallow malformed-nested acceptance on [EDatum]/[ERedeemer]
      (unread malformed fields stay accepted, projected ones reject);
    - [Rep_sop]/[Rep_data] coercion and [Eq] across representations,
      including sparse variant tags;
    - incremental TxInfo projection ([PDropList]) fail-closed on a
      short field list;
    - [-O1] vs [-O3] verdict parity and Source Map v3 validity.

    Everything executes through pinned [pluc]. *)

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

let ub s = uB (Bytes.of_string s)

let eb s = ebytes (Bytes.of_string s)

let bare_ctx ?scriptinfo ?redeemer ?datum ?(inputs = []) () =
  let datum_data = match datum with Some d -> d | None -> uC 0 [ ub "seller" ] in
  ctx_of ~inputs ~outputs:[]
    ~range:(interval (bound neginf true) (bound posinf true))
    ~sigs:[]
    ~redeemer:(match redeemer with Some r -> r | None -> uC 1 [])
    ~scriptinfo:
      (match scriptinfo with
      | Some si -> si
      | None -> scriptinfo_spending spent_ref datum_data)
    ()

(** Shared across dispatch arms: reads [EValidTime] (the global
    [cir_tx_7] view) through a hidden trailing parameter and returns
    its interval tag (0). ([EDatum]/[EOwnScriptHash] cannot be used
    in a helper under dispatch: the validator gates them to
    Spending arms/bodies, and [EScriptSubject] is the first payload
    field per purpose — exercised directly in the Spending arm.) *)
let h_common =
  {
    IR.fn_name = "common_tag";
    fn_params = [];
    fn_return = IR.TInt;
    fn_body =
      elet "iv" IR.TOpaqueData (IR.EValidTime (fresh_sp ()))
        (eunop IR.UnConstrTag (evar "iv"));
    fn_span = fresh_sp ();
  }

let dispatch_prog =
  mini ~fns:[ h_common ] "w4a2-dispatch"
    (IR.EDispatch
       ( [
           {
             IR.dispatch_purpose = SC.Spending;
             IR.dispatch_body =
               req
                 (ebinop IR.Eq (ecall "common_tag" []) (eint 0))
                 (req
                    (ebinop IR.Eq
                       (eunop IR.UnConstrTag
                          (IR.EScriptSubject (fresh_sp ())))
                       (eint 0))
                    (req
                       (ebinop IR.Eq
                          (IR.EOwnScriptHash (fresh_sp ()))
                          (ebytes script_h))
                       eunit));
           };
           {
             IR.dispatch_purpose = SC.Proposing;
             IR.dispatch_body =
               req
                 (ebinop IR.Eq (ecall "common_tag" []) (eint 0))
                 eunit;
           };
         ],
         fresh_sp () ))

let test_dispatch_shared_helper _ =
  let program = progs dispatch_prog in
  let datum_data = uC 0 [ ub "seller" ] in
  (* Spending arm: shared helper reads the arm-bound subject (tag 1)
     and the arm-bound ownref resolves our script hash. *)
  check_accept ~label:"dispatch spending shared helper" program
    (bare_ctx ~inputs:[ spent_input ] ~datum:datum_data ());
  (* Proposing arm: same shared lambda, subject tag 5. *)
  check_accept ~label:"dispatch proposing shared helper" program
    (bare_ctx
       ~scriptinfo:(uC 5 [ uL []; just datum_data ])
       ~datum:datum_data ());
  (* Spending arm without our own input rejects (ownref check). *)
  check_reject ~label:"dispatch spending missing own input" program
    (bare_ctx ~datum:datum_data ());
  (* Unhandled purpose (Minting, tag 0) fails closed. *)
  check_reject ~label:"dispatch unhandled minting" program
    (bare_ctx ~scriptinfo:(uC 0 [ uB policy_b ]) ())

(* ------------------------------------------------------------------ *)
(* Shallow malformed-nested acceptance.                               *)
(* ------------------------------------------------------------------ *)

let t_pair =
  IR.TRecord
    {
      name = "Pair";
      constr_tag = 0;
      arity = IR.Exact_arity;
      fields = [ ("a", IR.TInt); ("b", IR.TInt) ];
    }

let test_shallow_malformed _ =
  (* Field 0 is bytes where TInt is declared: nested malformation. *)
  let malformed = uC 0 [ ub "xx"; uI 2 ] in
  let unread =
    mini ~purpose:SC.Spending "w4a2-shallow-unread"
      (elet "d" t_pair (IR.EDatum (t_pair, fresh_sp ())) eunit)
  in
  check_accept ~label:"datum malformed unread accepted"
    (progs unread) (bare_ctx ~datum:malformed ());
  let read =
    mini ~purpose:SC.Spending "w4a2-shallow-read"
      (elet "d" t_pair (IR.EDatum (t_pair, fresh_sp ()))
         (req (ebinop IR.Eq (eproject (evar "d") 0) (eint 5)) eunit))
  in
  check_reject ~label:"datum malformed projected rejects" (progs read)
    (bare_ctx ~datum:malformed ());
  check_accept ~label:"datum wellformed projected accepts" (progs read)
    (bare_ctx ~datum:(uC 0 [ uI 5; uI 2 ]) ());
  (* ERedeemer shallow: malformed nested field unread accepts. *)
  let unread_r =
    mini "w4a2-shallow-redeemer"
      (elet "r" t_pair (IR.ERedeemer (t_pair, fresh_sp ())) eunit)
  in
  check_accept ~label:"redeemer malformed unread accepted"
    (progs unread_r) (bare_ctx ~redeemer:malformed ())

(* ------------------------------------------------------------------ *)
(* Rep_sop / Rep_data coercion and Eq; sparse variant tags.           *)
(* ------------------------------------------------------------------ *)

let t_xy =
  IR.TRecord
    {
      name = "XY";
      constr_tag = 0;
      arity = IR.Exact_arity;
      fields = [ ("a", IR.TInt); ("b", IR.TBytes) ];
    }

let sop_record_eq_prog =
  mini ~purpose:SC.Spending "w4a2-sop-eq"
    (elet "d" t_xy (IR.EDatum (t_xy, fresh_sp ()))
       (req
          (ebinop IR.Eq (evar "d")
             (emake_record t_xy [ eint 5; eb "hi" ]))
          eunit))

let test_sop_data_eq _ =
  let program = progs sop_record_eq_prog in
  check_accept ~label:"sop record eq datum" program
    (bare_ctx ~datum:(uC 0 [ uI 5; ub "hi" ]) ());
  check_reject ~label:"sop record ne datum" program
    (bare_ctx ~datum:(uC 0 [ uI 6; ub "hi" ]) ())

let t_color =
  IR.TVariant
    {
      name = "Color";
      arms =
        [
          { IR.arm_tag = 0; arm_name = "Red"; arm_fields = [] };
          { IR.arm_tag = 1; arm_name = "Green"; arm_fields = [] };
          { IR.arm_tag = 7; arm_name = "Blue"; arm_fields = [] };
        ];
    }

let test_sparse_variant_sop _ =
  let blue = emake_variant t_color 7 [] in
  let prog_eq =
    mini "w4a2-sparse-eq"
      (req (ebinop IR.Eq blue blue) eunit)
  in
  check_accept ~label:"sparse variant sop eq" (progs prog_eq) (bare_ctx ());
  let arm tag body = { IR.arm_tag = tag; binders = []; arm_body = body } in
  let prog_match =
    mini "w4a2-sparse-match"
      (elet "c" t_color blue
         (ematch (evar "c")
            [
              arm 0 (erequire (ebool false));
              arm 1 (erequire (ebool false));
              arm 7 eunit;
            ]))
  in
  check_accept ~label:"sparse variant sop match" (progs prog_match)
    (bare_ctx ());
  (* SOP Blue equals the wire Data Constr 7 redeemer. *)
  let prog_data_eq =
    mini "w4a2-sparse-data-eq"
      (req
         (ebinop IR.Eq (IR.ERedeemer (t_color, fresh_sp ())) blue)
         eunit)
  in
  check_accept ~label:"sop variant eq wire data" (progs prog_data_eq)
    (bare_ctx ~redeemer:(uC 7 []) ());
  check_reject ~label:"sop variant ne wire data" (progs prog_data_eq)
    (bare_ctx ~redeemer:(uC 1 []) ())

let test_sop_encode_data _ =
  let prog =
    mini ~purpose:SC.Spending "w4a2-sop-encode"
      (req
         (ebinop IR.Eq
            (eunop (IR.EncodeData t_xy)
               (emake_record t_xy [ eint 5; eb "hi" ]))
            (IR.EDatum (IR.TOpaqueData, fresh_sp ())))
         eunit)
  in
  check_accept ~label:"sop encodeData eq datum" (progs prog)
    (bare_ctx ~datum:(uC 0 [ uI 5; ub "hi" ]) ())

(* ------------------------------------------------------------------ *)
(* Incremental TxInfo projection: short list fails closed.            *)
(* ------------------------------------------------------------------ *)

let test_short_txinfo _ =
  let count_body =
    elet "p" (IR.TList IR.TOpaqueData)
      (IR.ETxProposals (fresh_sp ()))
      (elet "n" IR.TInt
         (IR.EFold
            ( {
                fold_coll = IR.TxInputs;
                fold_acc_ty = IR.TInt;
                fold_acc_init = eint 0;
                fold_acc = "s";
                fold_elem = "x";
                fold_index = "i";
                fold_pred = None;
                fold_body = ebinop IR.Add (evar "s") (eint 1);
              },
              fresh_sp () ))
         (req (ebinop IR.Eq (evar "n") (eint 0)) eunit))
  in
  let program = progs (mini "w4a2-short-txinfo" count_body) in
  check_accept ~label:"full txinfo fields 0 and 13" program (bare_ctx ());
  (* TxInfo with only 3 fields: field 13 (via one dropList of 13)
     must fail closed, never silently yield a wrong field. *)
  let short_txinfo = uC 0 [ uL []; uL []; uL [] ] in
  let datas =
    [
      short_txinfo;
      uC 1 [];
      scriptinfo_spending spent_ref nothing;
    ]
  in
  check_reject_args ~label:"short txinfo fails closed" program datas

(* ------------------------------------------------------------------ *)
(* -O1 vs -O3 parity and Source Map v3 validity.                      *)
(* ------------------------------------------------------------------ *)

let test_o1_o3_parity _ =
  let p1 = compile_text O.O1 sop_record_eq_prog in
  let p3 = compile_text O.O3 sop_record_eq_prog in
  let good = bare_ctx ~datum:(uC 0 [ uI 5; ub "hi" ]) () in
  let bad = bare_ctx ~datum:(uC 0 [ uI 9; ub "hi" ]) () in
  assert_pluc_accept_args ~label:"parity O1 accept" p1 [ good ];
  assert_pluc_accept_args ~label:"parity O3 accept" p3 [ good ];
  assert_pluc_reject_args ~label:"parity O1 reject" p1 [ bad ];
  assert_pluc_reject_args ~label:"parity O3 reject" p3 [ bad ]

let test_source_map_v3 _ =
  List.iter
    (fun (name, level) ->
      let cfg = { (BC.default ()) with BC.emit_source_map = true } in
      match
        Lower.compile ~requested_optimization:level cfg sop_record_eq_prog
      with
      | Error ds -> assert_failure (name ^ ": compile failed: " ^ diag_text ds)
      | Ok out -> (
          match out.CC.artifacts with
          | None -> assert_failure (name ^ ": no artifacts")
          | Some arts -> (
              match arts.Cabol_backend.Backend_artifacts.source_map_v3 with
              | None -> assert_failure (name ^ ": no source_map_v3")
              | Some sm -> (
                  match
                    Cabol_backend.Source_map_v3_reader.validate_generated_text
                      ~generated_text:
                        arts.Cabol_backend.Backend_artifacts.uplc_text sm
                  with
                  | Ok _ -> ()
                  | Error e ->
                      assert_failure
                        (name ^ ": invalid source map v3: " ^ e.message)))))
    [ ("O1", O.O1); ("O3", O.O3) ]

(* ------------------------------------------------------------------ *)
(* Gate 4a fix pass: B2–B11 regressions (each checked at -O3 plain   *)
(* and -O1 labelled via [progs], plus plain -O1 parity where noted). *)
(* ------------------------------------------------------------------ *)

let outputs_ctx outputs =
  ctx_of ~inputs:[] ~outputs
    ~range:(interval (bound neginf true) (bound posinf true))
    ~sigs:[] ~redeemer:(uC 1 [])
    ~scriptinfo:(scriptinfo_spending spent_ref (uC 0 []))
    ()

let arm_b tag binders body = { IR.arm_tag = tag; binders; arm_body = body }

let t_action_dyn =
  IR.TVariant
    {
      name = "Action";
      arms =
        [
          { IR.arm_tag = 0; arm_name = "A0"; arm_fields = [] };
          { IR.arm_tag = 1; arm_name = "A1"; arm_fields = [] };
        ];
    }

let test_b2_match_result_ty _ =
  (* B2: a Rep_sop match arm returning Pair must encode with Pair's
     tags, not the scrutinee Action's. *)
  let mk tag =
    mini ~purpose:SC.Spending "w4a-fix-b2"
      (elet "res" t_pair
         (ematch (emake_variant t_action_dyn tag [])
            [
              arm_b 0 [] (emake_record t_pair [ eint 1; eint 2 ]);
              arm_b 1 [] (IR.EDatum (t_pair, fresh_sp ()));
            ])
         (req (ebinop IR.Eq (eproject (evar "res") 0) (eint 1)) eunit))
  in
  check_accept ~label:"B2 sop arm encodes as result type" (progs (mk 0))
    (bare_ctx ());
  check_accept ~label:"B2 data arm datum proj 1" (progs (mk 1))
    (bare_ctx ~datum:(uC 0 [ uI 1; uI 2 ]) ());
  check_reject ~label:"B2 data arm datum proj 9" (progs (mk 1))
    (bare_ctx ~datum:(uC 0 [ uI 9; uI 2 ]) ())

let t_v1 =
  IR.TVariant
    {
      name = "V1";
      arms =
        [
          { IR.arm_tag = 0; arm_name = "Z"; arm_fields = [] };
          { IR.arm_tag = 1; arm_name = "O"; arm_fields = [] };
        ];
    }

let t_v2 =
  IR.TVariant
    {
      name = "V2";
      arms =
        [
          { IR.arm_tag = 0; arm_name = "Z"; arm_fields = [] };
          { IR.arm_tag = 7; arm_name = "S"; arm_fields = [] };
        ];
    }

let test_b3_decode_as_rep _ =
  (* B3a: tag 1 of V1 must not be re-encoded as tag 7 of V2. *)
  let mismatched =
    mini "w4a-fix-b3a"
      (req
         (ebinop IR.Eq
            (eunop (IR.DecodeData t_v2) (emake_variant t_v1 1 []))
            (emake_variant t_v2 7 []))
         eunit)
  in
  check_reject ~label:"B3 mismatched variant tag rejects" (progs mismatched)
    (bare_ctx ());
  let matched =
    mini "w4a-fix-b3a-ok"
      (req
         (ebinop IR.Eq
            (eunop (IR.DecodeData t_v1) (emake_variant t_v1 1 []))
            (emake_variant t_v1 1 []))
         eunit)
  in
  check_accept ~label:"B3 matched variant tag accepts" (progs matched)
    (bare_ctx ());
  (* B3b: DecodeData to opaque yields proper Data, no raw Constr. *)
  let opaque =
    mini ~purpose:SC.Spending "w4a-fix-b3b"
      (req
         (ebinop IR.Eq
            (eunop (IR.DecodeData IR.TOpaqueData)
               (emake_record t_pair [ eint 1; eint 2 ]))
            (IR.EDatum (IR.TOpaqueData, fresh_sp ())))
         eunit)
  in
  check_accept ~label:"B3 opaque decode is Data" (progs opaque)
    (bare_ctx ~datum:(uC 0 [ uI 1; uI 2 ]) ());
  check_reject ~label:"B3 opaque decode ne datum" (progs opaque)
    (bare_ctx ~datum:(uC 0 [ uI 1; uI 3 ]) ());
  (* B3c: DecodeData to int from a record rejects cleanly (no crash). *)
  let to_int =
    mini "w4a-fix-b3c"
      (elet "x" IR.TInt
         (eunop (IR.DecodeData IR.TInt)
            (emake_record t_pair [ eint 1; eint 2 ]))
         (req (ebinop IR.Eq (evar "x") (eint 1)) eunit))
  in
  check_reject ~label:"B3 record-as-int rejects cleanly" (progs to_int)
    (bare_ctx ())

let test_b4_map_lookup_key_ty _ =
  (* B4: Rep_sop key encodes with its own type, not the map's
     TOpaqueData key type. *)
  let t_map = IR.TMap { key = IR.TOpaqueData; value = IR.TInt } in
  let t_opt_int =
    IR.TOption { some_tag = 0; none_tag = 1; elem = IR.TInt }
  in
  let prog =
    mini ~purpose:SC.Spending "w4a-fix-b4"
      (elet "r" t_opt_int
         (IR.EMapLookup
            ( IR.EDatum (t_map, fresh_sp ()),
              emake_record t_pair [ eint 1; eint 2 ],
              fresh_sp () ))
         (ematch (evar "r")
            [
              arm_b 0 [ ("x", IR.TInt) ]
                (req (ebinop IR.Eq (evar "x") (eint 42)) eunit);
              arm_b 1 [] (erequire (ebool false));
            ]))
  in
  let present = uM [ (uC 0 [ uI 1; uI 2 ], uI 42) ] in
  check_accept ~label:"B4 sop key lookup hits" (progs prog)
    (bare_ctx ~datum:present ());
  check_reject ~label:"B4 sop key lookup misses" (progs prog)
    (bare_ctx ~datum:(uM []) ())

let test_b5_dispatch_coerce _ =
  (* B5: Rep_sop dispatch arm coerces to Rep_data at the join. *)
  let prog =
    mini "w4a-fix-b5"
      (elet "st" t_pair
         (IR.EDispatch
            ( [
                {
                  IR.dispatch_purpose = SC.Spending;
                  IR.dispatch_body = IR.EDatum (t_pair, fresh_sp ());
                };
                {
                  IR.dispatch_purpose = SC.Minting;
                  IR.dispatch_body = emake_record t_pair [ eint 3; eint 4 ];
                };
              ],
              fresh_sp () ))
         (req (ebinop IR.Eq (eproject (evar "st") 0) (eint 3)) eunit))
  in
  let p = progs prog in
  check_accept ~label:"B5 spending data arm" p
    (bare_ctx ~datum:(uC 0 [ uI 3; uI 4 ]) ());
  check_reject ~label:"B5 spending wrong datum" p
    (bare_ctx ~datum:(uC 0 [ uI 9; uI 4 ]) ());
  check_accept ~label:"B5 minting sop arm coerced" p
    (bare_ctx ~scriptinfo:(uC 0 [ uB policy_b ]) ())

let test_b6_walk_reps_acc _ =
  (* B6: SOP init + Rep_data body (EDatum arm) + shared calls on acc
     must not drift reps between walk_reps and lowering. *)
  let f =
    {
      IR.fn_name = "proj0";
      fn_params = [ ("x", t_pair) ];
      fn_return = IR.TInt;
      fn_body = eproject (evar "x") 0;
      fn_span = fresh_sp ();
    }
  in
  let body =
    eif
      (ebinop IR.Eq (evar "i") (eint 0))
      (IR.EDatum (t_pair, fresh_sp ()))
      (elet "n" IR.TInt
         (ebinop IR.Add (ecall "proj0" [ evar "acc" ]) (ecall "proj0" [ evar "acc" ]))
         (evar "acc"))
  in
  let prog =
    mini ~purpose:SC.Spending ~fns:[ f ] "w4a-fix-b6"
      (elet "res" t_pair
         (IR.EFold
            ( {
                fold_coll = IR.TxOutputs;
                fold_acc_ty = t_pair;
                fold_acc_init = emake_record t_pair [ eint 7; eint 9 ];
                fold_acc = "acc";
                fold_elem = "y";
                fold_index = "i";
                fold_pred = None;
                fold_body = body;
              },
              fresh_sp () ))
         (req (ebinop IR.Eq (eproject (evar "res") 0) (eint 7)) eunit))
  in
  let out = txout (addr_pkh seller_b) 0 [] None in
  (* Two outputs: iteration 1 (i <> 0) runs the shared [proj0] calls
     on [acc] at runtime, not only at compile time. *)
  let ctx d =
    ctx_of ~inputs:[] ~outputs:[ out; out ]
      ~range:(interval (bound neginf true) (bound posinf true))
      ~sigs:[] ~redeemer:(uC 1 [])
      ~scriptinfo:(scriptinfo_spending spent_ref d)
      ()
  in
  let p = progs prog in
  check_accept ~label:"B6 fold acc_rep unified" p (ctx (uC 0 [ uI 7; uI 9 ]));
  check_reject ~label:"B6 fold datum 8 rejects" p (ctx (uC 0 [ uI 8; uI 9 ]));
  (* Plain -O1 parity on the same program. *)
  let p1 = compile_text O.O1 prog in
  assert_pluc_accept_args ~label:"B6 plain O1 accept" p1
    [ ctx (uC 0 [ uI 7; uI 9 ]) ];
  (* EForRange sanity: SOP Pair acc starting at (7,9); each of the
     two iterations adds the index, so (7+0)+1 = 8 lands in field 0
     and the shared [proj0] on [acc] runs at runtime. *)
  let for_prog =
    mini ~purpose:SC.Spending ~fns:[ f ] "w4a-fix-b6-for"
      (elet "res" t_pair
         (IR.EForRange
            ( {
                for_lo = eint 0;
                for_hi = eint 2;
                for_bound = 16;
                for_acc_ty = t_pair;
                for_acc_init = emake_record t_pair [ eint 7; eint 9 ];
                for_acc = "acc";
                for_index = "i";
                for_stop = None; for_body =
                  emake_record t_pair
                    [
                      ebinop IR.Add (ecall "proj0" [ evar "acc" ]) (evar "i");
                      eint 9;
                    ];
              },
              fresh_sp () ))
         (req (ebinop IR.Eq (eproject (evar "res") 0) (eint 8)) eunit))
  in
  check_accept ~label:"B6 for-range acc_rep unified" (progs for_prog) (bare_ctx ());
  (* EMapFold sanity: SOP Pair acc over the two-policy mint map;
     each entry adds 1 via the shared [proj0] on [acc], so 7+1+1 = 9. *)
  let map_prog =
    mini ~purpose:SC.Spending ~fns:[ f ] "w4a-fix-b6-mapfold"
      (elet "res" t_pair
         (IR.EMapFold
            ( {
                map_fold_map = IR.ETxMintData (fresh_sp ());
                map_fold_acc_ty = t_pair;
                map_fold_acc_init = emake_record t_pair [ eint 7; eint 9 ];
                map_fold_acc = "acc";
                map_fold_key = "pol";
                map_fold_value = "inner";
                map_fold_body =
                  emake_record t_pair
                    [
                      ebinop IR.Add (ecall "proj0" [ evar "acc" ]) (eint 1);
                      eint 9;
                    ];
              },
              fresh_sp () ))
         (req (ebinop IR.Eq (eproject (evar "res") 0) (eint 9)) eunit))
  in
  let mint_ctx =
    ctx_of ~mint:[ (uB policy_b, uM [ (uB token_b, uI 9) ]); (uB Bytes.empty, uM []) ]
      ~inputs:[] ~outputs:[]
      ~range:(interval (bound neginf true) (bound posinf true))
      ~sigs:[] ~redeemer:(uC 1 [])
      ~scriptinfo:(scriptinfo_spending spent_ref (uC 0 []))
      ()
  in
  check_accept ~label:"B6 map-fold acc_rep unified" (progs map_prog) mint_ctx

let test_b7_sink_scrutinee _ =
  (* B7: scrutinee reads the datum; arms do not all read it, so the
     datum view must not sink (it is needed before the match). *)
  let arm tag body = { IR.arm_tag = tag; binders = []; arm_body = body } in
  let prog =
    mini ~purpose:SC.Spending "w4a-fix-b7"
      (ematch (IR.EDatum (t_action_dyn, fresh_sp ()))
         [
           arm 0 eunit;
           arm 1
             (req
                (ebinop IR.Eq (IR.ETxFee (fresh_sp ())) (eint 1))
                eunit);
         ])
  in
  let p = progs prog in
  check_accept ~label:"B7 scrutinee datum tag0" p
    (bare_ctx ~datum:(uC 0 []) ());
  check_accept ~label:"B7 scrutinee datum tag1" p
    (bare_ctx ~datum:(uC 1 []) ());
  check_reject ~label:"B7 scrutinee datum tag5" p
    (bare_ctx ~datum:(uC 5 []) ())

let test_b8_split_cache_shadow _ =
  (* B8a: inner EFindUnique elem "o" must not read the outer fold's
     split fields for "o". Outer lovelaces 10,20; inner find (index 1)
     lovelace is always 20; total = (10+20) + (20+20) = 70. *)
  let inner_find =
    IR.EFindUnique
      ( {
          find_coll = IR.TxOutputs;
          find_elem = "o";
          find_index = "fi";
          find_pred = ebinop IR.Eq (evar "fi") (eint 1);
          find_ty = IR.TInt;
          find_body = etxout IR.OutLovelace (evar "o");
        },
        fresh_sp () )
  in
  let mk expected =
    mini "w4a-fix-b8a"
      (elet "n" IR.TInt
         (IR.EFold
            ( {
                fold_coll = IR.TxOutputs;
                fold_acc_ty = IR.TInt;
                fold_acc_init = eint 0;
                fold_acc = "s";
                fold_elem = "o";
                fold_index = "i";
                fold_pred = None;
                fold_body =
                  ebinop IR.Add
                    (ebinop IR.Add (evar "s") (etxout IR.OutLovelace (evar "o")))
                    (elet "inner" IR.TInt inner_find (evar "inner"));
              },
              fresh_sp () ))
         (req (ebinop IR.Eq (evar "n") (eint expected)) eunit))
  in
  let outs =
    [
      txout (addr_pkh seller_b) 10 [] None;
      txout (addr_pkh seller_b) 20 [] None;
    ]
  in
  check_accept ~label:"B8a inner find uses inner fields" (progs (mk 70))
    (outputs_ctx outs);
  check_reject ~label:"B8a outer-leak total 60 rejects" (progs (mk 60))
    (outputs_ctx outs);
  (* B8b: inner fold acc "r" (record B) must not read outer ELet
     "r" (record A, datum field 0 = 5) split fields. *)
  let t_b =
    IR.TRecord
      {
        name = "Bee";
        constr_tag = 1;
        arity = IR.Exact_arity;
        fields = [ ("x", IR.TInt); ("y", IR.TInt) ];
      }
  in
  let mkb expected =
    mini ~purpose:SC.Spending "w4a-fix-b8b"
      (elet "r" t_pair (IR.EDatum (t_pair, fresh_sp ()))
         (req
            (ebinop IR.Eq (eproject (evar "r") 0) (eint 5))
            (elet "res" t_b
               (IR.EFold
                  ( {
                      fold_coll = IR.TxOutputs;
                      fold_acc_ty = t_b;
                      fold_acc_init =
                        eunop (IR.DecodeData t_b)
                          (emake_record t_b [ eint 9; eint 9 ]);
                      fold_acc = "r";
                      fold_elem = "y";
                      fold_index = "yi";
                      fold_pred = None;
                      fold_body =
                        elet "t" IR.TInt (eproject (evar "r") 0)
                          (emake_record t_b [ evar "t"; eint 0 ]);
                    },
                    fresh_sp () ))
               (req (ebinop IR.Eq (eproject (evar "res") 0) (eint expected))
                  eunit))))
  in
  let ctx =
    ctx_of ~inputs:[]
      ~outputs:[ txout (addr_pkh seller_b) 0 [] None ]
      ~range:(interval (bound neginf true) (bound posinf true))
      ~sigs:[] ~redeemer:(uC 1 [])
      ~scriptinfo:
        (scriptinfo_spending spent_ref (uC 0 [ uI 5; uI 6 ]))
      ()
  in
  check_accept ~label:"B8b inner acc uses own fields" (progs (mkb 9)) ctx;
  check_reject ~label:"B8b outer-leak value 5 rejects" (progs (mkb 5)) ctx

let test_b8_fold_acc_eq_elem _ =
  (* Residual B8: fold_acc = fold_elem = "o". The validator binds
     (fold_acc :: fold_elem :: ...), so "o" in the body is the
     accumulator. [lower_fold]'s elem split cache must never prepend
     the elem entry ahead of it. *)
  (* Case A (crash shape): TxOutputs elem is TOpaqueData, acc is the
     Pair record; projecting "o" must read the acc record, not fail
     with "EProject needs a record or tuple" on the opaque elem. *)
  let mk_a expected =
    mini "w4a-fix2-b8a"
      (elet "res" t_pair
         (IR.EFold
            ( {
                fold_coll = IR.TxOutputs;
                fold_acc_ty = t_pair;
                fold_acc_init = emake_record t_pair [ eint 7; eint 9 ];
                fold_acc = "o";
                fold_elem = "o";
                fold_index = "i";
                fold_pred = None;
                fold_body =
                  emake_record t_pair [ eproject (evar "o") 0; eint 0 ];
              },
              fresh_sp () ))
         (req (ebinop IR.Eq (eproject (evar "res") 0) (eint expected)) eunit))
  in
  let outs_a = [ txout (addr_pkh seller_b) 10 [] None ] in
  check_accept ~label:"B8-acc=elem TxOutputs acc wins" (progs (mk_a 7))
    (outputs_ctx outs_a);
  check_reject ~label:"B8-acc=elem TxOutputs wrong value rejects"
    (progs (mk_a 8)) (outputs_ctx outs_a);
  (* Case B (silent shape): UserList of Pair records, acc = elem;
     elem field 0 is 100, acc field 0 is 7. Projecting "o" must read
     the acc (7), never the elem split fields (100). *)
  let mk_b expected =
    mini ~purpose:SC.Spending "w4a-fix2-b8b"
      (elet "res" t_pair
         (IR.EFold
            ( {
                fold_coll =
                  IR.UserList (IR.EDatum (IR.TList t_pair, fresh_sp ()));
                fold_acc_ty = t_pair;
                fold_acc_init = emake_record t_pair [ eint 7; eint 9 ];
                fold_acc = "o";
                fold_elem = "o";
                fold_index = "i";
                fold_pred = None;
                fold_body =
                  emake_record t_pair [ eproject (evar "o") 0; eint 0 ];
              },
              fresh_sp () ))
         (req (ebinop IR.Eq (eproject (evar "res") 0) (eint expected)) eunit))
  in
  let ctx_b =
    ctx_of ~inputs:[] ~outputs:[]
      ~range:(interval (bound neginf true) (bound posinf true))
      ~sigs:[] ~redeemer:(uC 1 [])
      ~scriptinfo:
        (scriptinfo_spending spent_ref (uL [ uC 0 [ uI 100; uI 0 ] ]))
      ()
  in
  check_accept ~label:"B8-acc=elem UserList acc wins" (progs (mk_b 7)) ctx_b;
  check_reject ~label:"B8-acc=elem UserList elem-leak 100 rejects"
    (progs (mk_b 100)) ctx_b

let test_note4_txinproj_on_txout_elem _ =
  (* Note 4: ETxInProj on a TxOutputs fold elem (TOpaqueData, split
     into 4 TxOut fields) must not hit the 2-field TxInInfo split
     cache. Pre-fix, InOutput returns split field 1 (the TxOut
     value), which equals OutValueData, so the body Eq holds and
     the program accepts; post-fix it fails closed at the TxInInfo
     arity check. *)
  let prog =
    mini "w4a-fix2-note4"
      (elet "res" IR.TBool
         (IR.EFold
            ( {
                fold_coll = IR.TxOutputs;
                fold_acc_ty = IR.TBool;
                fold_acc_init = ebool false;
                fold_acc = "s";
                fold_elem = "o";
                fold_index = "i";
                fold_pred = None;
                fold_body =
                  ebinop IR.Eq
                    (IR.ETxInProj (IR.InOutput, evar "o", fresh_sp ()))
                    (etxout IR.OutValueData (evar "o"));
              },
              fresh_sp () ))
         (req (evar "res") eunit))
  in
  let outs = [ txout (addr_pkh seller_b) 10 [] None ] in
  check_reject ~label:"Note4 ETxInProj on TxOut elem fails closed"
    (progs prog) (outputs_ctx outs)

let t_vneg =
  IR.TVariant
    {
      name = "VNeg";
      arms =
        [
          { IR.arm_tag = -1; arm_name = "Neg"; arm_fields = [] };
          { IR.arm_tag = 1; arm_name = "Pos"; arm_fields = [] };
        ];
    }

let t_vbig =
  IR.TVariant
    {
      name = "VBig";
      arms =
        [
          { IR.arm_tag = 0; arm_name = "Z"; arm_fields = [] };
          { IR.arm_tag = 100000; arm_name = "Big"; arm_fields = [] };
        ];
    }

let test_b9_negative_large_tags _ =
  let arm tag body = { IR.arm_tag = tag; binders = []; arm_body = body } in
  (* Negative tag: pluc's argument parser rejects negative Constr
     tags in literal Data, so build the tagged Data at run time with
     [ConstrData]/[ListData] over an empty datum list. This exercises
     both the [lower_match] PEq fallback and [check_tag_arity]. *)
  let neg_data tag =
    ebinop IR.ConstrData (eint tag)
      (IR.EDatum (IR.TList IR.TOpaqueData, fresh_sp ()))
  in
  (* A -1-tagged Data value itself is unconstructible under pluc
     (parser and [constrData] both reject it), so the negative arm is
     exercised compile-time (PEq fallback selected, no Case-table
     omission) and runtime behaviour is pinned at tags 1 and 5. *)
  let direct =
    mini ~purpose:SC.Spending "w4a-fix-b9-neg"
      (elet "v" t_vneg (eunop (IR.DecodeData t_vneg) (neg_data 1))
         (ematch (evar "v")
            [
              arm (-1) (erequire (ebool false));
              arm 1 eunit;
            ]))
  in
  check_accept ~label:"B9 negative-arm variant decode+match accepts"
    (progs direct) (bare_ctx ~datum:(uL []) ());
  let direct5 =
    mini ~purpose:SC.Spending "w4a-fix-b9-neg5"
      (elet "v" t_vneg (eunop (IR.DecodeData t_vneg) (neg_data 5))
         (ematch (evar "v")
            [
              arm (-1) eunit;
              arm 1 eunit;
            ]))
  in
  check_reject ~label:"B9 tag5 decode rejects" (progs direct5)
    (bare_ctx ~datum:(uL []) ());
  (* Large sparse tag: no Case-table bloat in decode or match. *)
  let big =
    mini ~purpose:SC.Spending "w4a-fix-b9-big"
      (elet "v" t_vbig
         (eunop (IR.DecodeData t_vbig) (IR.EDatum (IR.TOpaqueData, fresh_sp ())))
         (ematch (evar "v")
            [
              arm 0 (erequire (ebool false));
              arm 100000 eunit;
            ]))
  in
  let pb = progs big in
  assert_bool "B9 large tag does not bloat Case table"
    (String.length pb.plain < 60000);
  check_accept ~label:"B9 large tag datum accepts" pb
    (bare_ctx ~datum:(uC 100000 []) ());
  check_reject ~label:"B9 large tag wrong datum rejects" pb
    (bare_ctx ~datum:(uC 0 []) ())

let test_b9_trecord_sop_tag0 _ =
  (* B9: TRecord SOP always uses tag 0 internally, whatever
     constr_tag says; canonical Data keeps constr_tag. *)
  let t_recneg =
    IR.TRecord
      {
        name = "RecNeg";
        constr_tag = -1;
        arity = IR.Exact_arity;
        fields = [ ("x", IR.TInt) ];
      }
  in
  let proj =
    mini "w4a-fix-b9-recneg"
      (elet "r" t_recneg (emake_record t_recneg [ eint 42 ])
         (req (ebinop IR.Eq (eproject (evar "r") 0) (eint 42)) eunit))
  in
  check_accept ~label:"B9 record negative tag SOP project" (progs proj)
    (bare_ctx ());
  let t_recbig =
    IR.TRecord
      {
        name = "RecBig";
        constr_tag = 100000;
        arity = IR.Exact_arity;
        fields = [ ("x", IR.TInt) ];
      }
  in
  let enc =
    let fields_data = IR.EDatum (IR.TList IR.TOpaqueData, fresh_sp ()) in
    let big_constr = ebinop IR.ConstrData (eint 100000) fields_data in
    let encoded =
      eunop (IR.EncodeData t_recbig) (emake_record t_recbig [ eint 42 ])
    in
    mini ~purpose:SC.Spending "w4a-fix-b9-recbig-enc"
      (req (ebinop IR.Eq encoded big_constr) eunit)
  in
  check_accept ~label:"B9 record large tag canonical encode" (progs enc)
    (bare_ctx ~datum:(uL [ uI 42 ]) ());
  let projbig =
    mini "w4a-fix-b9-recbig"
      (elet "r" t_recbig (emake_record t_recbig [ eint 42 ])
         (req (ebinop IR.Eq (eproject (evar "r") 0) (eint 42)) eunit))
  in
  let p = progs projbig in
  assert_bool "B9 record large tag does not bloat project Case"
    (String.length p.plain < 60000);
  check_accept ~label:"B9 record large tag SOP project" p (bare_ctx ())

let test_b10_zero_arg_shared_lazy _ =
  (* B10: a 0-arg/0-hidden shared helper called only in an untaken
     branch must not evaluate at validator entry. *)
  let h_reject =
    {
      IR.fn_name = "boom";
      fn_params = [];
      fn_return = IR.TUnit;
      fn_body = ereject IR.TUnit "boom";
      fn_span = fresh_sp ();
    }
  in
  let prog =
    mini ~fns:[ h_reject ] "w4a-fix-b10"
      (eif (ebool true) eunit
         (elet "_a" IR.TUnit (ecall "boom" [])
            (elet "_b" IR.TUnit (ecall "boom" []) eunit)))
  in
  check_accept ~label:"B10 untaken 0-arg helper not evaluated"
    (progs prog) (bare_ctx ());
  (* Positive path: the dummy-unit call shape works when taken. *)
  let h_five =
    {
      IR.fn_name = "five";
      fn_params = [];
      fn_return = IR.TInt;
      fn_body = eint 5;
      fn_span = fresh_sp ();
    }
  in
  let prog2 =
    mini ~fns:[ h_five ] "w4a-fix-b10-pos"
      (elet "x" IR.TInt
         (ebinop IR.Add (ecall "five" []) (ecall "five" []))
         (req (ebinop IR.Eq (evar "x") (eint 10)) eunit))
  in
  check_accept ~label:"B10 taken 0-arg helper works" (progs prog2)
    (bare_ctx ())

let test_b11_dispatch_in_shared_helper _ =
  (* B11: EDispatch inside a shared helper under purpose=None must
     not bubble arm-bound globals into fp_hidden. *)
  let h =
    {
      IR.fn_name = "disp";
      fn_params = [];
      fn_return = IR.TUnit;
      fn_body =
        IR.EDispatch
          ( [
              {
                IR.dispatch_purpose = SC.Spending;
                IR.dispatch_body =
                  req
                    (ebinop IR.Eq
                       (IR.EDatum (IR.TOpaqueData, fresh_sp ()))
                       (IR.EOwnTxOutRef (fresh_sp ())))
                    eunit;
              };
              {
                IR.dispatch_purpose = SC.Minting;
                IR.dispatch_body = eunit;
              };
            ],
            fresh_sp () );
      fn_span = fresh_sp ();
    }
  in
  let prog =
    mini ~fns:[ h ] "w4a-fix-b11"
      (elet "_1" IR.TUnit (ecall "disp" [])
         (elet "_2" IR.TUnit (ecall "disp" []) eunit))
  in
  let p = progs prog in
  check_accept ~label:"B11 dispatch helper spending datum=ownref" p
    (bare_ctx ~inputs:[ spent_input ] ~datum:spent_ref ());
  check_reject ~label:"B11 dispatch helper datum mismatch" p
    (bare_ctx ~inputs:[ spent_input ]
       ~datum:(uC 0 [ uB txid_b; uI 9 ]) ());
  check_accept ~label:"B11 dispatch helper minting arm" p
    (bare_ctx ~scriptinfo:(uC 0 [ uB policy_b ]) ())

let suite =
  "wave4a2_soundness"
  >::: [
         "dispatch-shared-helper" >:: test_dispatch_shared_helper;
         "shallow-malformed" >:: test_shallow_malformed;
         "sop-data-eq" >:: test_sop_data_eq;
         "sparse-variant-sop" >:: test_sparse_variant_sop;
         "sop-encode-data" >:: test_sop_encode_data;
         "short-txinfo" >:: test_short_txinfo;
         "o1-o3-parity" >:: test_o1_o3_parity;
         "source-map-v3" >:: test_source_map_v3;
         "B2 match result ty" >:: test_b2_match_result_ty;
         "B3 decode_as_rep" >:: test_b3_decode_as_rep;
         "B4 map lookup key ty" >:: test_b4_map_lookup_key_ty;
         "B5 dispatch coerce" >:: test_b5_dispatch_coerce;
         "B6 walk_reps acc_rep" >:: test_b6_walk_reps_acc;
         "B7 sink scrutinee" >:: test_b7_sink_scrutinee;
         "B8 split-cache shadow" >:: test_b8_split_cache_shadow;
         "B8 fold_acc=fold_elem" >:: test_b8_fold_acc_eq_elem;
         "Note4 txinproj on txout elem" >:: test_note4_txinproj_on_txout_elem;
         "B9 negative/large tags" >:: test_b9_negative_large_tags;
         "B9 trecord sop tag0" >:: test_b9_trecord_sop_tag0;
         "B10 zero-arg shared lazy" >:: test_b10_zero_arg_shared_lazy;
         "B11 dispatch in shared helper" >:: test_b11_dispatch_in_shared_helper;
       ]

let () = run_test_tt_main suite
