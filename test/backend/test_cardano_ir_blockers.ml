(** Wave 1 Phase 1B — regressions for the senior-review blockers.

    BLOCKING-3/6 helper-call capture and binder hygiene (swap-order call,
    [cir_] shadowing), BLOCKING-4 exact integral fences (open/closed bound
    matrix over all four fences), BLOCKING-5 typed script params
    (applied hash-after-apply and curried audit forms), BLOCKING-7
    open-world collections ([UserList] of primitives, [TMap] fold and
    lookup, withdrawals/votes pairs, Bool equality), BLOCKING-8 arity
    checks, the six Plutus V3 purposes, and the [validate] unit tests.
    Everything executes through pinned [pluc]. *)

open OUnit2
open Cir_test_support

let mini ?purpose ?(params = []) ?(fns = []) name body =
  {
    IR.prog_name = name; language_id = None;
    purpose;
    script_params = params;
    check_policy = IR.Strict_lengths;
    source_path = "cu005.cabol";
    fns;
    body;
  }

let has_code code ds = List.exists (fun d -> d.D.code = code) ds

let o3 = progs

let bare ?(redeemer = uC 1 []) ?(sigs = []) ?wdrl ?votes
    ?(range = interval (bound neginf true) (bound posinf true)) () =
  ctx_of ?wdrl ?votes ~inputs:[] ~outputs:[] ~range ~sigs ~redeemer
    ~scriptinfo:(uC 1 []) ()

(* ------------------------------------------------------------------ *)
(* BLOCKING-4: exact integral fences.                                  *)
(* ------------------------------------------------------------------ *)

(** [(fence, side, table)]: deadline [d = 100]; each row is
    [(closed, bound, expected)]. Open finite bounds are integral:
    [lo = L + 1], [hi = U - 1]. *)
let fence_tables =
  [
    ( IR.EndsBefore, `Upper,
      [ (true, 99, true); (true, 100, false); (true, 101, false);
        (false, 99, true); (false, 100, true); (false, 101, false) ] );
    ( IR.EndsAtOrBefore, `Upper,
      [ (true, 99, true); (true, 100, true); (true, 101, false);
        (false, 99, true); (false, 100, true); (false, 101, true) ] );
    ( IR.StartsAtOrAfter, `Lower,
      [ (true, 99, false); (true, 100, true); (true, 101, true);
        (false, 99, true); (false, 100, true); (false, 101, true) ] );
    ( IR.StartsAfter, `Lower,
      [ (true, 99, false); (true, 100, false); (true, 101, true);
        (false, 99, false); (false, 100, true); (false, 101, true) ] );
  ]

let fence_name = function
  | IR.EndsBefore -> "EndsBefore"
  | IR.EndsAtOrBefore -> "EndsAtOrBefore"
  | IR.StartsAtOrAfter -> "StartsAtOrAfter"
  | IR.StartsAfter -> "StartsAfter"

let fence_prog fence =
  mini ("fence-" ^ fence_name fence)
    (named_require "fence" (efence fence (eint 100))
    |> fun r -> elet "_c" IR.TUnit r eunit)

let range_of side ~closed ~b =
  match side with
  | `Upper -> interval (bound neginf true) (bound (finite b) closed)
  | `Lower -> interval (bound (finite b) closed) (bound posinf true)

let test_fence_matrix _ =
  List.iter
    (fun (fence, side, table) ->
      let program = o3 (fence_prog fence) in
      List.iter
        (fun (closed, b, expected) ->
          let label =
            Printf.sprintf "%s %s %d" (fence_name fence)
              (if closed then "closed" else "open")
              b
          in
          let ctx = bare ~range:(range_of side ~closed ~b) () in
          if expected then check_accept ~label program ctx
          else
            check_reject ~expect:(site "fence") ~label program ctx)
        table)
    fence_tables

(** Infinite constrained side: false (reject); a non-0/1 closure is a hard
    error; both fences in one program share the normalised bounds. *)
let test_fence_infinities_and_closure _ =
  List.iter
    (fun (fence, ctx) ->
      let program = o3 (fence_prog fence) in
      check_reject ~expect:(site "fence")
        ~label:(fence_name fence ^ " infinite") program ctx)
    [
      (IR.EndsBefore, bare ~range:(interval (bound neginf true) (bound posinf true)) ());
      (IR.EndsAtOrBefore, bare ~range:(interval (bound neginf true) (bound posinf true)) ());
      (IR.StartsAtOrAfter, bare ~range:(interval (bound neginf true) (bound posinf true)) ());
      (IR.StartsAfter, bare ~range:(interval (bound neginf true) (bound posinf true)) ());
    ];
  let bad_upper =
    interval (bound neginf true) (uC 0 [ finite 50; uC 2 [] ])
  in
  check_reject ~expect:"cir: bad closure flag" ~label:"bad closure"
    (o3 (fence_prog IR.EndsBefore))
    (bare ~range:bad_upper ());
  let both =
    mini "fence-both"
      (elet "_c" IR.TUnit
         (erequire
            (ebinop IR.And
               (efence IR.StartsAtOrAfter (eint 100))
               (efence IR.EndsBefore (eint 200))))
         eunit)
  in
  let program = o3 both in
  check_accept ~label:"both ok" program
    (bare
       ~range:(interval (bound (finite 100) true) (bound (finite 199) true))
       ());
  check_reject ~label:"both late" program
    (bare
       ~range:(interval (bound (finite 100) true) (bound (finite 200) true))
       ());
  check_reject ~label:"both early" program
    (bare
       ~range:(interval (bound (finite 99) true) (bound (finite 150) true))
       ())

(* ------------------------------------------------------------------ *)
(* Six Plutus V3 purposes.                                             *)
(* ------------------------------------------------------------------ *)

let purposes =
  [
    ("Minting", SC.Minting, 1);
    ("Spending", SC.Spending, 2);
    ("Rewarding", SC.Rewarding, 1);
    ("Certifying", SC.Certifying, 2);
    ("Voting", SC.Voting, 1);
    ("Proposing", SC.Proposing, 2);
  ]

let si_of p arity =
  uC (SC.script_info_tag p)
    (List.init arity (fun i ->
         if p = SC.Spending && i = 1 then just (uI 0) else uI i))

let test_six_purposes _ =
  let n = List.length purposes in
  List.iteri
    (fun i (name, p, arity) ->
      let program = o3 (mini ~purpose:p ("purpose-" ^ name) eunit) in
      let ctx si =
        ctx_of ~inputs:[] ~outputs:[]
          ~range:(interval (bound neginf true) (bound posinf true))
          ~sigs:[] ~redeemer:(uC 1 []) ~scriptinfo:si ()
      in
      check_accept ~label:(name ^ " positive") program
        (ctx (si_of p arity));
      let _, other, other_arity = List.nth purposes ((i + 1) mod n) in
      check_reject ~expect:"cir: wrong purpose"
        ~label:(name ^ " wrong purpose") program
        (ctx (si_of other other_arity));
      check_reject ~expect:"cir: bad purpose payload"
        ~label:(name ^ " extra payload field") program
        (ctx (si_of p (arity + 1))))
    purposes

