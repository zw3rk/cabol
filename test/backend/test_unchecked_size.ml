(** [--unchecked] is a size optimization: its Flat size must never
    exceed the default checked build of the same program, at [-O0]
    or [-O3]. The subject is a spending validator whose datum is
    decoded and whose owner field is signer-checked (the signer fold
    is the [signer_fold_unchecked] fast path under an unchecked
    policy). Checked output must be byte-identical whether or not an
    unchecked compile ran before it (no ambient threshold state). *)

open OUnit2
open Cir_test_support

module CP = Cabol_common.Check_policy
module Level = Cabol_common.Optimization_level

let t_datum =
  IR.TRecord
    {
      name = "Datum";
      constr_tag = 0;
      arity = IR.Exact_arity;
      fields = [ ("owner", IR.THash28); ("amount", IR.TInt) ];
    }

let signed_fold target =
  IR.EFold
    ( {
        fold_coll = IR.TxSignatories;
        fold_acc_ty = IR.TBool;
        fold_acc_init = ebool false;
        fold_acc = "acc";
        fold_elem = "sg";
        fold_index = "idx";
        fold_pred = None;
        fold_body = ebinop IR.Or (evar "acc") (ebinop IR.Eq (evar "sg") target);
      },
      fresh_sp () )

let program =
  {
    IR.prog_name = "unchecked-size"; language_id = None;
    purpose = Some SC.Spending;
    script_params = [];
    check_policy = IR.Strict_lengths;
    source_path = "unchecked-size.cabol";
    fns = [];
    body =
      elet "d" t_datum (IR.EDatum (t_datum, fresh_sp ()))
        (req
           (ebinop IR.And
              (signed_fold (eproject (evar "d") 0))
              (ebinop IR.Gt (eproject (evar "d") 1) (eint 0)))
           eunit);
  }

let unchecked_policy =
  let p =
    CP.merge ~cli:{ CP.empty_cli with unchecked = CP.all } ~source:[]
  in
  CP.with_d2_for_level Level.O3 p

let flat_bytes (out : CC.compile_outcome) =
  match out.CC.artifacts with
  | None -> assert_failure "compile produced no artifacts"
  | Some a -> (
      match
        Cabol_uplc.Flat_encode.encode_program
          a.Cabol_backend.Backend_artifacts.uplc_program.version
          a.Cabol_backend.Backend_artifacts.uplc_program.term
      with
      | None -> assert_failure "term does not encode"
      | Some bs -> Bytes.length bs)

let compile_checked level =
  match
    Lower.compile ~requested_optimization:level (BC.default ()) program
  with
  | Ok out -> (flat_bytes out, out)
  | Error _ -> assert_failure "checked compile failed"

let compile_unchecked level =
  match
    Lower.compile ~requested_optimization:level
      ~cabol_checks:(CP.with_d2_for_level level unchecked_policy)
      (BC.default ()) program
  with
  | Ok out -> flat_bytes out
  | Error _ -> assert_failure "unchecked compile failed"

let test_unchecked_never_larger level _ =
  let checked, _ = compile_checked level in
  let unchecked = compile_unchecked level in
  assert_bool
    (Printf.sprintf "unchecked (%d) <= checked (%d) at %s" unchecked checked
       (Level.to_string level))
    (unchecked <= checked)

let test_checked_byte_identical _ =
  let _, first = compile_checked Level.O3 in
  ignore (compile_unchecked Level.O3);
  ignore (compile_unchecked Level.O0);
  let _, second = compile_checked Level.O3 in
  let text_of o =
    match o.CC.artifacts with
    | Some a -> a.Cabol_backend.Backend_artifacts.uplc_text
    | None -> assert_failure "compile produced no artifacts"
  in
  assert_equal ~msg:"checked bytes unchanged by unchecked compiles"
    (text_of first) (text_of second)

(* A subset policy is a semantic opt-out, not the size optimization:
   its named classes stay elided even when the organic term is larger,
   so it must never be replaced by the checked artifact. *)
