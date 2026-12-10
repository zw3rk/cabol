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
    IR.prog_name = name;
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
       ]

let () = run_test_tt_main suite
