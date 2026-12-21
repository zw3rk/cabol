(** Wave 4b-1 — general-purpose [Cardano_ir] extensions battery.

    Covers, end to end at both [-O3] and labelled [-O1] through pinned
    [pluc]:

    - [EFoldTree]: rose-tree catamorphism over nested
      [RequireAllOf]/[RequireAnyOf]/[RequireMOf] trees (depth >= 8),
      fused [TfChildList]+[EFold] short-circuiting, [TfChild] chains,
      an [TInt]-result sum tree, malformed tag/arity fail-closed
      rejects, and validation rejects;
    - [Lt]/[Lte]/[Gt]/[Gte] over bytes-like operands
      ([lessThanByteString] / [lessThanEqualsByteString]);
    - first-class ledger collections [TxRedeemers]/[TxDatums] and the
      [ETxInputs]..[ETxDatums] field views, with strict ledger-order
      parity for [EMapAt] (index 0 is the ledger-first entry, never
      the reversed last);
    - pure list ops [EListNil]/[EListCons]/[EListRev]/[EListAt]
      (including [-1] and [len]) and [EMatchList] (including a mixed
      [Rep_sop]/[Rep_data] join);
    - Source Map v3 validation of a compiled artifact. *)

open OUnit2
open Cir_test_support

let mini ?purpose ?(params = []) ?(fns = []) name body =
  {
    IR.prog_name = name; language_id = None;
    purpose;
    script_params = params;
    check_policy = IR.Strict_lengths;
    source_path = "wave4b.cabol";
    fns;
    body;
  }

let o3 = progs

let has_code code ds = List.exists (fun d -> d.D.code = code) ds

let expect_error code prog =
  match IR.validate prog with
  | Ok () -> assert_failure ("expected " ^ code)
  | Error ds -> assert_bool ("expected " ^ code) (has_code code ds)

let req_int name e expected rest =
  reqn name (ebinop IR.Eq e (eint expected)) rest

let req_bytes name e expected rest =
  reqn name (ebinop IR.Eq e (ebytes expected)) rest

let req_bool name e expected rest =
  reqn name (ebinop IR.Eq e (ebool expected)) rest

(* ------------------------------------------------------------------ *)
(* Local TxInfo fixture with ref-inputs / withdrawals / redeemers /   *)
(* datums populated (the shared fixture fixes those fields empty).    *)
(* ------------------------------------------------------------------ *)

let txinfo2 ?(refinputs = []) ?(wdrl = []) ?(redeemers = []) ?(datums = [])
    ~inputs ~outputs ~sigs () =
  uC 0
    [
      uL inputs;
      uL refinputs;
      uL outputs;
      uI 1;
      uM [];
      uL [];
      uM wdrl;
      interval (bound neginf true) (bound posinf true);
      uL (List.map (fun s -> uB s) sigs);
      uM redeemers;
      uM datums;
      uB txid_b;
      uM [];
      uL [];
      nothing;
      nothing;
    ]

let ctx2 ?refinputs ?wdrl ?redeemers ?datums ~inputs ~outputs ~sigs
    ~redeemer ~scriptinfo () =
  uC 0
    [
      txinfo2 ?refinputs ?wdrl ?redeemers ?datums ~inputs ~outputs ~sigs ();
      redeemer;
      scriptinfo;
    ]

let bare ~inputs ~outputs () =
  ctx_of ~inputs ~outputs
    ~range:(interval (bound neginf true) (bound posinf true))
    ~sigs:[] ~redeemer:(uC 1 []) ~scriptinfo:(uC 1 []) ()

let bare2 ?refinputs ?wdrl ?redeemers ?datums ~inputs ~outputs ~sigs () =
  ctx2 ?refinputs ?wdrl ?redeemers ?datums ~inputs ~outputs ~sigs
    ~redeemer:(uC 1 []) ~scriptinfo:(uC 1 []) ()

(* ------------------------------------------------------------------ *)
(* IR builders for the new nodes.                                     *)
(* ------------------------------------------------------------------ *)

let elist_nil ty = IR.EListNil (ty, fresh_sp ())
let elist_cons hd tl = IR.EListCons (hd, tl, fresh_sp ())
let elist_rev e = IR.EListRev (e, fresh_sp ())
let elist_at xs idx = IR.EListAt (xs, idx, fresh_sp ())
let emap_at m idx = IR.EMapAt (m, idx, fresh_sp ())
let etx_inputs = IR.ETxInputs (fresh_sp ())
let etx_refinputs = IR.ETxRefInputs (fresh_sp ())
let etx_outputs = IR.ETxOutputs (fresh_sp ())
let etx_withdrawals = IR.ETxWithdrawals (fresh_sp ())
let etx_signatories = IR.ETxSignatories (fresh_sp ())
let etx_redeemers = IR.ETxRedeemers (fresh_sp ())
let etx_datums = IR.ETxDatums (fresh_sp ())

let ematch_list list nil head tail cons =
  IR.EMatchList
    (
      {
        IR.ml_list = list;
        IR.ml_nil = nil;
        IR.ml_head = head;
        IR.ml_tail = tail;
        IR.ml_cons = cons;
      },
      fresh_sp () )

let ematch_opt elem_ty some_body none_body scrut =
  ematch scrut
    [
      { IR.arm_tag = 0; IR.binders = [ ("v", elem_ty) ]; IR.arm_body = some_body };
      { IR.arm_tag = 1; IR.binders = []; IR.arm_body = none_body };
    ]

(** [EListAt] over ints, unwrapped to [-999] on [None]. *)
let at_int xs idx =
  ematch_opt IR.TInt (evar "v") (eint (-999)) (elist_at xs (eint idx))