let test_subset_policy_keeps_elision level _ =
  let text_of o =
    match o.CC.artifacts with
    | Some a -> a.Cabol_backend.Backend_artifacts.uplc_text
    | None -> assert_failure "compile produced no artifacts"
  in
  let _, checked = compile_checked level in
  let subset =
    CP.merge ~cli:{ CP.empty_cli with unchecked = [ CP.Field_kinds ] } ~source:[]
  in
  match
    Lower.compile ~requested_optimization:level
      ~cabol_checks:(CP.with_d2_for_level level subset) (BC.default ()) program
  with
  | Ok out ->
      assert_bool "subset unchecked differs from checked"
        (text_of out <> text_of checked)
  | Error _ -> assert_failure "subset compile failed"

(* Ledger-arity elision: a spending validator whose validity fence
   reads the datum amount. Unchecked builds elide the exact-arity and
   tag checks on the ledger interval/bound shapes, and the exact-arity
   tail of the datum record. The datum constructor tag stays checked.
   Business verdicts on well-formed contexts must agree with checked
   builds, while surplus malformed fields are tolerated only unchecked
   (the documented --unchecked divergence). *)

let fence_program =
  {
    IR.prog_name = "unchecked-fence"; language_id = None;
    purpose = Some SC.Spending;
    script_params = [];
    check_policy = IR.Strict_lengths;
    source_path = "unchecked-fence.cabol";
    fns = [];
    body =
      elet "d" t_datum (IR.EDatum (t_datum, fresh_sp ()))
        (req
           (ebinop IR.And
              (efence IR.StartsAfter (eproject (evar "d") 1))
              (signed_fold (eproject (evar "d") 0)))
           eunit);
  }

let owner_b = Bytes.make 28 'O'

let fence_ctx ?(datum_extra = []) ~range ~sigs () =
  let datum = uC 0 ([ uB owner_b; uI 100 ] @ datum_extra) in
  ctx_of ~inputs:[] ~outputs:[] ~range ~sigs ~redeemer:(uC 0 [])
    ~scriptinfo:(scriptinfo_spending spent_ref datum) ()

let compile_both level prog =
  let checked = compile_text level prog in
  let unchecked =
    compile_text
      ~cabol_checks:(CP.with_d2_for_level Level.O3 unchecked_policy) level
      prog
  in
  (checked, unchecked)

let test_fence_unchecked_smaller _ =
  let checked, _ = compile_checked Level.O3 in
  let unchecked =
    match
      Lower.compile ~requested_optimization:Level.O3
        ~cabol_checks:(CP.with_d2_for_level Level.O3 unchecked_policy)
        (BC.default ()) fence_program
    with
    | Ok out -> flat_bytes out
    | Error _ -> assert_failure "unchecked fence compile failed"
  in
  ignore checked;
  let checked_fence =
    match
      Lower.compile ~requested_optimization:Level.O3 (BC.default ())
        fence_program
    with
    | Ok out -> flat_bytes out
    | Error _ -> assert_failure "checked fence compile failed"
  in
  assert_bool
    (Printf.sprintf "fence unchecked (%d) < checked (%d)" unchecked
       checked_fence)
    (unchecked < checked_fence)

let test_fence_differential _ =
  let checked, unchecked = compile_both Level.O3 fence_program in
  let both_accept label ctx =
    assert_pluc_accept ~label:("checked " ^ label) checked ctx;
    assert_pluc_accept ~label:("unchecked " ^ label) unchecked ctx
  in
  let both_reject label ctx =
    assert_pluc_reject ~label:("checked " ^ label) checked ctx;
    assert_pluc_reject ~label:("unchecked " ^ label) unchecked ctx
  in
  let closed_lo t = bound (finite t) true in
  let open_lo t = bound (finite t) false in
  both_accept "after deadline signed"
    (fence_ctx ~range:(interval (closed_lo 101) (bound posinf true))
       ~sigs:[ owner_b ] ());
  both_accept "open bound at deadline+1 effective"
    (fence_ctx ~range:(interval (open_lo 100) (bound posinf true))
       ~sigs:[ owner_b ] ());
  both_reject "at deadline"
    (fence_ctx ~range:(interval (closed_lo 100) (bound posinf true))
       ~sigs:[ owner_b ] ());
  both_reject "neg-inf lower"
    (fence_ctx ~range:(interval (bound neginf true) (bound posinf true))
       ~sigs:[ owner_b ] ());
  both_reject "unsigned"
    (fence_ctx ~range:(interval (closed_lo 101) (bound posinf true)) ~sigs:[] ());
  (* Surplus interval field: checked rejects, unchecked tolerates. *)
  let surplus_range = uC 0 [ closed_lo 101; bound posinf true; uI 7 ] in
  assert_pluc_reject ~label:"checked surplus interval field" checked
    (fence_ctx ~range:surplus_range ~sigs:[ owner_b ] ());
  assert_pluc_accept ~label:"unchecked surplus interval field" unchecked
    (fence_ctx ~range:surplus_range ~sigs:[ owner_b ] ());
  (* Surplus datum field: checked rejects, unchecked tolerates. *)
  assert_pluc_reject ~label:"checked surplus datum field" checked
    (fence_ctx ~datum_extra:[ uI 9 ]
       ~range:(interval (closed_lo 101) (bound posinf true))
       ~sigs:[ owner_b ] ());
  assert_pluc_accept ~label:"unchecked surplus datum field" unchecked
    (fence_ctx ~datum_extra:[ uI 9 ]
       ~range:(interval (closed_lo 101) (bound posinf true))
       ~sigs:[ owner_b ] ())

