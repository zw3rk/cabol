(** Wave 4d-1: shared CPS V3 runtime combinators.

    Exercises [V3_cps_rt_core] (the cycle-free kernel in [cabol.cps])
    and the [V3_cps_rt] backend facade directly:

    - with a deterministic test builder, [lookup_map] produces the
      canonical fix-walker shape (dispatch, [fstPair]/[equalsData]
      test, [sndPair] hit, tail recursion);
    - with legacy-style pre-allocated names and continuation routing,
      [lookup_map] reproduces the historical [bind_pair_lookup] tree
      exactly (the shape the CABOL goldens pin);
    - [asset_qty_inner] binds [unIData] on the hit path;
    - [interval_fence] keeps the value when closed and shifts by one
      ([PAdd] lower / [PSub] upper) when open;
    - the backend facade emits a located [TCase] dispatch in
      optimized mode and a primop ([PNullList]) dispatch under debug
      labels, and [fold_tree_walk]/[fold_tree_loop] build the
      [fix]/[Case] fold skeleton. *)

open OUnit2
open Cabol_backend

module C = Cabol_cps.Cps_ast
module Core = Cabol_cps.V3_cps_rt_core

(** Deterministic counter builder (raw terms, primop dispatch). *)
let test_ops () =
  let n = ref 0 in
  let fresh base =
    incr n;
    Printf.sprintf "%s_%d" base !n
  in
  let ops : Core.ops =
    {
      prim_bind =
        (fun op args result body ->
          let k = fresh "k" in
          C.TLetCont (k, [ result ], body result, C.TPrimApp (op, args, k)));
      if_ = (fun c t e -> C.TIf (c, t, e));
      var = (fun v -> C.TVar v);
      var_raw = (fun v -> C.TVar v);
      app = (fun f args -> C.TApp (f, args));
      int_term = (fun i -> C.TValue (C.VInt i));
      dispatch =
        (fun ~lst ~empty ~step ->
          let isnil = fresh "isnil" in
          let hd = fresh "hd" in
          let tl = fresh "tl" in
          let kn = fresh "kn" in
          let kh = fresh "kh" in
          let kt = fresh "kt" in
          C.TLetCont
            ( kn,
              [ isnil ],
              C.TIf
                ( C.TVar isnil,
                  empty (),
                  C.TLetCont
                    ( kh,
                      [ hd ],
                      C.TLetCont
                        ( kt,
                          [ tl ],
                          step hd tl (fun t -> t),
                          C.TPrimApp (C.PTailList, [ C.TVar lst ], kt) ),
                      C.TPrimApp (C.PHeadList, [ C.TVar lst ], kh) ) ),
              C.TPrimApp (C.PNullList, [ C.TVar lst ], kn) ));
      fix_let =
        (fun ~self ~params ~body ~fn ~rest ->
          let lam v b = C.TApp (C.TValue (C.VBuiltin "lambda"), [ C.TVar v; b ]) in
          let rec wrap vs b =
            match vs with [] -> b | v :: r -> lam v (wrap r b)
          in
          C.TLet
            ( fn,
              C.TApp (C.TValue (C.VBuiltin "fix"), [ wrap (self :: params) body ]),
              rest fn ));
    }
  in
  (ops, fresh)

let test_names fresh =
  {
    Core.fn = (fun () -> fresh "loop");
    selfv = (fun () -> fresh "self");
    lst = (fun () -> fresh "lxs");
    head_key = (fun () -> fresh "ky");
    matched = (fun () -> fresh "eq");
  }