let efold_user coll acc_ty init acc elem idx body =
  IR.EFold
    (
      {
        IR.fold_coll = IR.UserList coll;
        IR.fold_acc_ty = acc_ty;
        IR.fold_acc_init = init;
        IR.fold_acc = acc;
        IR.fold_elem = elem;
        IR.fold_index = idx;
        IR.fold_pred = None;
        IR.fold_body = body;
      },
      fresh_sp () )

let efold_coll coll acc_ty init acc elem idx body =
  IR.EFold
    (
      {
        IR.fold_coll = coll;
        IR.fold_acc_ty = acc_ty;
        IR.fold_acc_init = init;
        IR.fold_acc = acc;
        IR.fold_elem = elem;
        IR.fold_index = idx;
        IR.fold_pred = None;
        IR.fold_body = body;
      },
      fresh_sp () )

let efold_tree root result_ty arms =
  IR.EFoldTree
    ({ IR.ft_root = root; IR.ft_result_ty = result_ty; IR.ft_arms = arms }, fresh_sp ())

let tree_arm tag arity fields body =
  { IR.ta_tag = tag; IR.ta_arity = arity; IR.ta_fields = fields; IR.ta_body = body }

(** Data-value expression for [I]/[B]/[Constr]/[List] fixtures. *)
let rec edata_of_data = function
  | U.I n -> eunop IR.IData (IR.EInt (n, fresh_sp ()))
  | U.B s -> eunop IR.BData (ebytes s)
  | U.Constr (tag, fs) ->
      let fields =
        List.fold_right
          (fun f acc -> elist_cons (edata_of_data f) acc)
          fs (elist_nil IR.TOpaqueData)
      in
      ebinop IR.ConstrData (IR.EInt (tag, fresh_sp ())) fields
  | U.DataList xs ->
      let cells =
        List.fold_right
          (fun f acc -> elist_cons (edata_of_data f) acc)
          xs (elist_nil IR.TOpaqueData)
      in
      eunop IR.ListData cells
  | U.Map _ -> assert_failure "edata_of_data: Map fixtures unsupported"

(* ------------------------------------------------------------------ *)
(* IR-1: byte-string comparisons.                                     *)
(* ------------------------------------------------------------------ *)

let test_lt_bytes _ =
  let prog =
    o3
      (mini "lt-bytes"
         (reqn "lt1"
            (ebinop IR.Lt (ebytes (Bytes.of_string "a")) (ebytes (Bytes.of_string "b")))
            (reqn "gt1"
               (ebinop IR.Gt (ebytes (Bytes.of_string "b")) (ebytes (Bytes.of_string "a")))
               (reqn "lte1"
                  (ebinop IR.Lte (ebytes (Bytes.of_string "a")) (ebytes (Bytes.of_string "a")))
                  (reqn "gte1"
                     (ebinop IR.Gte (ebytes (Bytes.of_string "a")) (ebytes (Bytes.of_string "a")))
                     (reqn "lt2"
                        (ebinop IR.Lt
                           (ebytes (Bytes.of_string "\x00\xff"))
                           (ebytes (Bytes.of_string "\x01")))
                        (reqn "lte2"
                           (ebinop IR.Lte (ebytes Bytes.empty) (ebytes Bytes.empty))
                           (reqn "ltint"
                              (ebinop IR.Lt (eint 1) (eint 2))
                              (elet "h" IR.THash32
                                 (IR.ETxId (fresh_sp ()))
                                 (reqn "txid-ge"
                                    (ebinop IR.Gte (evar "h")
                                       (ebytes (Bytes.make 32 'T')))
                                    (reqn "txid-lt"
                                       (ebinop IR.Lt (evar "h")
                                          (ebytes (Bytes.make 32 'U')))
                                       eunit)))))))))))
  in
  check_accept ~label:"lt-bytes all"
    prog
    (bare ~inputs:[] ~outputs:[] ())

let test_lt_bytes_reject _ =
  let prog =
    o3
      (mini "lt-bytes-rej"
         (reqn "ltf"
            (ebinop IR.Lt (ebytes (Bytes.of_string "b")) (ebytes (Bytes.of_string "a")))
            eunit))
  in
  check_reject ~label:"lt-bytes false"
    prog
    (bare ~inputs:[] ~outputs:[] ())

let test_lt_bool_rejected _ =
  let prog =
    mini "lt-bool"
      (elet "_c" IR.TUnit
         (erequire
            (ebinop IR.Lt (ebool true) (ebool false)))
         eunit)
  in
  expect_error "CIR-E-TYPE" prog

(* ------------------------------------------------------------------ *)
(* IR-2: ETx* field views + TxRedeemers/TxDatums collections with      *)
(* strict ledger-order parity.                                        *)
(* ------------------------------------------------------------------ *)

let cred1 = uC 0 [ uB (Bytes.make 28 'C') ]
let cred2 = uC 0 [ uB (Bytes.make 28 'D') ]
let purp1 = uC 2 [ uB (Bytes.make 28 'P') ]
let purp2 = uC 3 [ uB (Bytes.make 28 'Q') ]
let red1_d = uC 0 [ uI 101 ]
let red2_d = uC 0 [ uI 202 ]
let hash1 = Bytes.make 32 '1'
let hash2 = Bytes.make 32 '2'
let datum1_d = uI 1001
let datum2_d = uI 2002
let sig1_b = Bytes.make 28 'a'
let sig2_b = Bytes.make 28 'b'

let ledger_ctx () =
  bare2
    ~refinputs:[ txin 7 (txout (addr_pkh seller_b) 5 [] None) ]
    ~wdrl:[ (cred1, uI 111); (cred2, uI 222) ]
    ~redeemers:[ (purp1, red1_d); (purp2, red2_d) ]
    ~datums:[ (uB hash1, datum1_d); (uB hash2, datum2_d) ]
    ~inputs:[ spent_input; txin 1 (txout (addr_pkh seller_b) 9 [] None) ]
    ~outputs:
      [
        txout (addr_pkh seller_b) 10 [] None;
        txout (addr_pkh seller_b) 20 [] None;
      ]
    ~sigs:[ sig1_b; sig2_b ] ()