(* ------------------------------------------------------------------ *)
(* BLOCKING-3/6: helper-call capture and hygiene.                      *)
(* ------------------------------------------------------------------ *)

let h_sub2 =
  {
    IR.fn_name = "sub2";
    fn_params = [ ("a", IR.TInt); ("b", IR.TInt) ];
    fn_return = IR.TInt;
    fn_body = ebinop IR.Sub (evar "a") (evar "b");
    fn_span = fresh_sp ();
  }

(** [sub2(b, a)] with [a = 10], [b = 3] is [-7]. The reviewed bug bound the
    first parameter [a] before lowering the second argument, so the
    second argument [a] resolved to the helper's binding and the call
    computed [sub2(3, 3) = 0] (a wrong accept). *)
let swap_prog expected =
  mini ~fns:[ h_sub2 ] "swap-call"
    (elet "a" IR.TInt (eint 10)
       (elet "b" IR.TInt (eint 3)
          (reqn "swap"
             (ebinop IR.Eq
                (ecall "sub2" [ evar "b"; evar "a" ])
                (eint expected))
             eunit)))

let test_swap_order_call _ =
  check_accept ~label:"sub2(b,a) = -7" (o3 (swap_prog (-7))) (bare ());
  check_reject ~expect:(site "swap") ~label:"sub2(b,a) <> 0"
    (o3 (swap_prog 0))
    (bare ())

let test_shadowing _ =
  (* Inner [x] never leaks out; helper params never see caller locals. *)
  let prog =
    mini "shadow"
      (elet "x" IR.TInt (eint 1)
         (elet "y" IR.TInt
            (elet "x" IR.TInt (eint 2) (evar "x"))
            (reqn "outer-x"
               (ebinop IR.And
                  (ebinop IR.Eq (evar "x") (eint 1))
                  (ebinop IR.Eq (evar "y") (eint 2)))
               eunit)))
  in
  check_accept ~label:"let shadowing" (o3 prog)
    (bare ())

let test_reserved_names _ =
  let rejected what prog =
    match IR.validate prog with
    | Ok () -> assert_failure (what ^ ": expected CIR-E-RESERVED")
    | Error ds ->
        assert_bool (what ^ ": expected CIR-E-RESERVED")
          (has_code "CIR-E-RESERVED" ds)
  in
  rejected "let cir_outputs"
    (mini "r1" (elet "cir_outputs" IR.TInt (eint 1) eunit));
  rejected "script param cir_ctx"
    (mini ~params:[ ("cir_ctx", IR.TInt) ] "r2" eunit);
  rejected "helper param cirjoin_k_1"
    (mini
       ~fns:
         [
           {
             IR.fn_name = "f";
             fn_params = [ ("cirjoin_k_1", IR.TInt) ];
             fn_return = IR.TInt;
             fn_body = evar "cirjoin_k_1";
             fn_span = fresh_sp ();
           };
         ]
       "r3" eunit);
  rejected "helper name cir_f"
    (mini
       ~fns:
         [
           {
             IR.fn_name = "cir_f";
             fn_params = [];
             fn_return = IR.TUnit;
             fn_body = eunit;
             fn_span = fresh_sp ();
           };
         ]
       "r4" eunit);
  rejected "fold acc cir_inputs"
    (mini "r5"
       (elet "_c" IR.TInt
          (IR.EFold
             ( {
                 fold_coll = IR.TxInputs;
                 fold_acc_ty = IR.TInt;
                 fold_acc_init = eint 0;
                 fold_acc = "cir_inputs";
                 fold_elem = "e";
                 fold_index = "i";
                 fold_pred = None;
                 fold_body = evar "cir_inputs";
               },
               fresh_sp () ))
          eunit));
  rejected "match binder cir_x"
    (mini "r6"
       (ematch
          (emake_variant
             (IR.TVariant
                {
                  name = "V";
                  arms =
                    [
                      { arm_tag = 0; arm_name = "A";
                        arm_fields = [ ("f", IR.TInt) ] };
                    ];
                })
             0 [ eint 1 ])
          [ { arm_tag = 0; binders = [ ("cir_x", IR.TInt) ]; arm_body = eunit } ]))

(* ------------------------------------------------------------------ *)
(* BLOCKING-5: typed script params (applied and curried).              *)
(* ------------------------------------------------------------------ *)

let h_signed_by =
  {
    IR.fn_name = "signedBy";
    fn_params = [ ("who", IR.THash28) ];
    fn_return = IR.TBool;
    fn_body =
      IR.EFold
        ( {
            fold_coll = IR.TxSignatories;
            fold_acc_ty = IR.TBool;
            fold_acc_init = ebool false;
            fold_acc = "f";
            fold_elem = "sg";
            fold_index = "j";
            fold_pred = None;
            fold_body =
              ebinop IR.Or (evar "f") (ebinop IR.Eq (evar "sg") (evar "who"));
          },
          fresh_sp () );
    fn_span = fresh_sp ();
  }

let owner_b = Bytes.make 28 'W'
let intruder_b = Bytes.make 28 'X'

let param_prog =
  mini ~params:[ ("owner", IR.THash28) ] ~fns:[ h_signed_by ] "param-owner"
    (reqn "owner-signed" (ecall "signedBy" [ evar "owner" ]) eunit)

(** Step 2c: the [--unchecked]-only short-circuiting signatory fast
    path. Checked mode keeps the strict full-list [unBData] fold, so a
    malformed cell after a hit still traps; with [field-kinds] (or
    [ledger-context]) off, each cell is [unBData]-ed and compared
    against the raw [ByteString] target with [equalsByteString] (no
    [BData] wrap, no [equalsData]), and the first hit returns [true]
    without touching the tail. Both target shapes are pinned: a datum
    projection (already a [BData] cell) and a compile-time byte
    constant. *)