(* Mint-quantity lookup: unchecked builds compare map keys with
   [equalsData] against one [bData] wrap of the search key instead of
   the checked [chooseData] kind dispatch plus [unBData]. Verdicts
   agree on well-formed maps, a non-bytes key cell is skipped in both
   modes, and a missing token reads as quantity 0 (rejected). *)

let mint_qty_program =
  {
    IR.prog_name = "unchecked-mintqty"; language_id = None;
    purpose = Some SC.Spending;
    script_params = [];
    check_policy = IR.Strict_lengths;
    source_path = "unchecked-mintqty.cabol";
    fns = [];
    body =
      req
        (ebinop IR.Eq
           (IR.EMintQty
              (ebytes policy_b, ebytes token_b, fresh_sp ()))
           (eint 1))
        eunit;
  }

let mint_ctx ~mint () =
  ctx_of ~inputs:[] ~outputs:[]
    ~range:(interval (bound neginf true) (bound posinf true))
    ~sigs:[] ~mint ~redeemer:(uC 0 [])
    ~scriptinfo:(scriptinfo_spending spent_ref (uC 0 []))
    ()

let test_mintqty_differential _ =
  let prog = mint_qty_program in
  let checked, unchecked = compile_both Level.O3 prog in
  let both_accept label ctx =
    assert_pluc_accept ~label:("checked " ^ label) checked ctx;
    assert_pluc_accept ~label:("unchecked " ^ label) unchecked ctx
  in
  let both_reject label ctx =
    assert_pluc_reject ~label:("checked " ^ label) checked ctx;
    assert_pluc_reject ~label:("unchecked " ^ label) unchecked ctx
  in
  let good = [ (uB policy_b, uM [ (uB token_b, uI 1) ]) ] in
  both_accept "minted TKN quantity 1" (mint_ctx ~mint:good ());
  both_reject "minted TKN quantity 2"
    (mint_ctx ~mint:[ (uB policy_b, uM [ (uB token_b, uI 2) ]) ] ());
  both_reject "policy absent" (mint_ctx ~mint:[] ());
  (* A non-bytes policy key cell ahead of the match is skipped by
     both the checked kind dispatch and the unchecked equalsData. *)
  both_accept "non-bytes key skipped"
    (mint_ctx ~mint:((uI 7, uM []) :: good) ());
  (* Unchecked lookup must not grow the term. *)
  assert_bool "mintqty unchecked text <= checked"
    (String.length unchecked <= String.length checked)

(* One-sided bytes-cell equality: a projected datum field (cached
   wire cell) compared against a bytes literal. Unchecked builds
   wrap the literal side once with [bData] and compare whole cells
   with [equalsData]; verdicts agree with checked builds. *)

let eq_const_program =
  {
    IR.prog_name = "unchecked-eqconst"; language_id = None;
    purpose = Some SC.Spending;
    script_params = [];
    check_policy = IR.Strict_lengths;
    source_path = "unchecked-eqconst.cabol";
    fns = [];
    body =
      elet "d" t_datum (IR.EDatum (t_datum, fresh_sp ()))
        (req
           (ebinop IR.Eq (eproject (evar "d") 0) (ebytes owner_b))
           eunit);
  }