let at_wdrl idx =
  ematch_opt
    (IR.TTuple [ IR.TOpaqueData; IR.TInt ])
    (eproject (evar "v") 1)
    (eint (-999))
    (emap_at etx_withdrawals (eint idx))

let at_red_val idx =
  ematch_opt
    (IR.TTuple [ IR.TOpaqueData; IR.TOpaqueData ])
    (eproject (evar "v") 1)
    (eunop IR.IData (eint (-999)))
    (emap_at etx_redeemers (eint idx))

let at_datum_key idx =
  ematch_opt
    (IR.TTuple [ IR.THash32; IR.TOpaqueData ])
    (eproject (evar "v") 0)
    (IR.ETxId (fresh_sp ()))
    (emap_at etx_datums (eint idx))

let at_datum_val idx =
  ematch_opt
    (IR.TTuple [ IR.THash32; IR.TOpaqueData ])
    (eproject (evar "v") 1)
    (eunop IR.IData (eint (-999)))
    (emap_at etx_datums (eint idx))

let test_etx_views _ =
  let prog =
    o3
      (mini "etx-views"
         (req_int "ninputs"
            (IR.EListLen (etx_inputs, fresh_sp ()))
            2
            (req_int "nrefinputs"
               (IR.EListLen (etx_refinputs, fresh_sp ()))
               1
               (req_int "noutputs"
                  (IR.EListLen (etx_outputs, fresh_sp ()))
                  2
                  (req_int "wdrl0" (at_wdrl 0) 111
                     (req_int "wdrl1" (at_wdrl 1) 222
                        (req_int "wdrl2" (at_wdrl 2) (-999)
                           (req_int "wdrlneg" (at_wdrl (-1)) (-999)
                              (req_bytes "sig2"
                                 (ematch_opt IR.TBytes (evar "v")
                                    (ebytes (Bytes.make 28 '\000'))
                                    (elist_at etx_signatories (eint 1)))
                                 sig2_b
                                 (reqn "red0"
                                    (ebinop IR.Eq (at_red_val 0) (edata_of_data red1_d))
                                    (reqn "red0-neq-rev"
                                       (eunop IR.Not
                                          (ebinop IR.Eq (at_red_val 0)
                                             (edata_of_data red2_d)))
                                       (reqn "red1"
                                          (ebinop IR.Eq (at_red_val 1)
                                             (edata_of_data red2_d))
                                          (req_bytes "datum0-key"
                                             (at_datum_key 0) hash1
                                             (reqn "datum0-key-neq-rev"
                                                (eunop IR.Not
                                                   (ebinop IR.Eq
                                                      (at_datum_key 0)
                                                      (ebytes hash2)))
                                                (req_bytes "datum1-key"
                                                   (at_datum_key 1) hash2
                                                   (reqn "datum1-val"
                                                      (ebinop IR.Eq
                                                         (at_datum_val 1)
                                                         (edata_of_data datum2_d))
                                                      eunit))))))))))))))))
  in
  check_accept ~label:"etx views + ledger order" prog (ledger_ctx ())

let test_ledger_collections _ =
  let count_red =
    efold_coll IR.TxRedeemers IR.TInt (eint 0) "acc" "e" "i"
      (ebinop IR.Add (evar "acc") (eint 1))
  in
  let first_datum_key =
    efold_coll IR.TxDatums IR.THash32 (IR.ETxId (fresh_sp ()))
      "acc" "e" "i"
      (eif (ebinop IR.Eq (evar "i") (eint 0))
         (eproject (evar "e") 0) (evar "acc"))
  in
  let find_red2 =
    IR.EFindUnique
      (
        {
          IR.find_coll = IR.TxRedeemers;
          IR.find_elem = "e";
          IR.find_index = "i";
          IR.find_pred =
            ebinop IR.Eq (eproject (evar "e") 1) (edata_of_data red2_d);
          IR.find_ty = IR.TOpaqueData;
          IR.find_body = eproject (evar "e") 0;
        },
        fresh_sp () )
  in
  let prog =
    o3
      (mini "ledger-colls"
         (req_int "redcount" count_red 2
            (req_bytes "first-datum" first_datum_key hash1
               (reqn "find-red2"
                  (ebinop IR.Eq find_red2 (edata_of_data purp2))
                  eunit))))
  in
  check_accept ~label:"TxRedeemers/TxDatums folds" prog (ledger_ctx ())

let test_find_index _ =
  let at i = ebinop IR.Eq (evar "i") (eint i) in
  let find pred result =
    IR.EFindUnique
      ({IR.find_coll = IR.TxRedeemers; find_elem = "e"; find_index = "i";
        find_pred = pred; find_ty = IR.TInt; find_body = result}, fresh_sp ())
  in
  let run expr value = o3 (mini "find-index" (req_int "found" expr value eunit)) in
  let by_value = ebinop IR.Eq (eproject (evar "e") 1) (edata_of_data red2_d) in
  check_accept ~label:"index in predicate" (run (find (at 1) (eint 7)) 7) (ledger_ctx ());
  check_accept ~label:"index in result" (run (find by_value (evar "i")) 1) (ledger_ctx ());
  check_reject ~label:"no match" (run (find (at 2) (eint 7)) 7) (ledger_ctx ());
  check_reject ~label:"multiple matches without index"
    (run (find (ebinop IR.Eq (eint 1) (eint 1)) (eint 7)) 7) (ledger_ctx ())