let test_unchecked_signers _ =
  let module CP = Cabol_common.Check_policy in
  let hash = IR.TRecord {name="Signer"; constr_tag=0; arity=IR.Exact_arity;
                         fields=["target",IR.THash28]} in
  let member target = match h_signed_by.IR.fn_body with
    | IR.EFold (s,at) ->
        let eq = ebinop IR.Eq (evar "sg") target in
        IR.EFold ({s with fold_body = ebinop IR.Or (evar "f") eq},at)
    | _ -> assert false in
  let program test =
    mini "signers" (elet "d" hash (IR.ERedeemer (hash,fresh_sp ()))
      (reqn "signer result" test eunit))
  in
  let context key cells : U.data =
    match bare ~redeemer:(uC 0 [uB key]) () with
    | U.Constr (tag, [U.Constr (t,fields);r;info]) ->
        let fields = List.mapi (fun i v -> if i = 8 then uL cells else v) fields in
        U.Constr (tag,[U.Constr (t,fields);r;info])
    | _ -> assert false
  in
  let off klass =
    CP.merge ~cli:{CP.empty_cli with CP.unchecked=[klass]} ~source:[]
  in
  let proj = program (member (eproject (evar "d") 0)) in
  let const = program (member (ebytes owner_b)) in
  let key = uB owner_b and other = uB intruder_b in
  List.iter (fun level ->
    (* Default checked mode: strict [unBData] fold over the whole list. *)
    let checked = compile_text level proj in
    assert_bool "checked uses equalsByteString"
      (includes checked "equalsByteString");
    assert_pluc_accept ~label:"checked: hit after miss"
      checked (context owner_b [other;key]);
    assert_pluc_reject ~label:"checked: malformed tail after hit traps"
      checked (context owner_b [key;uI 99]);
    assert_pluc_reject ~label:"checked: clean miss rejects"
      checked (context owner_b [other]);
    (* Explicit all-on policy is still checked mode for this fold. *)
    let all_on = compile_text ~cabol_checks:CP.all_on level proj in
    assert_pluc_reject ~label:"all-on: malformed tail after hit traps"
      all_on (context owner_b [key;uI 99]);
    List.iter (fun (label, policy) ->
      let text = compile_text ~cabol_checks:policy level proj in
      assert_bool (label ^ ": unchecked uses equalsData")
        (includes text "equalsData");
      assert_bool (label ^ ": unchecked has no equalsByteString")
        (not (includes text "equalsByteString"));
      assert_bool (label ^ ": unchecked has no bData wrap")
        (not (includes text "(builtin bData)"));
      assert_pluc_accept ~label:(label ^ ": hit before malformed tail")
        text (context owner_b [key;uI 99]);
      assert_pluc_accept ~label:(label ^ ": hit after miss")
        text (context owner_b [other;key]);
      assert_pluc_reject ~label:(label ^ ": clean miss rejects")
        text (context owner_b [other]))
      [ ("field-kinds off", off CP.Field_kinds);
        ("ledger-context off", off CP.Ledger_context) ])
    [O.O1;O.O3];
  (* Compile-time byte-constant target: same checked/unchecked split. *)
  let const_checked = compile_text O.O3 const in
  assert_pluc_reject ~label:"const checked: malformed tail traps"
    const_checked (context owner_b [key;uI 99]);
  let const_unchecked =
    compile_text ~cabol_checks:(off CP.Field_kinds) O.O3 const
  in
  assert_bool "const unchecked uses equalsByteString"
    (includes const_unchecked "equalsByteString");
  assert_bool "const unchecked has no equalsData"
    (not (includes const_unchecked "equalsData"));
  assert_bool "const unchecked has no bData wrap"
    (not (includes const_unchecked "(builtin bData)"));
  assert_pluc_accept ~label:"const unchecked: hit before malformed tail"
    const_unchecked (context owner_b [key;uI 99]);
  assert_pluc_reject ~label:"const unchecked: clean miss rejects"
    const_unchecked (context owner_b [other])

(** Round 4: [--unchecked] actually elides envelope and FAM-2 checks.
    [fault-guards]/[payload-shape] off drops the [THash28] width
    assertion and the exact-arity tail-nil walk on the user datum
    record (tag dispatch kept); [ledger-context]/[txinfo-arity] off
    drops the ScriptContext/TxInfo tag+arity envelope. An explicit
    all-on policy restores every rejection. *)
let test_unchecked_elisions _ =
  let module CP = Cabol_common.Check_policy in
  let off klass =
    CP.merge ~cli:{CP.empty_cli with CP.unchecked = [ klass ]} ~source:[]
  in
  let r =
    IR.TRecord
      {
        name = "H";
        constr_tag = 0;
        arity = IR.Exact_arity;
        fields = [ ("h", IR.THash28) ];
      }
  in
  let prog =
    mini ~purpose:SC.Spending "elide-width"
      (elet "d" r
         (IR.EDatum (r, fresh_sp ()))
         (reqn "hash-eq"
            (ebinop IR.Eq (eproject (evar "d") 0) (eproject (evar "d") 0))
            eunit))
  in
  let ctx datum =
    ctx_of ~inputs:[] ~outputs:[]
      ~range:(interval (bound neginf true) (bound posinf true))
      ~sigs:[] ~redeemer:(uC 1 [])
      ~scriptinfo:(scriptinfo_spending spent_ref datum) ()
  in
  let good = uB (Bytes.make 28 'A') and short = uB (Bytes.make 3 'A') in
  List.iter
    (fun level ->
      let checked = compile_text level prog in
      assert_bool "checked emits FAM-2 width check"
        (includes checked "lengthOfByteString");
      assert_pluc_accept ~label:"checked: 28-byte hash" checked
        (ctx (uC 0 [ good ]));
      assert_pluc_reject ~label:"checked: short hash traps" checked
        (ctx (uC 0 [ short ]));
      assert_pluc_reject ~label:"checked: extra datum field traps" checked
        (ctx (uC 0 [ good; uI 99 ]));
      let fault_off =
        compile_text ~cabol_checks:(off CP.Fault_guards) level prog
      in
      assert_bool "fault-guards off elides width check"
        (not (includes fault_off "lengthOfByteString"));
      assert_pluc_accept ~label:"fault off: short hash accepts" fault_off
        (ctx (uC 0 [ short ]));
      assert_pluc_accept ~label:"fault off: extra datum field accepts"
        fault_off (ctx (uC 0 [ good; uI 99 ]));
      let payload_off =
        compile_text ~cabol_checks:(off CP.Payload_shape) level prog
      in
      assert_pluc_accept ~label:"payload-shape off: short hash accepts"
        payload_off (ctx (uC 0 [ short ]));
      let all_on = compile_text ~cabol_checks:CP.all_on level prog in
      assert_pluc_reject ~label:"all-on: short hash traps" all_on
        (ctx (uC 0 [ short ]));
      assert_pluc_reject ~label:"all-on: extra datum field traps" all_on
        (ctx (uC 0 [ good; uI 99 ])))
    [ O.O1; O.O3 ];
  let env_prog = mini ~purpose:SC.Spending "elide-envelope" eunit in
  let base = ctx (uC 0 [ good ]) in
  let ctx_tag1 = match base with
    | U.Constr (_, fs) -> uC 1 fs
    | _ -> assert false
  in
  let txinfo_tag1 = match base with
    | U.Constr (_, [ U.Constr (_, fs); r; si ]) -> uC 0 [ uC 1 fs; r; si ]
    | _ -> assert false
  in
  let txinfo_extra = match base with
    | U.Constr (_, [ U.Constr (_, fs); r; si ]) ->
        uC 0 [ uC 0 (fs @ [ uI 0 ]); r; si ]
    | _ -> assert false
  in
  List.iter
    (fun level ->
      let checked = compile_text ~cabol_checks:CP.all_on level env_prog in
      assert_pluc_accept ~label:"all-on envelope: valid" checked base;
      assert_pluc_reject ~label:"all-on envelope: ctx tag" checked ctx_tag1;
      assert_pluc_reject ~label:"all-on envelope: txinfo tag" checked txinfo_tag1;
      assert_pluc_reject ~label:"all-on envelope: txinfo arity" checked
        txinfo_extra;
      let ledger_off =
        compile_text ~cabol_checks:(off CP.Ledger_context) level env_prog
      in
      assert_pluc_accept ~label:"ledger off: ctx tag" ledger_off ctx_tag1;
      assert_pluc_accept ~label:"ledger off: txinfo tag" ledger_off
        txinfo_tag1;
      assert_pluc_accept ~label:"ledger off: txinfo arity" ledger_off
        txinfo_extra;
      let arity_off =
        compile_text ~cabol_checks:(off CP.Txinfo_arity) level env_prog
      in
      assert_pluc_accept ~label:"txinfo-arity off: ctx tag" arity_off
        ctx_tag1;
      assert_pluc_accept ~label:"txinfo-arity off: txinfo tag" arity_off
        txinfo_tag1;
      assert_pluc_accept ~label:"txinfo-arity off: txinfo arity" arity_off
        txinfo_extra)
    [ O.O1; O.O3 ]