let test_eq_onesided_differential _ =
  let checked, unchecked = compile_both Level.O3 eq_const_program in
  assert_bool "eq-const unchecked uses equalsData"
    (includes unchecked "equalsData");
  let ctx datum =
    ctx_of ~inputs:[] ~outputs:[]
      ~range:(interval (bound neginf true) (bound posinf true))
      ~sigs:[] ~redeemer:(uC 0 [])
      ~scriptinfo:(scriptinfo_spending spent_ref datum) ()
  in
  assert_pluc_accept ~label:"checked eq-const match" checked
    (ctx (uC 0 [ uB owner_b; uI 100 ]));
  assert_pluc_accept ~label:"unchecked eq-const match" unchecked
    (ctx (uC 0 [ uB owner_b; uI 100 ]));
  assert_pluc_reject ~label:"checked eq-const mismatch" checked
    (ctx (uC 0 [ uB (Bytes.make 28 'X'); uI 100 ]));
  assert_pluc_reject ~label:"unchecked eq-const mismatch" unchecked
    (ctx (uC 0 [ uB (Bytes.make 28 'X'); uI 100 ]))

(* Singleton-mint folds: two policy-guarded folds over the flattened
   mint (count of the own policy's entries, and count of the own
   policy's [TKN] entries with quantity 1). Checked builds walk every
   policy's token map; unchecked builds look the policy up once and
   walk only its entries. Verdicts agree on well-formed mint maps.
   The documented unchecked divergences are the malformed shapes the
   lookup never opens: a foreign inner map that is not a map at all,
   and duplicate policy entries (non-canonical ledger maps), where
   checked counts every duplicate and unchecked reads the first. *)

let mint_entry_ty =
  IR.TRecord
    {
      name = "MintEntry";
      constr_tag = 0;
      arity = IR.Exact_arity;
      fields =
        [ ("Policy", IR.THash28); ("Token", IR.TAssetName);
          ("Quantity", IR.TInt) ];
    }

let mint_fold_int body =
  IR.EFold
    ( {
        fold_coll = IR.TxMintFlattened;
        fold_acc_ty = IR.TInt;
        fold_acc_init = eint 0;
        fold_acc = "s";
        fold_elem = "x";
        fold_index = "i";
        fold_pred = None;
        fold_body = body;
      },
      fresh_sp () )

let singleton_program =
  let entry = eunop (IR.DecodeData mint_entry_ty) (evar "x") in
  let is_own =
    ebinop IR.Eq (eproject entry 0)
      (eunop (IR.DecodeData IR.THash28) (IR.EScriptSubject (fresh_sp ())))
  in
  let count =
    mint_fold_int
      (eif is_own (ebinop IR.Add (evar "s") (eint 1)) (evar "s"))
  in
  let matched =
    mint_fold_int
      (eif is_own
         (eif
            (ebinop IR.And
               (ebinop IR.Eq (eproject entry 1) (ebytes token_b))
               (ebinop IR.Eq (eproject entry 2) (eint 1)))
            (ebinop IR.Add (evar "s") (eint 1))
            (evar "s"))
         (evar "s"))
  in
  {
    IR.prog_name = "unchecked-singleton"; language_id = None;
    purpose = Some SC.Minting;
    script_params = [];
    check_policy = IR.Strict_lengths;
    source_path = "unchecked-singleton.cabol";
    fns = [];
    body =
      elet "n" IR.TInt count
        (elet "m" IR.TInt matched
           (req
              (ebinop IR.And
                 (ebinop IR.Eq (evar "n") (eint 1))
                 (ebinop IR.Eq (evar "m") (eint 1)))
              eunit));
  }

let singleton_ctx ~mint () =
  ctx_of ~inputs:[] ~outputs:[]
    ~range:(interval (bound neginf true) (bound posinf true))
    ~sigs:[] ~mint ~redeemer:(uC 0 [])
    ~scriptinfo:(uC (SC.script_info_tag SC.Minting) [ uB policy_b ])
    ()

let test_singleton_differential _ =
  let checked, unchecked = compile_both Level.O3 singleton_program in
  let both_accept label ctx =
    assert_pluc_accept ~label:("checked " ^ label) checked ctx;
    assert_pluc_accept ~label:("unchecked " ^ label) unchecked ctx
  in
  let both_reject label ctx =
    assert_pluc_reject ~label:("checked " ^ label) checked ctx;
    assert_pluc_reject ~label:("unchecked " ^ label) unchecked ctx
  in
  let other_b = Bytes.make 28 'Q' in
  let good = [ (uB policy_b, uM [ (uB token_b, uI 1) ]) ] in
  both_accept "singleton TKN 1" (singleton_ctx ~mint:good ());
  both_accept "singleton with foreign policy"
    (singleton_ctx
       ~mint:[ (uB other_b, uM [ (uB (Bytes.of_string "x"), uI 5) ]);
               (uB policy_b, uM [ (uB token_b, uI 1) ]) ] ());
  both_reject "quantity two"
    (singleton_ctx ~mint:[ (uB policy_b, uM [ (uB token_b, uI 2) ]) ] ());
  both_reject "burn"
    (singleton_ctx ~mint:[ (uB policy_b, uM [ (uB token_b, uI (-1)) ]) ] ());
  both_reject "wrong token name"
    (singleton_ctx
       ~mint:[ (uB policy_b, uM [ (uB (Bytes.of_string "ABC"), uI 1) ]) ] ());
  both_reject "extra token under policy"
    (singleton_ctx
       ~mint:
         [ ( uB policy_b,
             uM [ (uB token_b, uI 1); (uB (Bytes.of_string "ABC"), uI 1) ] ) ]
       ());
  both_reject "nothing minted under policy"
    (singleton_ctx
       ~mint:[ (uB other_b, uM [ (uB token_b, uI 1) ]) ] ());
  both_reject "empty mint" (singleton_ctx ~mint:[] ());
  (* Malformed foreign inner map: checked forces every inner map and
     rejects; unchecked never opens the foreign entry. *)
  let bad_foreign =
    [ (uB other_b, uI 1); (uB policy_b, uM [ (uB token_b, uI 1) ]) ]
  in
  assert_pluc_reject ~label:"checked malformed foreign inner map" checked
    (singleton_ctx ~mint:bad_foreign ());
  assert_pluc_accept ~label:"unchecked malformed foreign inner map" unchecked
    (singleton_ctx ~mint:bad_foreign ());
  (* Duplicate policy entries: checked counts both (2 /= 1);
     unchecked reads the first match only. *)
  let dup = good @ good in
  assert_pluc_reject ~label:"checked duplicate policy entries" checked
    (singleton_ctx ~mint:dup ());
  assert_pluc_accept ~label:"unchecked duplicate policy entries" unchecked
    (singleton_ctx ~mint:dup ());
  assert_bool "singleton unchecked text <= checked"
    (String.length unchecked <= String.length checked)

(* CU-176 shrink: a merkleized redeemer input ([Constr 1]) against a
   normal-input record type ([Constr 0], one [Content] field carrying a
   [Constr 0] deposit). Checked builds reject at the record tag;
   unchecked builds must too — eliding the tag check would project the
   merkleized content (field 0) and accept. Surplus fields stay the
   documented unchecked divergence (arity elision only). *)

let t_txinput =
  IR.TRecord
    {
      name = "TxInput";
      constr_tag = 0;
      arity = IR.Exact_arity;
      fields = [ ("Content", IR.TOpaqueData) ];
    }

let t_content =
  IR.TRecord
    {
      name = "Content";
      constr_tag = 0;
      arity = IR.Exact_arity;
      fields = [ ("Amt", IR.TInt) ];
    }

let merkleized_program =
  let t_inputs = IR.TList t_txinput in
  let amount =
    eproject (eunop (IR.DecodeData t_content) (eproject (evar "x") 0)) 0
  in
  let sum =
    IR.EFold
      ( {
          fold_coll = IR.UserList (evar "xs");
          fold_acc_ty = IR.TInt;
          fold_acc_init = eint 0;
          fold_acc = "s";
          fold_elem = "x";
          fold_index = "i";
          fold_pred = None;
          fold_body = ebinop IR.Add (evar "s") amount;
        },
        fresh_sp () )
  in
  {
    IR.prog_name = "unchecked-merkleized"; language_id = None;
    purpose = Some SC.Spending;
    script_params = [];
    check_policy = IR.Strict_lengths;
    source_path = "unchecked-merkleized.cabol";
    fns = [];
    body =
      elet "xs" t_inputs (IR.ERedeemer (t_inputs, fresh_sp ()))
        (elet "sum" IR.TInt sum
           (req (ebinop IR.Eq (evar "sum") (eint 42)) eunit));
  }

let merkleized_ctx ~redeemer () =
  ctx_of ~inputs:[] ~outputs:[]
    ~range:(interval (bound neginf true) (bound posinf true))
    ~sigs:[] ~redeemer
    ~scriptinfo:(scriptinfo_spending spent_ref (uC 0 []))
    ()

let test_merkleized_tag_differential _ =
  let checked, unchecked = compile_both Level.O3 merkleized_program in
  let both_accept label ctx =
    assert_pluc_accept ~label:("checked " ^ label) checked ctx;
    assert_pluc_accept ~label:("unchecked " ^ label) unchecked ctx
  in
  let both_reject label ctx =
    assert_pluc_reject ~label:("checked " ^ label) checked ctx;
    assert_pluc_reject ~label:("unchecked " ^ label) unchecked ctx
  in
  both_accept "normal input amount 42"
    (merkleized_ctx ~redeemer:(uL [ uC 0 [ uC 0 [ uI 42 ] ] ]) ());
  both_reject "wrong amount"
    (merkleized_ctx ~redeemer:(uL [ uC 0 [ uC 0 [ uI 7 ] ] ]) ());
  (* Merkleized input, the CU-176 shape: [Constr 1 [content; hash]]
     where the record type is [Constr 0]. Field 0 is still the
     well-formed content, so only the tag check distinguishes
     acceptance. *)
  both_reject "merkleized input (wrong constr tag)"
    (merkleized_ctx
       ~redeemer:
         (uL
            [ uC 1 [ uC 0 [ uI 42 ]; uB (Bytes.make 32 (Char.chr 0x99)) ] ])
       ());
  (* Surplus record field: checked rejects, unchecked tolerates. *)
  assert_pluc_reject ~label:"checked surplus input field" checked
    (merkleized_ctx ~redeemer:(uL [ uC 0 [ uC 0 [ uI 42 ]; uI 9 ] ]) ());
  assert_pluc_accept ~label:"unchecked surplus input field" unchecked
    (merkleized_ctx ~redeemer:(uL [ uC 0 [ uC 0 [ uI 42 ]; uI 9 ] ]) ())

(* CU-014 shrink: a shared helper holding two policy-guarded mint
   folds (the [mint_lookup_cache] shape) called only from the Minting
   arm of a dispatch. The mintflat bind sinks to that arm, but the
   helper's lambda is defined outside the arms, where
   [cir_mint_by_policy] from the sunk bind is not in scope — the
   unchecked compile failed with a free-variable error. The binding
   must anchor at the common dominator when a helper reads the mint. *)

let dispatch_mint_helper =
  let entry = eunop (IR.DecodeData mint_entry_ty) (evar "x") in
  let is_own =
    ebinop IR.Eq (eproject entry 0) (ebytes policy_b)
  in
  let count =
    mint_fold_int
      (eif is_own (ebinop IR.Add (evar "s") (eint 1)) (evar "s"))
  in
  let matched =
    mint_fold_int
      (eif is_own
         (eif
            (ebinop IR.And
               (ebinop IR.Eq (eproject entry 1) (ebytes token_b))
               (ebinop IR.Eq (eproject entry 2) (eint 1)))
            (ebinop IR.Add (evar "s") (eint 1))
            (evar "s"))
         (evar "s"))
  in
  {
    IR.fn_name = "own_singleton";
    fn_params = [];
    fn_return = IR.TBool;
    fn_body =
      elet "n" IR.TInt count
        (elet "m" IR.TInt matched
           (ebinop IR.And (ebinop IR.Eq (evar "n") (eint 1))
              (ebinop IR.Eq (evar "m") (eint 1))));
    fn_span = fresh_sp ();
  }

let dispatch_mint_program =
  {
    IR.prog_name = "unchecked-dispatch-mint-helper"; language_id = None;
    purpose = None;
    script_params = [];
    check_policy = IR.Strict_lengths;
    source_path = "unchecked-dispatch-mint-helper.cabol";
    fns = [ dispatch_mint_helper ];
    body =
      IR.EDispatch
        ( [
            {
              IR.dispatch_purpose = SC.Minting;
              IR.dispatch_body =
                req (ecall "own_singleton" [])
                  (req (ecall "own_singleton" []) eunit);
            };
            {
              IR.dispatch_purpose = SC.Spending;
              IR.dispatch_body = eunit;
            };
          ],
          fresh_sp () );
  }

let test_dispatch_mint_helper_differential _ =
  let checked, unchecked = compile_both Level.O3 dispatch_mint_program in
  let good = [ (uB policy_b, uM [ (uB token_b, uI 1) ]) ] in
  assert_pluc_accept ~label:"checked dispatch singleton" checked
    (singleton_ctx ~mint:good ());
  assert_pluc_accept ~label:"unchecked dispatch singleton" unchecked
    (singleton_ctx ~mint:good ());
  assert_pluc_reject ~label:"checked dispatch quantity two" checked
    (singleton_ctx ~mint:[ (uB policy_b, uM [ (uB token_b, uI 2) ]) ] ());
  assert_pluc_reject ~label:"unchecked dispatch quantity two" unchecked
    (singleton_ctx ~mint:[ (uB policy_b, uM [ (uB token_b, uI 2) ]) ] ())

(* Duplicate-split regression: a projected [TRecord] binder whose bound
   expression is itself a Data decode ([EDatum], or [DecodeData] over a
   raw Data variable) must split the constructor exactly once. The
   [ELet] projected path already runs [record_fields] (tag check) plus
   [take_fields] (arity), which subsumes the [decode_as] [TRecord]
   check; decoding first would pay [unConstrData] + tag check twice.
   Verdicts preserved: wrong constructor tag rejects in checked and
   [--unchecked] builds alike; wrong (surplus) arity rejects checked
   and is tolerated unchecked (the documented elision). *)

let count_substr hay needle =
  let n = String.length needle and h = String.length hay in
  let rec go i acc =
    if i + n > h then acc
    else if String.sub hay i n = needle then go (i + 1) (acc + 1)
    else go (i + 1) acc
  in
  go 0 0

(* O3 substitutes [cir_datum_raw] for the datum head, so the split is
   counted on whatever variable [unConstrData] actually receives.
   [decode_as] then [record_fields] on the same cell shows up as that
   variable occurring twice. *)
let unconstr_counts text =
  let needle = "(builtin unConstrData) " in
  let nlen = String.length needle and h = String.length text in
  let tbl = Hashtbl.create 8 in
  let is_ident c =
    c = '_' || (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')
    || (c >= '0' && c <= '9')
  in
  let rec go i =
    if i + nlen > h then tbl
    else if String.sub text i nlen = needle then
      let j = i + nlen in
      let k = ref j in
      while !k < h && is_ident text.[!k] do
        incr k
      done;
      let name = String.sub text j (!k - j) in
      if name <> "" then
        Hashtbl.replace tbl name
          (1 + Option.value ~default:0 (Hashtbl.find_opt tbl name));
      go !k
    else go (i + 1)
  in
  go 0

let assert_one_unconstr_each ~label text =
  Hashtbl.iter
    (fun name n ->
      if n > 1 then
        assert_failure
          (Printf.sprintf "%s: %s is unConstrData'd %d times" label name n))
    (unconstr_counts text);
  assert_bool
    (label ^ ": record tag check (pair case on the constructor)")
    (count_substr text "(case pv11_pair_a" >= 1)

let decode_data_program =
  let raw = elet "raw" IR.TOpaqueData (IR.EDatum (IR.TOpaqueData, fresh_sp ())) in
  {
    IR.prog_name = "unchecked-decode-data-record"; language_id = None;
    purpose = Some SC.Spending;
    script_params = [];
    check_policy = IR.Strict_lengths;
    source_path = "unchecked-decode-data-record.cabol";
    fns = [];
    body =
      raw
        (elet "d" t_datum
           (eunop (IR.DecodeData t_datum) (evar "raw"))
           (req
              (ebinop IR.And
                 (signed_fold (eproject (evar "d") 0))
                 (ebinop IR.Gt (eproject (evar "d") 1) (eint 0)))
              eunit));
  }

let record_datum_ctx datum ~sigs () =
  ctx_of ~inputs:[] ~outputs:[]
    ~range:(interval (bound neginf true) (bound posinf true))
    ~sigs ~redeemer:(uC 0 [])
    ~scriptinfo:(scriptinfo_spending spent_ref datum) ()

let test_single_record_split _ =
  let checked, unchecked = compile_both Level.O3 program in
  (* Exactly one [unConstrData] of each value. Unchecked ledger splits
     are tag-free [sndPair]s, so the only direct constructor case is
     the datum record's tag check. *)
  assert_one_unconstr_each ~label:"checked EDatum" checked;
  assert_one_unconstr_each ~label:"unchecked EDatum" unchecked;
  assert_equal ~printer:string_of_int
    ~msg:"unchecked: one direct record split" 1
    (count_substr unchecked "(case [(builtin unConstrData)");
  let good = uC 0 [ uB owner_b; uI 100 ] in
  let wrong_tag = uC 1 [ uB owner_b; uI 100 ] in
  let surplus = uC 0 [ uB owner_b; uI 100; uI 9 ] in
  assert_pluc_accept ~label:"checked good datum" checked
    (record_datum_ctx good ~sigs:[ owner_b ] ());
  assert_pluc_accept ~label:"unchecked good datum" unchecked
    (record_datum_ctx good ~sigs:[ owner_b ] ());
  assert_pluc_reject ~label:"checked wrong tag" checked
    (record_datum_ctx wrong_tag ~sigs:[ owner_b ] ());
  assert_pluc_reject ~label:"unchecked wrong tag" unchecked
    (record_datum_ctx wrong_tag ~sigs:[ owner_b ] ());
  assert_pluc_reject ~label:"checked surplus arity" checked
    (record_datum_ctx surplus ~sigs:[ owner_b ] ());
  assert_pluc_accept ~label:"unchecked surplus arity tolerated" unchecked
    (record_datum_ctx surplus ~sigs:[ owner_b ] ());
  (* [DecodeData]-bound twin: same split count, same verdicts. *)
  let checked_dd, unchecked_dd =
    compile_both Level.O3 decode_data_program
  in
  assert_one_unconstr_each ~label:"checked DecodeData" checked_dd;
  assert_one_unconstr_each ~label:"unchecked DecodeData" unchecked_dd;
  assert_equal ~printer:string_of_int
    ~msg:"unchecked DecodeData: one direct record split" 1
    (count_substr unchecked_dd "(case [(builtin unConstrData)");
  assert_equal ~msg:"DecodeData: same unConstrData count as EDatum (checked)"
    (count_substr checked "unConstrData")
    (count_substr checked_dd "unConstrData");
  assert_equal
    ~msg:"DecodeData: same unConstrData count as EDatum (unchecked)"
    (count_substr unchecked "unConstrData")
    (count_substr unchecked_dd "unConstrData");
  assert_pluc_accept ~label:"checked DecodeData good" checked_dd
    (record_datum_ctx good ~sigs:[ owner_b ] ());
  assert_pluc_reject ~label:"checked DecodeData wrong tag" checked_dd
    (record_datum_ctx wrong_tag ~sigs:[ owner_b ] ());
  assert_pluc_reject ~label:"unchecked DecodeData wrong tag" unchecked_dd
    (record_datum_ctx wrong_tag ~sigs:[ owner_b ] ());
  assert_pluc_reject ~label:"checked DecodeData surplus arity" checked_dd
    (record_datum_ctx surplus ~sigs:[ owner_b ] ());
  assert_pluc_accept ~label:"unchecked DecodeData surplus arity tolerated"
    unchecked_dd
    (record_datum_ctx surplus ~sigs:[ owner_b ] ())

let () =
  run_test_tt_main
    ("unchecked size"
     >::: [ "O0 unchecked <= checked" >:: test_unchecked_never_larger Level.O0;
            "O3 unchecked <= checked" >:: test_unchecked_never_larger Level.O3;
            "checked byte-identical" >:: test_checked_byte_identical;
            "O0 subset keeps elision"
            >:: test_subset_policy_keeps_elision Level.O0;
            "O3 subset keeps elision"
            >:: test_subset_policy_keeps_elision Level.O3;
            "fence unchecked < checked" >:: test_fence_unchecked_smaller;
            "fence ledger-arity differential" >:: test_fence_differential;
            "mintqty lookup differential" >:: test_mintqty_differential;
            "singleton mint folds differential"
            >:: test_singleton_differential;
            "eq-const one-sided differential"
            >:: test_eq_onesided_differential;
            "merkleized input tag differential"
            >:: test_merkleized_tag_differential;
            "dispatch mint helper differential"
            >:: test_dispatch_mint_helper_differential;
            "single record split (EDatum/DecodeData)"
            >:: test_single_record_split ])