let test_etx_views_reject _ =
  (* Ledger-order guard: index 0 of datums is hash1, not hash2. *)
  let prog =
    o3
      (mini "etx-rej"
         (req_bytes "wrong-key" (at_datum_key 0) hash2 eunit))
  in
  check_reject ~label:"EMapAt index0 is not reversed last"
    prog (ledger_ctx ())

(* ------------------------------------------------------------------ *)
(* IR-2: pure list ops.                                               *)
(* ------------------------------------------------------------------ *)

let ilist3 =
  elist_cons (eint 10)
    (elist_cons (eint 20) (elist_cons (eint 30) (elist_nil IR.TInt)))

let test_list_ops _ =
  let body =
    elet "xs" (IR.TList IR.TInt) ilist3
      (elet "rev" (IR.TList IR.TInt) (elist_rev (evar "xs"))
         (req_int "at0" (at_int (evar "xs") 0) 10
            (req_int "at1" (at_int (evar "xs") 1) 20
               (req_int "at2" (at_int (evar "xs") 2) 30
                  (req_int "atlen" (at_int (evar "xs") 3) (-999)
                     (req_int "atneg" (at_int (evar "xs") (-1)) (-999)
                        (req_int "rev0" (at_int (evar "rev") 0) 30
                           (req_int "rev2" (at_int (evar "rev") 2) 10
                              (req_int "revlen"
                                 (IR.EListLen (evar "rev", fresh_sp ())) 3
                                 (req_int "emptyat"
                                    (at_int (elist_nil IR.TInt) 0) (-999)
                                    (req_int "orig-after-rev"
                                       (at_int (evar "xs") 0) 10 eunit)))))))))))
  in
  check_accept ~label:"list nil/cons/rev/at"
    (o3 (mini "list-ops" body))
    (bare ~inputs:[] ~outputs:[] ())

let test_list_at_reject _ =
  let prog =
    o3
      (mini "list-at-rej"
         (elet "xs" (IR.TList IR.TInt) ilist3
            (req_int "wrong" (at_int (evar "xs") 1) 99 eunit)))
  in
  check_reject ~label:"EListAt wrong value"
    prog
    (bare ~inputs:[] ~outputs:[] ())

let test_list_cons_mismatch _ =
  let prog =
    mini "list-cons-bad"
      (elet "xs" (IR.TList IR.TInt)
         (elist_cons (ebool true) (elist_nil IR.TInt))
         eunit)
  in
  expect_error "CIR-E-TYPE" prog

let test_emap_at_type _ =
  let prog =
    mini "map-at-bad"
      (elet "x" IR.TOpaqueData
         (emap_at (elist_nil IR.TInt) (eint 0))
         eunit)
  in
  expect_error "CIR-E-TYPE" prog

(* ------------------------------------------------------------------ *)
(* IR-2: EMatchList (including a Rep_sop/Rep_data mixed join).        *)
(* ------------------------------------------------------------------ *)

let test_match_list _ =
  let ys =
    elist_cons (eint 5)
      (elist_cons (eint 7) (elist_cons (eint 9) (elist_nil IR.TInt)))
  in
  let cons_body =
    ebinop IR.Add (evar "head")
      (ebinop IR.Mul (eint 10)
         (IR.EListLen (evar "tail", fresh_sp ())))
  in
  let prog =
    o3
      (mini "match-list"
         (elet "a" IR.TInt
            (ematch_list ys (eint 111) "head" "tail" cons_body)
            (elet "b" IR.TInt
               (ematch_list (elist_nil IR.TInt) (eint 111) "head" "tail"
                  cons_body)
               (req_int "cons" (evar "a") 25
                  (req_int "nil" (evar "b") 111 eunit)))))
  in
  check_accept ~label:"EMatchList cons/nil"
    prog
    (bare ~inputs:[] ~outputs:[] ())

let recty =
  IR.TRecord
    {
      name = "R";
      constr_tag = 0;
      arity = IR.Exact_arity;
      fields = [ ("n", IR.TInt) ];
    }

let test_match_list_mixed_rep _ =
  (* Nil arm is [Rep_data] (a [DecodeData] round-trip); the cons arm
     builds a native SOP record. The join is [Rep_data] and the SOP
     arm must coerce at the join. *)
  let nil_arm =
    eunop (IR.DecodeData recty)
      (eunop (IR.EncodeData recty) (emake_record recty [ eint 3 ]))
  in
  let cons_arm =
    emake_record recty
      [
        ebinop IR.Add (evar "head")
          (ebinop IR.Mul (eint 10)
             (IR.EListLen (evar "tail", fresh_sp ())));
      ]
  in
  let ys =
    elist_cons (eint 5)
      (elist_cons (eint 7) (elist_cons (eint 9) (elist_nil IR.TInt)))
  in
  let mk list =
    o3
      (mini "match-list-mixed"
         (elet "r" recty
            (ematch_list list nil_arm "head" "tail" cons_arm)
            (req_int "field" (eproject (evar "r") 0)
               (if true then 25 else 3) eunit)))
  in
  check_accept ~label:"EMatchList mixed reps (cons)"
    (mk ys)
    (bare ~inputs:[] ~outputs:[] ());
  let prog_nil =
    o3
      (mini "match-list-mixed-nil"
         (elet "r" recty
            (ematch_list (elist_nil IR.TInt) nil_arm "head" "tail" cons_arm)
            (req_int "field" (eproject (evar "r") 0) 3 eunit)))
  in
  check_accept ~label:"EMatchList mixed reps (nil)"
    prog_nil
    (bare ~inputs:[] ~outputs:[] ())