let test_script_params _ =
  let module BA = Cabol_backend.Backend_artifacts in
  let params = [ ("owner", uB owner_b) ] in
  (* Applied (hash-after-apply): the artifact takes only the context. *)
  let _, applied_art = compile_outcome ~params O.O3 param_prog in
  (match applied_art.BA.script_params_info with
  | Some { BA.params_mode = BA.Params_applied; params_digest; params_names } ->
      assert_bool "non-empty params digest" (params_digest <> "");
      assert_equal ~printer:(String.concat ",") [ "owner" ] params_names
  | _ -> assert_failure "expected Params_applied stamp");
  let applied = progs ~params param_prog in
  check_accept ~label:"applied: owner signed" applied
    (bare ~sigs:[ owner_b ] ());
  check_reject ~expect:(site "owner-signed") ~label:"applied: intruder"
    applied
    (bare ~sigs:[ intruder_b ] ());
  (* Curried audit form: leading lambda over the raw param Data. *)
  let audit_out, audit_art = compile_outcome O.O3 param_prog in
  assert_bool "audit warning BE-PARAM-AUDIT"
    (List.exists
       (fun d -> d.D.code = "BE-PARAM-AUDIT")
       audit_out.CC.diagnostics);
  (match audit_art.BA.script_params_info with
  | Some { BA.params_mode = BA.Params_audit; _ } -> ()
  | _ -> assert_failure "expected Params_audit stamp");
  assert_bool "applied and curried artifacts differ"
    (applied_art.BA.uplc_text <> audit_art.BA.uplc_text);
  let audit = progs param_prog in
  check_accept_args ~label:"curried: owner signed" audit
    [ uB owner_b; bare ~sigs:[ owner_b ] () ];
  check_reject_args ~expect:(site "owner-signed") ~label:"curried: intruder"
    audit
    [ uB owner_b; bare ~sigs:[ intruder_b ] () ];
  (* Typed: a 27-byte param fails the THash28 decode under Strict. *)
  check_reject_args ~expect:"cir: byte length check failed"
    ~label:"curried: 27-byte param" audit
    [ uB (Bytes.make 27 'W'); bare ~sigs:[ owner_b ] () ];
  (* Unknown / duplicate params are hard errors. *)
  (match
     Lower.compile (BC.default ())
       ~params:[ ("nope", uB owner_b) ] param_prog
   with
  | Error ds -> assert_bool "CIR-E-PARAM" (has_code "CIR-E-PARAM" ds)
  | Ok _ -> assert_failure "expected CIR-E-PARAM");
  match
    IR.validate
      (mini ~params:[ ("p", IR.TInt); ("p", IR.TInt) ] "dup" eunit)
  with
  | Error ds -> assert_bool "CIR-E-DUP" (has_code "CIR-E-DUP" ds)
  | Ok () -> assert_failure "expected CIR-E-DUP"

(* ------------------------------------------------------------------ *)
(* BLOCKING-7: open-world collections and Bool equality.               *)
(* ------------------------------------------------------------------ *)

let fold_int coll acc_init body =
  IR.EFold
    ( {
        fold_coll = coll;
        fold_acc_ty = IR.TInt;
        fold_acc_init = acc_init;
        fold_acc = "s";
        fold_elem = "x";
        fold_index = "i";
        fold_pred = None;
        fold_body = body;
      },
      fresh_sp () )

let test_userlist_primitives _ =
  let t = IR.TList IR.TInt in
  let prog =
    mini "userlist-int"
      (elet "xs" t
         (IR.ERedeemer (t, fresh_sp ()))
         (elet "sum" IR.TInt
            (fold_int (IR.UserList (evar "xs")) (eint 0)
               (ebinop IR.Add (ebinop IR.Add (evar "s") (evar "x")) (evar "i")))
            (reqn "sum" (ebinop IR.Eq (evar "sum") (eint 9)) eunit)))
  in
  let program = o3 prog in
  check_accept ~label:"UserList TInt fold" program
    (bare ~redeemer:(uL [ uI 1; uI 2; uI 3 ]) ());
  check_reject ~expect:(site "sum") ~label:"UserList TInt wrong sum"
    program
    (bare ~redeemer:(uL [ uI 1; uI 2 ]) ());
  check_reject ~expect:"cir: expected integer Data"
    ~label:"UserList TInt element is bytes" program
    (bare ~redeemer:(uL [ uI 1; uB Bytes.empty; uI 3 ]) ())

let t_imap = IR.TMap { key = IR.TInt; value = IR.TInt }

let map_redeemer = uM [ (uI 1, uI 10); (uI 2, uI 20) ]

let test_map_fold _ =
  let elem e i = eproject (evar e) i in
  let prog =
    mini "map-fold"
      (elet "m" t_imap
         (IR.ERedeemer (t_imap, fresh_sp ()))
         (elet "sum" IR.TInt
            (fold_int (IR.UserList (evar "m")) (eint 0)
               (ebinop IR.Add (evar "s")
                  (ebinop IR.Add (elem "x" 1) (elem "x" 0))))
            (reqn "sum" (ebinop IR.Eq (evar "sum") (eint 33)) eunit)))
  in
  let program = o3 prog in
  check_accept ~label:"TMap fold pairs" program
    (bare ~redeemer:map_redeemer ());
  check_reject ~expect:(site "sum") ~label:"TMap fold other map" program
    (bare ~redeemer:(uM [ (uI 1, uI 10) ]) ());
  check_reject ~expect:"cir: expected map Data" ~label:"TMap not a map"
    program
    (bare ~redeemer:(uL [ uI 1 ]) ())

let lookup_prog name key ~hit_ok =
  mini name
    (elet "m" t_imap
       (IR.ERedeemer (t_imap, fresh_sp ()))
       (ematch
          (IR.EMapLookup (evar "m", eint key, fresh_sp ()))
          [
            {
              arm_tag = 0;
              binders = [ ("v", IR.TInt) ];
              arm_body =
                (if hit_ok then
                   reqn "hit" (ebinop IR.Eq (evar "v") (eint 20)) eunit
                 else ereject IR.TUnit "unexpected hit");
            };
            {
              arm_tag = 1;
              binders = [];
              arm_body =
                (if hit_ok then ereject IR.TUnit "miss" else eunit);
            };
          ]))

(* Looking up a byte key can bypass the intermediate option. The first
   hit still wins, even if decoding that hit fails. Counting projections
   includes all pairs without decoding keys or values. *)