let contains_prim op term =
  let rec go = function
    | C.TPrimApp (op', _, _) when op' = op -> true
    | C.TPrimApp _ -> false
    | C.TLocated (_, t) -> go t
    | C.TValue _ | C.TVar _ -> false
    | C.TLet (_, e, b) -> go e || go b
    | C.TLetCont (_, _, b, r) -> go b || go r
    | C.TApp (f, args) -> go f || List.exists go args
    | C.TContApp _ -> false
    | C.TIf (c, t, e) -> go c || go t || go e
    | C.TSelect (t, _) -> go t
    | C.TConstr (_, args) -> List.exists go args
    | C.TCase (s, bs) -> go s || List.exists go bs
    | C.TError _ -> false
    | THalt t -> go t
  in
  go (C.strip_locations term)

let contains_case_or_dispatch term =
  let rec go = function
    | C.TCase _ -> true
    | C.TPrimApp (C.PNullList, _, _) -> true
    | C.TPrimApp _ -> false
    | C.TLocated (_, t) -> go t
    | C.TValue _ | C.TVar _ | C.TContApp _ | C.TError _ -> false
    | C.TLet (_, e, b) -> go e || go b
    | C.TLetCont (_, _, b, r) -> go b || go r
    | C.TApp (f, args) -> go f || List.exists go args
    | C.TIf (c, t, e) -> go c || go t || go e
    | C.TSelect (t, _) -> go t
    | C.TConstr (_, args) -> List.exists go args
    | THalt t -> go t
  in
  go (C.strip_locations term)

(** Rebuild the historical legacy [bind_pair_lookup] tree for fixed
    names and compare against the kernel instantiated with
    legacy-style ops (pre-allocated names, routed continuations). *)
let test_legacy_lookup_shape _ctx =
  let fn = "lookup_fn_1" in
  let self = "lookup_self_2" in
  let lst = "lookup_lst_3" in
  let is_empty = "lookup_empty_4" in
  let head_p = "lookup_head_p_5" in
  let head_key = "lookup_key_6" in
  let matched = "lookup_match_7" in
  let tail_p = "lookup_tail_8" in
  let k_null = "lookup_null_k_9" in
  let k_head = "lookup_head_k_10" in
  let k_fst = "lookup_fst_k_11" in
  let k_eq = "lookup_eq_k_12" in
  let k_tail = "lookup_tail_k_13" in
  let pairs = "pairs" in
  let key = C.TVar "key" in
  let match_var = "mv" in
  let body_found = C.TVar "found" in
  let body_default = C.TValue (C.VInt 0) in
  let kn = ref 100 in
  let kval () =
    incr kn;
    Printf.sprintf "v3_k_%d" !kn
  in
  let bind_primop op args result_var body =
    let k = kval () in
    C.TLetCont (k, [ result_var ], body, C.TPrimApp (op, args, k))
  in
  let ops : Core.ops =
    {
      prim_bind =
        (fun op args result_var body ->
          match op with
          | C.PFstPair ->
              C.TLetCont
                ( k_fst,
                  [ result_var ],
                  body result_var,
                  C.TPrimApp (op, args, k_fst) )
          | C.PEqualsData ->
              C.TLetCont
                ( k_eq,
                  [ result_var ],
                  body result_var,
                  C.TPrimApp (op, args, k_eq) )
          | _ -> bind_primop op args result_var (body result_var));
      if_ = (fun c t e -> C.TIf (c, t, e));
      var = (fun v -> C.TVar v);
      var_raw = (fun v -> C.TVar v);
      app = (fun f args -> C.TApp (f, args));
      int_term = (fun i -> C.TValue (C.VInt i));
      dispatch =
        (fun ~lst:lstv ~empty ~step ->
          assert_equal lst lstv;
          C.TLetCont
            ( k_null,
              [ is_empty ],
              C.TIf
                ( C.TVar is_empty,
                  empty (),
                  C.TLetCont
                    ( k_head,
                      [ head_p ],
                      step head_p tail_p (fun t ->
                          C.TLetCont
                            ( k_tail,
                              [ tail_p ],
                              t,
                              C.TPrimApp (C.PTailList, [ C.TVar lstv ], k_tail) )),
                      C.TPrimApp (C.PHeadList, [ C.TVar lstv ], k_head) ) ),
              C.TPrimApp (C.PNullList, [ C.TVar lstv ], k_null) ));
      fix_let =
        (fun ~self:s ~params ~body ~fn:f ~rest ->
          let lam v b = C.TApp (C.TValue (C.VBuiltin "lambda"), [ C.TVar v; b ]) in
          let rec wrap vs b =
            match vs with [] -> b | v :: r -> lam v (wrap r b)
          in
          C.TLet
            ( f,
              C.TApp (C.TValue (C.VBuiltin "fix"), [ wrap (s :: params) body ]),
              rest f ));
    }
  in
  let names : Core.lookup_names =
    {
      fn = (fun () -> fn);
      selfv = (fun () -> self);
      lst = (fun () -> lst);
      head_key = (fun () -> head_key);
      matched = (fun () -> matched);
    }
  in
  let got =
    Core.lookup_map ops names ~found_var:(fun () -> match_var) ~pairs:pairs
      ~key:key
      (fun _ -> body_found)
      (fun () -> body_default)
  in
  kn := 100;
  (* Historical tree (pre-extraction [bind_pair_lookup] body). *)
  let walker_body =
    C.TLetCont
      ( k_null,
        [ is_empty ],
        C.TIf
          ( C.TVar is_empty,
            body_default,
            C.TLetCont
              ( k_head,
                [ head_p ],
                C.TLetCont
                  ( k_fst,
                    [ head_key ],
                    C.TLetCont
                      ( k_eq,
                        [ matched ],
                        C.TIf
                          ( C.TVar matched,
                            bind_primop C.PSndPair [ C.TVar head_p ] match_var
                              body_found,
                            C.TLetCont
                              ( k_tail,
                                [ tail_p ],
                                C.TApp (C.TVar self, [ C.TVar tail_p ]),
                                C.TPrimApp (C.PTailList, [ C.TVar lst ], k_tail) ) ),
                        C.TPrimApp
                          ( C.PEqualsData,
                            [ C.TVar head_key; key ],
                            k_eq ) ),
                    C.TPrimApp (C.PFstPair, [ C.TVar head_p ], k_fst) ),
                C.TPrimApp (C.PHeadList, [ C.TVar lst ], k_head) ) ),
        C.TPrimApp (C.PNullList, [ C.TVar lst ], k_null) )
  in
  let fix_term =
    C.TApp
      ( C.TValue (C.VBuiltin "fix"),
        [
          C.TApp
            ( C.TValue (C.VBuiltin "lambda"),
              [
                C.TVar self;
                C.TApp
                  ( C.TValue (C.VBuiltin "lambda"), [ C.TVar lst; walker_body ] );
              ] );
        ] )
  in
  let expected =
    C.TLet (fn, fix_term, C.TApp (C.TVar fn, [ C.TVar pairs ]))
  in
  assert_equal expected got

let test_lookup_shape _ctx =
  let ops, fresh = test_ops () in
  let term =
    Core.lookup_map ops (test_names fresh)
      ~found_var:(fun () -> fresh "vl")
      ~pairs:"pairs" ~key:(C.TVar "key")
      (fun v -> C.TVar v)
      (fun () -> C.TValue (C.VInt 0))
  in
  assert_bool "fstPair probe" (contains_prim C.PFstPair term);
  assert_bool "equalsData probe" (contains_prim C.PEqualsData term);
  assert_bool "sndPair hit" (contains_prim C.PSndPair term);
  assert_bool "tailList recursion" (contains_prim C.PTailList term);
  assert_bool "nullList dispatch" (contains_case_or_dispatch term)

let test_asset_qty_inner _ctx =
  let ops, fresh = test_ops () in
  let lookup pairs key _fv on_found on_absent =
    Core.lookup_map ops (test_names fresh) ~found_var:(fun () -> fresh "vl")
      ~pairs:pairs ~key:key on_found on_absent
  in
  let term =
    Core.asset_qty_inner ops ~lookup ~pairs:"inner" ~name:(C.TVar "tok")
      ~found_var:(fun () -> fresh "qtyd")
      ~amount:(fun () -> fresh "q")
      ~yield:(fun q -> C.TVar q)
      ~yield_zero:(C.TValue (C.VInt 0))
  in
  assert_bool "unIData on hit" (contains_prim C.PUnIData term);
  assert_bool "equalsData probe" (contains_prim C.PEqualsData term)

let test_interval_fence _ctx =
  let ops, _fresh = test_ops () in
  let lower =
    Core.interval_fence ops ~shift:C.PAdd ~value:"t"
      ~is_closed:(C.TVar "closed")
      ~shifted:(fun () -> "t1")
      ~on_value:(fun v -> C.TVar v)
  in
  assert_bool "lower shifts with PAdd" (contains_prim C.PAdd lower);
  assert_bool "lower keeps value (no PSub)" (not (contains_prim C.PSub lower));
  (match C.strip_locations lower with
  | C.TIf (C.TVar "closed", C.TVar "t", _) -> ()
  | _ -> assert_failure "closed branch must yield the raw value");
  let upper =
    Core.interval_fence ops ~shift:C.PSub ~value:"t"
      ~is_closed:(C.TVar "closed")
      ~shifted:(fun () -> "t1")
      ~on_value:(fun v -> C.TVar v)
  in
  assert_bool "upper shifts with PSub" (contains_prim C.PSub upper)

let test_backend_facade _ctx =
  let n = ref 0 in
  let fresh base =
    incr n;
    Printf.sprintf "cir_%s_%d" base !n
  in
  let span = Cps_builder.synthetic_span () in
  let lam_wrap params body =
    List.fold_right
      (fun p b -> C.TApp (C.TValue (C.VBuiltin "lambda"), [ C.TVar p; b ]))
      params body
  in
  let fix_app self params body =
    let lam v b = C.TApp (C.TValue (C.VBuiltin "lambda"), [ C.TVar v; b ]) in
    let rec wrap vs b =
      match vs with [] -> b | v :: r -> lam v (wrap r b)
    in
    C.TApp (C.TValue (C.VBuiltin "fix"), [ wrap (self :: params) body ])
  in
  let ops =
    V3_cps_rt.make_ops ~fresh ~span ~debug_labels:false ~lam_wrap ~fix_app
  in
  let term =
    V3_cps_rt.lookup_map ops
      ~names:(V3_cps_rt.lookup_names ~fresh)
      ~found_var:(fun () -> fresh "vl")
      ~pairs:"pairs" ~key:(C.TVar "key")
      (fun v -> C.TVar v)
      (fun () -> C.TValue (C.VInt 0))
  in
  assert_bool "optimized dispatch is TCase"
    (let rec go = function
       | C.TLocated (_, t) -> go t
       | C.TPrimApp _ -> false
       | C.TCase _ -> true
       | C.TValue _ | C.TVar _ -> false
       | C.TLet (_, e, b) -> go e || go b
       | C.TLetCont (_, _, b, r) -> go b || go r
       | C.TApp (f, args) -> go f || List.exists go args
       | C.TContApp _ -> false
       | C.TIf (c, t, e) -> go c || go t || go e
       | C.TSelect (t, _) -> go t
       | C.TConstr (_, args) -> List.exists go args
       | C.TError _ -> false
       | C.THalt t -> go t
     in
     go term);
  let ops_debug =
    V3_cps_rt.make_ops ~fresh ~span ~debug_labels:true ~lam_wrap ~fix_app
  in
  let walk =
    V3_cps_rt.fold_tree_walk ops_debug ~lst:"xs"
      ~empty:(fun () -> C.TVar "acc")
      ~step:(fun hd tl _r -> C.TApp (C.TVar "self", [ C.TVar hd; C.TVar tl ]))
  in
  assert_bool "debug dispatch probes PNullList" (contains_prim C.PNullList walk);
  let loop =
    V3_cps_rt.fold_tree_loop ops_debug ~self:"self" ~params:[ "xs"; "acc" ]
      ~walk ~fn:"loopv" ~rest:(fun f -> C.TVar f)
  in
  assert_bool "fold loop contains dispatch" (contains_case_or_dispatch loop)

let suite =
  "v3_cps_rt"
  >::: [
         "legacy lookup shape" >:: test_legacy_lookup_shape;
         "lookup shape" >:: test_lookup_shape;
         "asset_qty_inner" >:: test_asset_qty_inner;
         "interval_fence" >:: test_interval_fence;
         "backend facade" >:: test_backend_facade;
       ]

let () = run_test_tt_main suite