let test_match_list_outputs _ =
  (* Head/tail over the raw [Data] output list: the head is the first
     ledger output and the tail retains the second. *)
  let tail_len =
    ematch_list etx_outputs (eint 0) "head" "tail"
      (IR.EListLen (evar "tail", fresh_sp ()))
  in
  let prog =
    o3
      (mini "match-list-out-t"
         (req_int "tail-len" tail_len 1 eunit))
  in
  check_accept ~label:"EMatchList over TxOutputs"
    prog (ledger_ctx ())

let test_match_list_disagree _ =
  let prog =
    mini "match-list-bad"
      (elet "x" IR.TInt
         (ematch_list (elist_nil IR.TInt) (eint 1) "head" "tail" (ebool true))
         eunit)
  in
  expect_error "CIR-E-TYPE" prog

(* ------------------------------------------------------------------ *)
(* IR-0: EFoldTree.                                                   *)
(* ------------------------------------------------------------------ *)

let good_pkh = Bytes.make 28 'G'
let bad_pkh = Bytes.make 28 'B'

let sig_leaf pkh = uC 0 [ uB pkh ]
let all_of kids = uC 1 [ uL kids ]
let any_of kids = uC 2 [ uL kids ]
let m_of m kids = uC 3 [ uI m; uL kids ]
let not_node kid = uC 4 [ kid ]

let bool_tree_arms () =
  [
    tree_arm 0 IR.Exact_arity [ IR.TfLeaf ("pkh", IR.TBytes) ]
      (ebinop IR.Eq (evar "pkh") (ebytes good_pkh));
    tree_arm 1 IR.Exact_arity [ IR.TfChildList "subs" ]
      (efold_user (evar "subs") IR.TBool (ebool true) "acc" "c" "i"
         (ebinop IR.And (evar "acc") (evar "c")));
    tree_arm 2 IR.Exact_arity [ IR.TfChildList "subs" ]
      (efold_user (evar "subs") IR.TBool (ebool false) "acc" "c" "i"
         (ebinop IR.Or (evar "acc") (evar "c")));
    tree_arm 3 IR.Exact_arity
      [ IR.TfLeaf ("m", IR.TInt); IR.TfChildList "subs" ]
      (ebinop IR.Gte
         (efold_user (evar "subs") IR.TInt (eint 0) "acc" "c" "i"
            (eif (evar "c") (ebinop IR.Add (evar "acc") (eint 1))
               (evar "acc")))
         (evar "m"));
    tree_arm 4 IR.Exact_arity [ IR.TfChild "sub" ]
      (eunop IR.Not (evar "sub"));
  ]

let bool_tree_result () =
  efold_tree
    (IR.ERedeemer (IR.TOpaqueData, fresh_sp ()))
    IR.TBool (bool_tree_arms ())

let bool_prog name expected =
  o3
    (mini name
       (req_bool "tree" (bool_tree_result ()) expected eunit))

let bare_tree ~redeemer =
  ctx2 ~inputs:[] ~outputs:[] ~sigs:[] ~redeemer ~scriptinfo:(uC 1 []) ()

let test_foldtree_bool _ =
  let good = sig_leaf good_pkh in
  let bad = sig_leaf bad_pkh in
  check_accept ~label:"foldtree leaf good"
    (bool_prog "ft-leaf" true)
    (bare_tree ~redeemer:good);
  check_accept ~label:"foldtree allof nested"
    (bool_prog "ft-allof" true)
    (bare_tree ~redeemer:(all_of [ good; all_of [ good; any_of [ bad; good ] ] ]));
  check_accept ~label:"foldtree anyof"
    (bool_prog "ft-anyof" true)
    (bare_tree ~redeemer:(any_of [ bad; bad; good ]));
  check_accept ~label:"foldtree mof 2-of-3"
    (bool_prog "ft-mof" true)
    (bare_tree ~redeemer:(m_of 2 [ good; bad; good ]));
  check_accept ~label:"foldtree mof 2-of-2 false under Not"
    (bool_prog "ft-mof-f" true)
    (bare_tree ~redeemer:(not_node (m_of 2 [ good; bad ])));
  check_accept ~label:"foldtree Not leaf"
    (bool_prog "ft-not" true)
    (bare_tree ~redeemer:(not_node bad))

let test_foldtree_depth _ =
  let rec nest n t = if n = 0 then t else all_of [ nest (n - 1) t ] in
  check_accept ~label:"foldtree depth 9 allof"
    (bool_prog "ft-depth" true)
    (bare_tree ~redeemer:(nest 9 (sig_leaf good_pkh)));
  let rec nest_any n t = if n = 0 then t else any_of [ nest_any (n - 1) t ] in
  check_accept ~label:"foldtree depth 9 anyof"
    (bool_prog "ft-depth-any" true)
    (bare_tree ~redeemer:(nest_any 9 (sig_leaf good_pkh)))

let test_foldtree_rejects _ =
  let good = sig_leaf good_pkh in
  let bad = sig_leaf bad_pkh in
  check_reject ~label:"foldtree allof with bad leaf"
    (bool_prog "ft-rej-allof" true)
    (bare_tree ~redeemer:(all_of [ good; bad ]));
  check_reject ~label:"foldtree bad root tag"
    (bool_prog "ft-rej-tag" true)
    (bare_tree ~redeemer:(uC 9 []));
  check_reject ~label:"foldtree wrong arity leaf"
    (bool_prog "ft-rej-arity" true)
    (bare_tree ~redeemer:(uC 0 [ uB good_pkh; uI 1 ]));
  check_reject ~label:"foldtree child list not a list"
    (bool_prog "ft-rej-childlist" true)
    (bare_tree ~redeemer:(uC 1 [ uI 5 ]));
  check_reject ~label:"foldtree malformed child reached"
    (bool_prog "ft-rej-malformed" true)
    (bare_tree ~redeemer:(all_of [ good; uC 9 [] ]))