let test_map_match_bytes _ =
  let run (ty, size, bad_size) =
    let t = IR.TMap {key = ty; value = IR.TInt} in
    let key = Bytes.make size 'x' in
    let query n =
      let literal = ebytes (Bytes.make n 'x') in
      if ty = IR.TBytes then literal else
      eunop (IR.DecodeData ty) (eunop (IR.EncodeData IR.TBytes) literal)
    in
    let check ?(width = size) n out =
      let found = IR.EMapLookup (evar "m", query width, fresh_sp ()) in
      let first =
        ematch found
          [ {arm_tag = 1; binders = []; arm_body = eint 0};
            {arm_tag = 0; binders = ["n", IR.TInt]; arm_body = evar "n"} ]
      in
      let length e = IR.EListLen (e, fresh_sp ()) in
      let count label e = reqn label (ebinop IR.Eq (length e) (eint n)) in
      mini "byte-keys"
        (elet "m" t (IR.ERedeemer (t, fresh_sp ()))
           (count "keys" (IR.EMapKeys (evar "m", fresh_sp ()))
              (count "entries" (IR.EMapEntries (evar "m", fresh_sp ()))
                 (reqn "first" (ebinop IR.Eq first (eint out)) eunit))))
    in
    let data xs = bare ~redeemer:(uM xs) () in
    let hit n = uB key, uI n in
    let other = uI 1, uB key in
    List.iter (fun level ->
      let p = compile_text level (check 3 7) in
      assert_pluc_accept ~label:"nonbytes key then duplicate" p (data [other; hit 7; hit 9]);
      assert_pluc_reject ~label:"different duplicate wins" p (data [other; hit 9; hit 7]);
      assert_pluc_reject ~label:"bad first value cannot fall through" p
        (data [other; (uB key, uB key); hit 7]);
      assert_pluc_accept ~label:"absent byte key"
        (compile_text level (check 1 0)) (data [other]);
      assert_pluc_accept ~label:"empty map"
        (compile_text level (check 0 0)) (data []);
      Option.iter (fun width ->
        assert_pluc_reject ~label:"typed key checked even for an empty map"
          (compile_text level (check ~width 0 0)) (data [])) bad_size)
      [O.O1; O.O3]
  in
  List.iter run [IR.TBytes, 1, None; IR.THash28, 28, Some 27;
                 IR.THash32, 32, Some 31; IR.TAssetName, 32, Some 33]

let test_map_lookup _ =
  let hit = o3 (lookup_prog "lookup-hit" 2 ~hit_ok:true) in
  let miss_key = o3 (lookup_prog "lookup-miss-hit" 3 ~hit_ok:true) in
  let miss_ok = o3 (lookup_prog "lookup-miss" 3 ~hit_ok:false) in
  let hit_bad = o3 (lookup_prog "lookup-hit-bad" 2 ~hit_ok:false) in
  let r = bare ~redeemer:map_redeemer () in
  check_accept ~label:"lookup hit" hit r;
  check_reject ~label:"lookup absent key" miss_key r;
  check_accept ~label:"lookup miss is None" miss_ok r;
  check_reject ~label:"lookup present key" hit_bad r;
  (* First match wins over a later duplicate key. *)
  check_accept ~label:"lookup first match" hit
    (bare ~redeemer:(uM [ (uI 2, uI 20); (uI 2, uI 99) ]) ());
  let hit = o3 (lookup_prog "lookup-first" 2 ~hit_ok:true) in
  check_reject ~expect:(site "hit") ~label:"lookup ignores later match" hit
    (bare ~redeemer:(uM [ (uI 2, uI 99); (uI 2, uI 20) ]) ())

let test_bool_equality _ =
  let lt a b = ebinop IR.Lt (eint a) (eint b) in
  let chain =
    reqn "t=t" (ebinop IR.Eq (lt 1 2) (ebool true))
      (reqn "f=f" (ebinop IR.Eq (lt 2 1) (ebool false))
         (reqn "lit f=f" (ebinop IR.Eq (ebool false) (ebool false))
            (reqn "t<>f" (ebinop IR.Neq (lt 1 2) (lt 2 1))
               (reqn "f<>t" (ebinop IR.Neq (lt 2 1) (lt 1 2))
                  (reqn "not"
                     (eunop IR.Not (ebinop IR.Eq (lt 1 2) (lt 2 1)))
                     eunit)))))
  in
  check_accept ~label:"Bool ==/!=/not" (o3 (mini "bool-eq" chain))
    (bare ());
  check_reject ~expect:(site "t=f")
    ~label:"Bool true == false"
    (o3
       (mini "bool-eq-bad"
          (reqn "t=f" (ebinop IR.Eq (lt 1 2) (ebool false)) eunit)))
    (bare ());
  check_reject ~expect:(site "f<>f")
    ~label:"Bool false != false"
    (o3
       (mini "bool-neq-bad"
          (reqn "f<>f" (ebinop IR.Neq (lt 2 1) (ebool false)) eunit)))
    (bare ())

let test_withdrawals_votes _ =
  let h1 = uC 0 [ uB (Bytes.make 28 'a') ] in
  let h2 = uC 0 [ uB (Bytes.make 28 'b') ] in
  let wprog =
    mini "withdrawals"
      (elet "sum" IR.TInt
         (fold_int IR.TxWithdrawals (eint 0)
            (ebinop IR.Add (evar "s") (eproject (evar "x") 1)))
         (reqn "wdrl" (ebinop IR.Eq (evar "sum") (eint 12)) eunit))
  in
  let program = o3 wprog in
  check_accept ~label:"withdrawals (cred, lovelace) pairs" program
    (bare ~wdrl:[ (h1, uI 5); (h2, uI 7) ] ());
  check_reject ~expect:(site "wdrl") ~label:"withdrawals wrong sum"
    program
    (bare ~wdrl:[ (h1, uI 5) ] ());
  let vprog =
    mini "votes"
      (elet "n" IR.TInt
         (fold_int IR.TxVotes (eint 0) (ebinop IR.Add (evar "s") (eint 1)))
         (reqn "votes" (ebinop IR.Eq (evar "n") (eint 2)) eunit))
  in
  let vprogram = o3 vprog in
  let voter k = uC 0 [ uB (Bytes.make 28 k) ] in
  check_accept ~label:"votes (voter, map) pairs" vprogram
    (bare ~votes:[ (voter 'v', uM []); (voter 'w', uM []) ] ());
  check_reject ~expect:(site "votes") ~label:"votes wrong count" vprogram
    (bare ~votes:[ (voter 'v', uM []) ] ())

(* ------------------------------------------------------------------ *)
(* TxMintFlattened: the nested mint walk (bind_mint_flat).             *)
(* ------------------------------------------------------------------ *)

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

let other_policy_b = Bytes.make 28 'Q'