let test_foldtree_short_circuit _ =
  let good = sig_leaf good_pkh in
  let bad = sig_leaf bad_pkh in
  (* AllOf [bad, malformed] is false without ever evaluating the
     malformed child (fused && shortcut). *)
  let prog_false =
    o3
      (mini "ft-sc-and"
         (elet "r" IR.TBool (bool_tree_result ())
            (reqn "sc-and" (eunop IR.Not (evar "r")) eunit)))
  in
  check_accept ~label:"foldtree AllOf short-circuit"
    prog_false
    (bare_tree ~redeemer:(all_of [ bad; uC 9 [] ]));
  (* AnyOf [good, malformed] is true without evaluating malformed. *)
  check_accept ~label:"foldtree AnyOf short-circuit"
    (bool_prog "ft-sc-or" true)
    (bare_tree ~redeemer:(any_of [ good; uC 9 [] ]))

let sum_tree_arms () =
  [
    tree_arm 0 IR.Exact_arity [ IR.TfLeaf ("n", IR.TInt) ] (evar "n");
    tree_arm 1 IR.Exact_arity
      [ IR.TfLeaf ("v", IR.TInt); IR.TfChildList "subs" ]
      (ebinop IR.Add (evar "v")
         (efold_user (evar "subs") IR.TInt (eint 0) "acc" "c" "i"
            (ebinop IR.Add (evar "acc") (evar "c"))));
    tree_arm 2 IR.Exact_arity [ IR.TfChild "s" ]
      (ebinop IR.Add (evar "s") (eint 1));
  ]

let sum_leaf n = uC 0 [ uI n ]
let sum_node v kids = uC 1 [ uI v; uL kids ]
let sum_single kid = uC 2 [ kid ]

let test_foldtree_sum _ =
  let tree =
    sum_node 10
      [
        sum_leaf 1;
        sum_single (sum_leaf 2);
        sum_node 100 [ sum_leaf 3 ];
      ]
  in
  let prog =
    o3
      (mini "ft-sum"
         (req_int "sum"
            (efold_tree
               (IR.ERedeemer (IR.TOpaqueData, fresh_sp ()))
               IR.TInt (sum_tree_arms ()))
            117 eunit))
  in
  check_accept ~label:"foldtree int sum (materialized child list)"
    prog
    (bare_tree ~redeemer:tree);
  let rec nest_single n t =
    if n = 0 then t else sum_single (nest_single (n - 1) t)
  in
  let prog2 =
    o3
      (mini "ft-sum-deep"
         (req_int "sumdeep"
            (efold_tree
               (IR.ERedeemer (IR.TOpaqueData, fresh_sp ()))
               IR.TInt (sum_tree_arms ()))
            13 eunit))
  in
  check_accept ~label:"foldtree TfChild chain depth 8"
    prog2
    (bare_tree ~redeemer:(nest_single 8 (sum_leaf 5)))

let test_foldtree_validation _ =
  let root = IR.ERedeemer (IR.TOpaqueData, fresh_sp ()) in
  let leaf_arm =
    tree_arm 0 IR.Exact_arity [ IR.TfLeaf ("n", IR.TInt) ] (evar "n")
  in
  (* Duplicate tags. *)
  expect_error "CIR-E-DUP"
    (mini "ftv-dup"
       (elet "_c" IR.TUnit
          (erequire
             (ebinop IR.Eq
                (efold_tree root IR.TInt [ leaf_arm; leaf_arm ])
                (eint 0)))
          eunit));
  (* Empty arms. *)
  expect_error "CIR-E-ARITY"
    (mini "ftv-empty"
       (elet "_c" IR.TUnit
          (erequire
             (ebinop IR.Eq (efold_tree root IR.TInt []) (eint 0)))
          eunit));
  (* Root not Data. *)
  expect_error "CIR-E-TYPE"
    (mini "ftv-root"
       (elet "_c" IR.TUnit
          (erequire
             (ebinop IR.Eq
                (efold_tree (eint 3) IR.TInt [ leaf_arm ])
                (eint 0)))
          eunit));
  (* Arm body type mismatch. *)
  expect_error "CIR-E-TYPE"
    (mini "ftv-body"
       (elet "_c" IR.TUnit
          (erequire
             (ebinop IR.Eq
                (efold_tree root IR.TBool
                   [
                     tree_arm 0 IR.Exact_arity
                       [ IR.TfLeaf ("n", IR.TInt) ]
                       (evar "n");
                   ])
                (ebool true)))
          eunit));
  (* Duplicate binder within an arm. *)
  expect_error "CIR-E-DUP"
    (mini "ftv-binder"
       (elet "_c" IR.TUnit
          (erequire
             (ebinop IR.Eq
                (efold_tree root IR.TInt
                   [
                     tree_arm 0 IR.Exact_arity
                       [ IR.TfLeaf ("x", IR.TInt); IR.TfChild "x" ]
                       (evar "x");
                   ])
                (eint 0)))
          eunit));
  (* BLS leaf cannot decode from Data. *)
  expect_error "CIR-E-TYPE"
    (mini "ftv-bls"
       (elet "_c" IR.TUnit
          (erequire
             (ebinop IR.Eq
                (efold_tree root IR.TInt
                   [
                     tree_arm 0 IR.Exact_arity
                       [ IR.TfLeaf ("g", IR.TBlsG1) ]
                       (eint 0);
                   ])
                (eint 0)))
          eunit))

(* ------------------------------------------------------------------ *)
(* BF-1/BF-2 regressions (Gate 4c): fused [EFoldTree] double SOP      *)
(* encoding, and [EListCons] encoding by the tail element type.       *)
(* ------------------------------------------------------------------ *)

let t_bf1_res =
  IR.TVariant
    {
      name = "BF1Res";
      arms =
        [
          { IR.arm_tag = 0; arm_name = "Val"; arm_fields = [ ("n", IR.TInt) ] };
          { IR.arm_tag = 1; arm_name = "End"; arm_fields = [] };
        ];
    }

let t_bf1_pair =
  IR.TRecord
    {
      name = "BF1Pair";
      constr_tag = 0;
      arity = IR.Exact_arity;
      fields = [ ("a", IR.TInt); ("b", IR.TInt) ];
    }

(** [DecodeData] leaf body (Rep_data) keeps the fold-tree joined rep
    at [Rep_data] while the fused fold accumulator stays [Rep_sop]
    ([EMakeVariant]/[EMakeRecord] init and body): exactly the BF-1
    shape where [walk] must not encode and [start_app] encodes once. *)
let bf1_leaf_body ty fields =
  eunop (IR.DecodeData ty)
    (ebinop IR.ConstrData (eint 0)
       (List.fold_right
          (fun f acc -> elist_cons (eunop IR.IData f) acc)
          fields (elist_nil IR.TOpaqueData)))

let test_bf1_foldtree_double_encode _ =
  let arms =
    [
      tree_arm 0 IR.Exact_arity [ IR.TfLeaf ("n", IR.TInt) ]
        (bf1_leaf_body t_bf1_res [ evar "n" ]);
      tree_arm 1 IR.Exact_arity [ IR.TfChildList "subs" ]
        (efold_user (evar "subs") t_bf1_res
           (emake_variant t_bf1_res 1 [])
           "acc" "c" "i"
           (eif (ebinop IR.Eq (evar "i") (eint 0)) (evar "acc") (evar "acc")));
    ]
  in
  let root = IR.ERedeemer (IR.TOpaqueData, fresh_sp ()) in
  let prog =
    o3
      (mini "bf1-variant"
         (elet "r" t_bf1_res (efold_tree root t_bf1_res arms)
            (ematch (evar "r")
               [
                 {
                   IR.arm_tag = 0;
                   binders = [ ("v", IR.TInt) ];
                   arm_body =
                     reqn "bf1-val" (ebinop IR.Eq (evar "v") (eint 7)) eunit;
                 };
                 { IR.arm_tag = 1; binders = []; arm_body = eunit };
               ])))
  in
  check_accept ~label:"BF1 variant leaf (not double-encoded)"
    prog (bare_tree ~redeemer:(uC 0 [ uI 7 ]));
  check_accept ~label:"BF1 variant node fused fold (not double-encoded)"
    prog (bare_tree ~redeemer:(uC 1 [ uL [ uC 0 [ uI 1 ]; uC 0 [ uI 2 ] ] ]));
  check_reject ~label:"BF1 variant leaf wrong value" prog
    (bare_tree ~redeemer:(uC 0 [ uI 8 ]));
  (* Pair (TRecord) result through the same fused/Data-join shape. *)
  let parms =
    [
      tree_arm 0 IR.Exact_arity [ IR.TfLeaf ("n", IR.TInt) ]
        (bf1_leaf_body t_bf1_pair [ evar "n"; eint 0 ]);
      tree_arm 1 IR.Exact_arity [ IR.TfChildList "subs" ]
        (efold_user (evar "subs") t_bf1_pair
           (emake_record t_bf1_pair [ eint 3; eint 4 ])
           "acc" "c" "i"
           (eif (ebinop IR.Eq (evar "i") (eint 0)) (evar "acc") (evar "acc")));
    ]
  in
  let pprog =
    o3
      (mini "bf1-pair"
         (req_int "bf1-pair-a"
            (eproject
               (efold_tree
                  (IR.ERedeemer (IR.TOpaqueData, fresh_sp ()))
                  t_bf1_pair parms)
               0)
            3 eunit))
  in
  check_accept ~label:"BF1 pair node fused fold"
    pprog (bare_tree ~redeemer:(uC 1 [ uL [ uC 0 [ uI 9 ] ] ]));
  check_reject ~label:"BF1 pair leaf a is n, not 3" pprog
    (bare_tree ~redeemer:(uC 0 [ uI 9 ]));
  (* Scalar fused fold: arm body is exactly the child fold. *)
  let sarms =
    [
      tree_arm 0 IR.Exact_arity [ IR.TfLeaf ("n", IR.TInt) ] (evar "n");
      tree_arm 1 IR.Exact_arity [ IR.TfChildList "subs" ]
        (efold_user (evar "subs") IR.TInt (eint 0) "acc" "c" "i"
           (ebinop IR.Add (evar "acc") (evar "c")));
    ]
  in
  let sprog =
    o3
      (mini "bf1-scalar"
         (req_int "bf1-scalar-sum"
            (efold_tree
               (IR.ERedeemer (IR.TOpaqueData, fresh_sp ()))
               IR.TInt sarms)
            6 eunit))
  in
  check_accept ~label:"BF1 scalar fused sum"
    sprog
    (bare_tree
       ~redeemer:
         (uC 1 [ uL [ uC 0 [ uI 1 ]; uC 1 [ uL [ uC 0 [ uI 2 ] ] ]; uC 0 [ uI 3 ] ] ]));
  check_reject ~label:"BF1 scalar fused sum wrong" sprog
    (bare_tree ~redeemer:(uC 1 [ uL [ uC 0 [ uI 1 ] ] ]))