let mint_of entries =
  (* [(policy, [(token, qty)])] grouped as the ledger's [Value] map. *)
  List.map
    (fun (pol, toks) ->
      (uB pol, uM (List.map (fun (t, q) -> (uB t, uI q)) toks)))
    entries

(** Fold the flattened mint, summing [f entry] over the entries of the
    own policy ([own_only]) or over every entry. *)
let mint_fold ~own_only f =
  let entry = IR.EUnop (IR.DecodeData mint_entry_ty, evar "x", fresh_sp ()) in
  let is_own =
    ebinop IR.Eq (eproject entry 0)
      (IR.EUnop (IR.DecodeData IR.THash28, IR.EScriptSubject (fresh_sp ()),
                 fresh_sp ()))
  in
  let step = ebinop IR.Add (evar "s") (f entry) in
  fold_int IR.TxMintFlattened (eint 0)
    (if own_only then eif is_own step (evar "s") else step)

let mint_context mint =
  ctx_of ~mint ~inputs:[] ~outputs:[]
    ~range:(interval (bound neginf true) (bound posinf true))
    ~sigs:[] ~redeemer:(uC 1 [])
    ~scriptinfo:(uC (SC.script_info_tag SC.Minting) [ uB policy_b ]) ()

let test_policy_groups _ =
  let entry = eunop (IR.DecodeData mint_entry_ty) (evar "x") in
  let qty = eproject entry 2 in
  let own = ebinop IR.Eq (eproject entry 0) (ebytes policy_b) in
  let step = ebinop IR.Add (ebinop IR.Mul (evar "s") (eint 10)) qty in
  let fold yes no = fold_int IR.TxMintFlattened (eint 0) (eif own yes no) in
  let scoped = fold step (evar "s") in
  let check e n = reqn "result" (ebinop IR.Eq e (eint n)) eunit in
  let raw = mint_of [policy_b,[token_b,1;token_b,2]; other_policy_b,[token_b,9];
                     policy_b,[token_b,3;token_b,4]] in
  List.iter (fun level ->
    let compile body = compile_text level (mini ~purpose:SC.Minting "scoped" body) in
    let text = compile (check scoped 4321) in
    assert_pluc_accept ~label:"reverse order, duplicates, scoped" text (mint_context raw);
    assert_pluc_reject ~label:"reverse order observed" text (mint_context (List.rev raw));
    let bad = uB other_policy_b, uM [uI 1, uB token_b] in
    assert_pluc_accept ~label:"foreign token fields unread" text (mint_context (bad::raw));
    let strict = fold_int IR.TxMintFlattened (eint 0)
      (elet "q" IR.TInt qty (eif own step (evar "s"))) in
    let mixed = compile (reqn "first" (ebinop IR.Eq scoped (eint 4321)) (check strict 4321)) in
    assert_pluc_reject ~label:"strict foreign quantity in a second fold"
      mixed (mint_context (bad::raw));
    let used = fold step (ebinop IR.Add (evar "s") (eint 1)) in
    assert_pluc_accept ~label:"foreign step changes state"
      (compile (check used 4421)) (mint_context raw);
    assert_pluc_reject ~label:"foreign map validated before untaken filter"
      (compile (eif (ebinop IR.Eq (IR.ETxFee (fresh_sp ())) (eint 1))
          eunit (check scoped 4321)))
      (mint_context ((uB other_policy_b,uI 1)::raw)))
    [O.O1; O.O3]

let test_policy_reuse _ =
  let count =
    let lookup = IR.EMapLookup (IR.ETxMintData (fresh_sp ()), evar "p", fresh_sp ()) in
    let ty = IR.TMap {key = IR.TBytes; value = IR.TInt} in
    let keys = IR.EMapKeys (evar "tokens", fresh_sp ()) in
    ematch lookup
      [{arm_tag=0; binders=["tokens",ty]; arm_body=IR.EListLen (keys,fresh_sp ())};
       {arm_tag=1; binders=[]; arm_body=eint 0}]
  in
  let amount key = IR.EMintQty (evar "p",key,fresh_sp ()) in
  let check e n = reqn "quantity" (ebinop IR.Eq e (eint n)) eunit in
  let raw = mint_of [policy_b,[token_b,3;token_b,5]; other_policy_b,[token_b,7];
                     policy_b,[token_b,9]] in
  List.iter (fun level ->
    let compile size rest =
      compile_text level (mini ~purpose:SC.Minting "reuse"
        (elet "p" IR.TBytes (ebytes policy_b)
           (elet "n" IR.TInt count (reqn "count" (ebinop IR.Eq (evar "n") (eint size)) rest))))
    in
    let read n = elet "q" IR.TInt (amount (ebytes token_b)) (check (evar "q") n) in
    let text = compile 2 (read 3) in
    let bad = uB other_policy_b, uI 1 in
    assert_pluc_accept ~label:"first policy and first token, foreign maps untouched"
      text (mint_context (bad::raw@[bad]));
    assert_pluc_reject ~label:"malformed first own map"
      text (mint_context ((uB policy_b,uI 1)::raw));
    assert_pluc_accept ~label:"miss returns zero" (compile 0 (read 0)) (mint_context [bad]);
    assert_pluc_reject ~label:"strict token expression even on miss"
      (compile 0 (check (amount (IR.EReject (IR.TBytes,"bad token",fresh_sp ()))) 0))
      (mint_context []);
    assert_pluc_accept ~label:"shadowed policy has a fresh lookup"
      (compile 2 (elet "p" IR.TBytes (ebytes other_policy_b) (read 7)))
      (mint_context raw))
    [O.O1; O.O3]

(* The old flattening prepended every entry. An additive test cannot
   distinguish that order from forward traversal, or detect a swapped
   policy and token loop. Include a duplicate key and an empty policy. *)
let test_mint_fold_order _ =
  let a = Bytes.of_string "A" and b = Bytes.of_string "B" in
  let raw = mint_of [policy_b, [a, 1; a, 2]; other_policy_b, [];
                     policy_b, [b, 3; a, 4]] in
  let entry = eunop (IR.DecodeData mint_entry_ty) (evar "x") in
  let digit = eproject entry 2 in
  let append value = ebinop IR.Add (ebinop IR.Mul (evar "s") (eint 10)) value in
  let fold body = fold_int IR.TxMintFlattened (eint 0) body in
  let require name expr n = reqn name (ebinop IR.Eq expr (eint n)) in
  let ordered = fold (append digit) in
  let program body = mini ~purpose:SC.Minting "mint-order" body in
  let mixed = program (require "order" ordered 4321
      (require "index" (fold (append (evar "i"))) 123 eunit)) in
  let whole = fold (append (ebinop IR.Add digit (eunop IR.UnConstrTag (evar "x")))) in
  let filtered =
    match ordered with
    | IR.EFold (spec, sp) ->
        IR.EFold ({spec with fold_pred = Some (ebinop IR.Gte digit (eint 3))}, sp)
    | _ -> assert false
  in
  let only = program (require "order" ordered 4321
      (require "filtered" filtered 43 eunit)) in
  let guarded = program (eif (ebinop IR.Eq (IR.ETxFee (fresh_sp ())) (eint 1))
      eunit (require "not taken" ordered 0 eunit)) in
  let indexed =
    match ordered with
    | IR.EFold (spec, sp) ->
        IR.EFold ({spec with fold_body = append (evar "i");
          fold_pred = Some (ebinop IR.Lt digit (eint 3))}, sp)
    | _ -> assert false
  in
  let alias = fold (elet "e" mint_entry_ty entry (append (eproject (evar "e") 2))) in
  let find =
    IR.EFindUnique
      ({find_coll = IR.TxMintFlattened; find_elem = "x"; find_index = "i";
        find_pred = ebinop IR.Eq digit (eint 2); find_ty = IR.TInt;
        find_body = evar "i"}, fresh_sp ())
  in
  let with_find = program (require "order" ordered 4321
      (require "unique" find 2 eunit)) in
  let ctx = mint_context raw in
  List.iter (fun level ->
    let _, artifacts = compile_outcome level only in
    let text = artifacts.Cabol_backend.Backend_artifacts.uplc_text in
    assert_bool "projection-only mint fold does not build Data lists"
      (not (includes text "mkCons"));
    assert_bool "mint fold source map"
      (Option.is_some artifacts.Cabol_backend.Backend_artifacts.source_map_v3);
    assert_pluc_accept ~label:"reversed duplicate mint and filtered reuse" text ctx;
    assert_pluc_reject ~label:"different order" text (mint_context (List.rev raw));
    assert_pluc_reject ~label:"malformed inner map" text
      (mint_context (raw @ [uB other_policy_b, uI 0]));
    let branch = compile_text level guarded in
    assert_pluc_accept ~label:"unselected fold" branch ctx;
    assert_pluc_reject ~label:"strict map traversal before conditional fold"
      branch (mint_context (raw @ [uB other_policy_b, uI 1]));
    assert_pluc_accept ~label:"index advances past rejected predicates"
      (compile_text level (program (require "positions" indexed 23 eunit))) ctx;
    let local = compile_text level (program (require "local" alias 4321 eunit)) in
    assert_bool "record alias reuses fields" (not (includes local "mkCons"));
    assert_pluc_accept ~label:"local mint binding" local ctx;
    assert_pluc_accept ~label:"finding an entry and folding the same mint"
      (compile_text level with_find) ctx;
    assert_pluc_accept ~label:"indexed and ordinary consumers"
      (compile_text level mixed) ctx;
    assert_pluc_accept ~label:"unprojected opaque triple"
      (compile_text level (program (require "raw" whole 4321 eunit))) ctx)
    [O.O1; O.O3];
  check_accept ~label:"debug and release traversal agree" (o3 only) ctx

(** One-shot shape (FC04's mint half): exactly one own-policy entry, of
    quantity one; other policies are ignored. A second fold counts every
    flattened triple, so the outer walk must visit every policy and the
    inner walk every token (the walk was ill-formed before the fix). *)
let test_mint_flattened _ =
  let program =
    o3
      (mini ~purpose:SC.Minting "mint-flat"
         (elet "n" IR.TInt (mint_fold ~own_only:true (fun _ -> eint 1))
            (elet "q" IR.TInt
               (mint_fold ~own_only:true (fun e -> eproject e 2))
               (elet "all" IR.TInt
                  (mint_fold ~own_only:false (fun _ -> eint 1))
                  (reqn "mint-count" (ebinop IR.Eq (evar "n") (eint 1))
                     (reqn "mint-qty" (ebinop IR.Eq (evar "q") (eint 1))
                        (reqn "mint-all"
                           (ebinop IR.Gte (evar "all") (evar "n"))
                           eunit)))))))
  in
  let ctx mint = mint_context (mint_of mint) in
  check_accept ~label:"mint: only own policy, one token"
    program (ctx [ (policy_b, [ (token_b, 1) ]) ]);
  check_accept ~label:"mint: foreign policy after own"
    program
    (ctx [ (policy_b, [ (token_b, 1) ]); (other_policy_b, [ (token_b, 5) ]) ]);
  check_accept ~label:"mint: foreign policy before own"
    program
    (ctx [ (other_policy_b, [ (token_b, 5) ]); (policy_b, [ (token_b, 1) ]) ]);
  check_accept ~label:"mint: foreign policy with two tokens"
    program
    (ctx
       [ (other_policy_b, [ (Bytes.of_string "A", 5); (Bytes.of_string "B", 7) ]);
         (policy_b, [ (token_b, 1) ]) ]);
  check_accept ~label:"mint: foreign policies around own"
    program
    (ctx
       [ (other_policy_b, [ (Bytes.of_string "A", 5) ]);
         (policy_b, [ (token_b, 1) ]);
         (Bytes.make 28 'R', [ (Bytes.of_string "C", 9) ]) ]);
  check_reject ~expect:(site "mint-count") ~label:"mint: no own entry" program
    (ctx [ (other_policy_b, [ (token_b, 1) ]) ]);
  check_reject ~expect:(site "mint-count") ~label:"mint: empty mint" program
    (ctx []);
  check_reject ~expect:(site "mint-count") ~label:"mint: two own tokens" program
    (ctx [ (policy_b, [ (token_b, 1); (Bytes.of_string "Z", 1) ]) ]);
  check_reject ~expect:(site "mint-qty") ~label:"mint: own quantity two" program
    (ctx [ (policy_b, [ (token_b, 2) ]) ]);
  check_reject ~expect:(site "mint-qty") ~label:"mint: own burn (qty -1)" program
    (ctx [ (policy_b, [ (token_b, -1) ]) ]);
  (* The flat fold must stay compact: a tiny program, far below maxTxSize. *)
  let _, a =
    compile_outcome O.O3
      (mini ~purpose:SC.Minting "mint-flat-size"
         (reqn "mint-count" (ebinop IR.Eq
            (mint_fold ~own_only:true (fun _ -> eint 1)) (eint 1)) eunit))
  in
  let prog = a.Cabol_backend.Backend_artifacts.uplc_program in
  let v1, v2, v3 = prog.U.version in
  match Cabol_uplc.Flat_encode.encode_program (v1, v2, v3) prog.U.term with
  | None -> assert_failure "flat encoding failed"
  | Some bytes ->
      assert_bool
        (Printf.sprintf "mint fold -O3 flat %d B must stay compact"
           (Bytes.length bytes))
        (Bytes.length bytes < 1200)

(* ------------------------------------------------------------------ *)
(* BLOCKING-8: arity checks without a length loop.                     *)
(* ------------------------------------------------------------------ *)

let arity_prog name arity =
  let r =
    IR.TRecord
      { name = "R1"; constr_tag = 0; arity; fields = [ ("a", IR.TInt) ] }
  in
  mini ~purpose:SC.Spending name
    (elet "d" r (IR.EDatum (r, fresh_sp ())) eunit)

let arity_ctx datum =
  ctx_of ~inputs:[] ~outputs:[]
    ~range:(interval (bound neginf true) (bound posinf true))
    ~sigs:[] ~redeemer:(uC 1 [])
    ~scriptinfo:(scriptinfo_spending spent_ref datum) ()

let test_arity_probes _ =
  let one = uC 0 [ uI 1 ] and two = uC 0 [ uI 1; uI 2 ] in
  let zero = uC 0 [] in
  let exact = o3 (arity_prog "arity-exact" IR.Exact_arity) in
  check_accept ~label:"exact: 1 field" exact (arity_ctx one);
  check_reject ~expect:"cir: bad record arity"
    ~label:"exact: extra field" exact (arity_ctx two);
  check_reject ~label:"exact: short" exact (arity_ctx zero);
  let open_ = o3 (arity_prog "arity-open" IR.Open_arity) in
  check_accept ~label:"open: 1 field" open_ (arity_ctx one);
  check_accept ~label:"open: extra field" open_ (arity_ctx two);
  check_reject ~label:"open: short" open_ (arity_ctx zero)

(** No [PListLength] loop anywhere in the lowering (arity is [nullList]
    on the n-th tail). *)
let test_no_list_length_loop _ =
  let open Cabol_cps.Cps_ast in
  let n = ref 0 in
  let rec go = function
    | TLocated (_, t) | THalt t | TSelect (t, _) -> go t
    | TValue _ | TVar _ | TError _ -> ()
    | TLet (_, e, b) -> go e; go b
    | TLetCont (_, _, b, r) -> go b; go r
    | TApp (f, args) -> go f; List.iter go args
    | TContApp (_, args) -> List.iter go args
    | TPrimApp (op, args, _) ->
        if op = PListLength then incr n;
        List.iter go args
    | TIf (c, a, b) -> go c; go a; go b
    | TConstr (_, fields) -> List.iter go fields
    | TCase (s, branches) -> go s; List.iter go branches
  in
  List.iter
    (fun prog ->
      match Lower.lower_program prog with
      | Error ds -> assert_failure ("lower failed: " ^ diag_text ds)
      | Ok cps -> go cps.Cabol_cps.Cps_ast.body)
    [ arity_prog "a" IR.Exact_arity; arity_prog "b" IR.Open_arity; param_prog ];
  assert_equal ~msg:"PListLength prims" ~printer:string_of_int 0 !n

(* ------------------------------------------------------------------ *)
(* validate / R1R2 unit tests (moved from the 1A battery).             *)
(* ------------------------------------------------------------------ *)

let test_validate_shape_errors _ =
  let p = mini "shape" eunit in
  let if_bad = eif (ebool true) (ebytes (Bytes.of_string "x")) (eint 1) in
  (match IR.typeof_expr p [] if_bad with
  | Ok _ -> assert_failure "expected CIR-E-TYPE for if mismatch"
  | Error d -> assert_bool "expected CIR-E-TYPE" (d.D.code = "CIR-E-TYPE"));
  (match IR.typeof_expr p [] (eunop IR.Neg (ebool true)) with
  | Ok _ -> assert_failure "expected CIR-E-TYPE for Neg Bool"
  | Error d -> assert_bool "expected CIR-E-TYPE" (d.D.code = "CIR-E-TYPE"));
  match IR.typeof_expr p [] (ereject IR.TInt "nope") with
  | Ok t -> assert_bool "EReject carries its type" (t = IR.TInt)
  | Error d -> assert_failure ("EReject failed: " ^ D.to_string d)

let test_validate_cycles _ =
  let mk fn target =
    {
      IR.fn_name = fn;
      fn_params = [];
      fn_return = IR.TUnit;
      fn_body = ecall target [];
      fn_span = fresh_sp ();
    }
  in
  let cycle = mini ~fns:[ mk "f" "g"; mk "g" "f" ] "cyc" eunit in
  let self = mini ~fns:[ mk "f" "f" ] "self" eunit in
  let refuse = function
    | Ok () -> assert_failure "expected CIR-E-CYCLE"
    | Error ds -> assert_bool "expected CIR-E-CYCLE" (has_code "CIR-E-CYCLE" ds)
  in
  refuse (IR.validate cycle);
  refuse (IR.validate self);
  refuse (IR.validate ~allow_self_recursion:true cycle);
  assert_bool "CABOL can lower a direct self-call"
    (Result.is_ok (IR.validate ~allow_self_recursion:true self))

let t_datum_r =
  IR.TRecord
    {
      name = "D";
      constr_tag = 0;
      arity = IR.Exact_arity;
      fields = [ ("a", IR.TInt) ];
    }

let test_validate_purpose _ =
  (match IR.validate (mini "own-none" (IR.EOwnTxOutRef (fresh_sp ()))) with
  | Ok () -> assert_failure "expected CIR-E-PURPOSE for EOwnTxOutRef"
  | Error ds -> assert_bool "expected CIR-E-PURPOSE" (has_code "CIR-E-PURPOSE" ds));
  match
    IR.validate
      (mini ~purpose:SC.Minting "datum-minting"
         (elet "d" t_datum_r (IR.EDatum (t_datum_r, fresh_sp ())) eunit))
  with
  | Ok () -> assert_failure "expected CIR-E-PURPOSE for EDatum/Minting"
  | Error ds -> assert_bool "expected CIR-E-PURPOSE" (has_code "CIR-E-PURPOSE" ds)

(** R1/R2: the canonical well-typed unconditional accept ([EUnit], through
    pure lets) warns; any real check does not. *)
let test_unconditional_accept_warning _ =
  let warns body =
    IR.unconditional_accept_warning (mini "w" body) <> None
  in
  assert_bool "EUnit warns" (warns eunit);
  assert_bool "pure let + EUnit warns"
    (warns (elet "x" IR.TInt (eint 1) eunit));
  assert_bool "require(true) warns" (warns (req (ebool true) eunit));
  assert_bool "EBool true warns" (warns (ebool true));
  assert_bool "require(false) does not warn"
    (not (warns (req (ebool false) eunit)));
  assert_bool "a real check does not warn"
    (not (warns (req (ebinop IR.Lt (eint 1) (eint 2)) eunit)));
  assert_bool "a purpose silences the warning"
    (IR.unconditional_accept_warning (mini ~purpose:SC.Minting "w" eunit)
    = None);
  let out, _ = compile_outcome O.O3 (mini "warn-eunit" eunit) in
  assert_bool "compile surfaces CIR-W-R1R2"
    (List.exists (fun d -> d.D.code = "CIR-W-R1R2") out.CC.diagnostics)

let suite =
  "cardano_ir_blockers"
  >::: [
        "fence-matrix" >:: test_fence_matrix;
        "fence-infinities-closure" >:: test_fence_infinities_and_closure;
        "six-purposes" >:: test_six_purposes;
        "swap-order-call" >:: test_swap_order_call;
        "shadowing" >:: test_shadowing;
        "reserved-names" >:: test_reserved_names;
        "script-params" >:: test_script_params;
        "unchecked-signers" >:: test_unchecked_signers;
        "unchecked-elisions" >:: test_unchecked_elisions;
        "userlist-primitives" >:: test_userlist_primitives;
        "map-fold" >:: test_map_fold;
        "map-lookup" >:: test_map_lookup;
        "policy-groups" >:: test_policy_groups;
        "policy-reuse" >:: test_policy_reuse;
        "mint-flattened" >:: test_mint_flattened;
        "mint-fold-order" >:: test_mint_fold_order;
        "map-match-bytes" >:: test_map_match_bytes;
        "bool-equality" >:: test_bool_equality;
        "withdrawals-votes" >:: test_withdrawals_votes;
        "arity-probes" >:: test_arity_probes;
        "no-list-length-loop" >:: test_no_list_length_loop;
        "validate-shape-errors" >:: test_validate_shape_errors;
        "validate-cycles" >:: test_validate_cycles;
        "validate-purpose" >:: test_validate_purpose;
        "unconditional-accept-warning" >:: test_unconditional_accept_warning;
      ]

let () = run_test_tt_main suite