let test_bf2_list_cons_head_ty _ =
  (* A [Data]-backed list tail (type [TOpaqueData]) whose head is a
     [Rep_sop] variant/record/option must encode the head by its own
     type, yielding faithful [Constr] cells, not raw SOP lambdas. *)
  let data_tail =
    elet "tl0" IR.TOpaqueData
      (eunop IR.ListData
         (elist_cons (eunop IR.IData (eint 9)) (elist_nil IR.TOpaqueData)))
      (evar "tl0")
  in
  let cell_at idx =
    ematch_opt IR.TOpaqueData (evar "v") (edata_of_data (uC 9 []))
      (elist_at (evar "xs") (eint idx))
  in
  let head_cell = cell_at 0 in
  let tail_cell = cell_at 1 in
  let cases =
    [
      ( "variant",
        elet "tl" IR.TOpaqueData data_tail
          (elist_cons (emake_variant t_bf1_res 0 [ eint 5 ]) (evar "tl")),
        uC 0 [ uI 5 ] );
      ( "record",
        elet "tl" IR.TOpaqueData data_tail
          (elist_cons
             (emake_record t_bf1_pair [ eint 1; eint 2 ])
             (evar "tl")),
        uC 0 [ uI 1; uI 2 ] );
    ]
  in
  List.iter
    (fun (label, lst, cell) ->
      let prog =
        o3
          (mini ("bf2-" ^ label)
             (elet "xs" (IR.TList IR.TOpaqueData) lst
                (reqn ("bf2-" ^ label ^ "-cell")
                   (ebinop IR.Eq head_cell (edata_of_data cell))
                   (reqn ("bf2-" ^ label ^ "-tail")
                      (ebinop IR.Eq tail_cell (edata_of_data (uI 9)))
                      eunit))))
      in
      check_accept ~label:("BF2 " ^ label ^ " head onto Data list")
        prog (bare ~inputs:[] ~outputs:[] ()))
    cases;
  (* [TOption] head from a SOP [EMapLookup]. *)
  let t_map_i = IR.TMap { key = IR.TOpaqueData; value = IR.TInt } in
  let opt_head =
    IR.EMapLookup
      ( IR.EDatum (t_map_i, fresh_sp ()),
        eunop IR.IData (eint 1),
        fresh_sp () )
  in
  let oprog =
    o3
      (mini ~purpose:SC.Spending "bf2-option"
         (elet "tl" IR.TOpaqueData data_tail
            (elet "xs" (IR.TList IR.TOpaqueData)
               (elist_cons opt_head (evar "tl"))
               (reqn "bf2-option-cell"
                  (ebinop IR.Eq head_cell (edata_of_data (uC 0 [ uI 7 ])))
                  eunit))))
  in
  let datum = uM [ (uI 1, uI 7) ] in
  check_accept ~label:"BF2 option head onto Data list" oprog
    (ctx2 ~inputs:[] ~outputs:[] ~sigs:[] ~redeemer:(uC 1 [])
       ~scriptinfo:(scriptinfo_spending spent_ref datum) ());
  check_reject ~label:"BF2 option head lookup misses" oprog
    (ctx2 ~inputs:[] ~outputs:[] ~sigs:[] ~redeemer:(uC 1 [])
       ~scriptinfo:(scriptinfo_spending spent_ref (uM [])) ())

(* ------------------------------------------------------------------ *)
(* Source Map v3 validation over a compiled artifact.                 *)
(* ------------------------------------------------------------------ *)

let test_source_map _ =
  let prog =
    mini "sm-wave4b"
      (reqn "smlt"
         (ebinop IR.Lt (ebytes (Bytes.of_string "a"))
            (ebytes (Bytes.of_string "b")))
         eunit)
  in
  let _out, arts = compile_outcome O.O3 prog in
  match arts.Cabol_backend.Backend_artifacts.source_map_v3 with
  | None -> assert_failure "compiled artifact has no Source Map v3"
  | Some sm -> (
      match
        Cabol_backend.Source_map_v3_reader.decode
          ~empty_policy:Cabol_backend.Source_map_v3_reader.Require_nonempty
          sm
      with
      | Error e ->
          assert_failure
            ("Source Map v3 decode failed: "
            ^ Cabol_backend.Source_map_v3_reader.error_to_string e)
      | Ok _ -> (
          match
            Cabol_backend.Source_map_v3_reader.validate_generated_text
              ~generated_text:arts.Cabol_backend.Backend_artifacts.uplc_text
              sm
          with
          | Error e ->
              assert_failure
                ("Source Map v3 generated-text validation failed: "
                ^ Cabol_backend.Source_map_v3_reader.error_to_string e)
          | Ok _ -> ()))

let suite =
  "cardano_ir_wave4b"
  >::: [
         "lt-bytes" >:: test_lt_bytes;
         "lt-bytes reject" >:: test_lt_bytes_reject;
         "lt-bool validation" >:: test_lt_bool_rejected;
         "etx views + ledger order" >:: test_etx_views;
         "ledger collections" >:: test_ledger_collections;
         "unique search indexes" >:: test_find_index;
         "etx views reject (ledger order)" >:: test_etx_views_reject;
         "list ops" >:: test_list_ops;
         "list-at reject" >:: test_list_at_reject;
         "list-cons mismatch" >:: test_list_cons_mismatch;
         "emap-at type" >:: test_emap_at_type;
         "match-list" >:: test_match_list;
         "match-list mixed reps" >:: test_match_list_mixed_rep;
         "match-list outputs" >:: test_match_list_outputs;
         "match-list disagree" >:: test_match_list_disagree;
         "foldtree bool" >:: test_foldtree_bool;
         "foldtree depth" >:: test_foldtree_depth;
         "foldtree rejects" >:: test_foldtree_rejects;
         "foldtree short-circuit" >:: test_foldtree_short_circuit;
         "foldtree sum" >:: test_foldtree_sum;
         "foldtree validation" >:: test_foldtree_validation;
         "bf1 foldtree double-encode" >:: test_bf1_foldtree_double_encode;
         "bf2 list-cons head type" >:: test_bf2_list_cons_head_ty;
         "source map v3" >:: test_source_map;
       ]

let () = run_test_tt_main suite
