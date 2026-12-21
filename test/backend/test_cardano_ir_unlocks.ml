(** Wave 3c Phase 3c-1 — [Cardano_ir] high-leverage unlocks battery.

    Covers the new Phase 3c-1 constructors end to end (compiled at both
    [-O3] and labelled [-O1], executed through pinned [pluc]):

    - multi-purpose [EDispatch] across Spending/Minting/Certifying/
      Proposing with Rewarding/Voting fail-closed, plus [validate]
      purpose-legality unit checks;
    - [ETxInProj] over [TxInputs] and [TxRefInputs];
    - [ETxFee], [ETxId], [EWithdrawOf], [EMintQty];
    - all crypto hashes, the three signature verifiers (valid + tampered),
      [SliceBytes]/[AppendBytes]/[ByteLength]/[SerialiseData] and the
      remaining byte-string operators;
    - [TMap] fold/lookup and [TList]/Data-list length/membership/fold.

    Fixture signing keys are fixed ([sha256] of a tag string), so every
    signature vector below is deterministic. *)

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

let o3 = progs

let bare ?(redeemer = uC 1 []) ?(sigs = []) ?wdrl ?votes
    ?(range = interval (bound neginf true) (bound posinf true)) () =
  ctx_of ?wdrl ?votes ~inputs:[] ~outputs:[] ~range ~sigs ~redeemer
    ~scriptinfo:(uC 1 []) ()

let has_code code ds = List.exists (fun d -> d.D.code = code) ds

(** Hex (lower or upper case) to raw bytes. *)
let hx s =
  let d c =
    match c with
    | '0' .. '9' -> Char.code c - 48
    | 'a' .. 'f' -> Char.code c - 87
    | 'A' .. 'F' -> Char.code c - 55
    | _ -> failwith "hx: bad nibble"
  in
  let n = String.length s in
  assert (n mod 2 = 0);
  Bytes.init (n / 2) (fun i -> Char.chr (d s.[2 * i] * 16 + d s.[2 * i + 1]))

let ebytes_h s = ebytes (hx s)
let eternop op a b c = IR.ETernop (op, a, b, c, fresh_sp ())
let etxin p e = IR.ETxInProj (p, e, fresh_sp ())
let efee = IR.ETxFee (fresh_sp ())
let etxid = IR.ETxId (fresh_sp ())
let ewithdraw c = IR.EWithdrawOf (c, fresh_sp ())
let emintqty p t = IR.EMintQty (p, t, fresh_sp ())
let elistlen e = IR.EListLen (e, fresh_sp ())
let elistmem a b = IR.EListMem (a, b, fresh_sp ())
let esicert = IR.EScriptInfoArg (IR.SICert, fresh_sp ())
let esiprop = IR.EScriptInfoArg (IR.SIProposal, fresh_sp ())
let edispatch arms = IR.EDispatch (arms, fresh_sp ())

let arm purpose body =
  { IR.dispatch_purpose = purpose; IR.dispatch_body = body }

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

let find_where coll pred ty body =
  IR.EFindUnique
    ( {
        find_coll = coll;
        find_elem = "x";
        find_index = "i";
        find_pred = pred;
        find_ty = ty;
        find_body = body;
      },
      fresh_sp () )

(* ------------------------------------------------------------------ *)
(* Multi-purpose dispatch.                                             *)
(* ------------------------------------------------------------------ *)

let t_datum =
  IR.TRecord
    {
      name = "D";
      constr_tag = 0;
      arity = IR.Exact_arity;
      fields = [ ("seller", IR.THash28); ("amount", IR.TInt) ];
    }

let datum_data = uC 0 [ uB seller_b; uI 5 ]

let dispatch_prog =
  mini "multi-purpose"
    (edispatch
       [
         arm SC.Spending
           (elet "d" t_datum
              (IR.EDatum (t_datum, fresh_sp ()))
              (reqn "spend-seller"
                 (ebinop IR.Eq (eproject (evar "d") 0) (ebytes seller_b))
                 (reqn "spend-amount"
                    (ebinop IR.Eq (eproject (evar "d") 1) (eint 5))
                    eunit)));
         arm SC.Minting
           (reqn "mint-qty"
              (ebinop IR.Eq
                 (emintqty (ebytes policy_b) (ebytes token_b))
                 (eint 1))
              eunit);
         arm SC.Certifying
           (reqn "cert-arg"
              (ebinop IR.Eq esicert (IR.ERedeemer (IR.TOpaqueData,
                                                 fresh_sp ())))
              eunit);
         arm SC.Proposing
           (reqn "prop-arg"
              (ebinop IR.Eq esiprop (IR.ERedeemer (IR.TOpaqueData,
                                                 fresh_sp ())))
              eunit);
       ])

let range_all = interval (bound neginf true) (bound posinf true)

let spend_ctx =
  ctx_of ~inputs:[] ~outputs:[] ~range:range_all ~sigs:[]
    ~redeemer:(uC 1 [])
    ~scriptinfo:(scriptinfo_spending spent_ref datum_data)
    ()

let mint_ctx =
  ctx_of
    ~mint:[ (uB policy_b, uM [ (uB token_b, uI 1) ]) ]
    ~inputs:[] ~outputs:[] ~range:range_all ~sigs:[]
    ~redeemer:(uC 1 [])
    ~scriptinfo:(uC (SC.script_info_tag SC.Minting) [ uB policy_b ])
    ()

let cert_data = uC 0 [ uI 7 ]
let prop_data = uL [ uI 1; uI 2 ]

let cert_ctx =
  ctx_of ~inputs:[] ~outputs:[] ~range:range_all ~sigs:[]
    ~redeemer:cert_data
    ~scriptinfo:(uC (SC.script_info_tag SC.Certifying) [ uI 2; cert_data ])
    ()

let prop_ctx =
  ctx_of ~inputs:[] ~outputs:[] ~range:range_all ~sigs:[]
    ~redeemer:prop_data
    ~scriptinfo:(uC (SC.script_info_tag SC.Proposing) [ uI 0; prop_data ])
    ()

let rewarding_ctx =
  ctx_of ~inputs:[] ~outputs:[] ~range:range_all ~sigs:[]
    ~redeemer:(uC 1 [])
    ~scriptinfo:
      (uC (SC.script_info_tag SC.Rewarding) [ uC 0 [ uB (Bytes.make 28 'R') ] ])
    ()

let voting_ctx =
  ctx_of ~inputs:[] ~outputs:[] ~range:range_all ~sigs:[]
    ~redeemer:(uC 1 [])
    ~scriptinfo:
      (uC (SC.script_info_tag SC.Voting) [ uC 0 [ uB (Bytes.make 28 'V') ] ])
    ()

let test_dispatch_accept _ =
  let program = o3 dispatch_prog in
  check_accept ~label:"dispatch spending" program spend_ctx;
  check_accept ~label:"dispatch minting" program mint_ctx;
  check_accept ~label:"dispatch certifying" program cert_ctx;
  check_accept ~label:"dispatch proposing" program prop_ctx

let test_dispatch_reject _ =
  let program = o3 dispatch_prog in
  check_reject ~expect:"cir: unhandled purpose" ~label:"dispatch rewarding"
    program rewarding_ctx;
  check_reject ~expect:"cir: unhandled purpose" ~label:"dispatch voting"
    program voting_ctx;
  (* Wrong datum in the spending arm rejects at the arm check. *)
  let bad_spend =
    ctx_of ~inputs:[] ~outputs:[] ~range:range_all ~sigs:[]
      ~redeemer:(uC 1 [])
      ~scriptinfo:
        (scriptinfo_spending spent_ref (uC 0 [ uB seller_b; uI 6 ]))
      ()
  in
  check_reject ~expect:(site "spend-amount") ~label:"dispatch bad datum"
    program bad_spend

let expect_error code prog =
  match IR.validate prog with
  | Ok () -> assert_failure ("expected " ^ code)
  | Error ds -> assert_bool ("expected " ^ code) (has_code code ds)

let test_dispatch_validate _ =
  (match IR.validate dispatch_prog with
  | Ok () -> ()
  | Error ds -> assert_failure ("dispatch should validate: " ^ diag_text ds));
  (* Purpose-specific expressions leak outside their arm. *)
  expect_error "CIR-E-PURPOSE"
    (mini "datum-top" (IR.EDatum (t_datum, fresh_sp ())));
  expect_error "CIR-E-PURPOSE"
    (mini "ownref-top" (IR.EOwnTxOutRef (fresh_sp ())));
  expect_error "CIR-E-PURPOSE"
    (mini "sicert-top" (IR.EScriptInfoArg (IR.SICert, fresh_sp ())));
  expect_error "CIR-E-PURPOSE"
    (mini "sicert-spend"
       (edispatch [ arm SC.Spending esicert ]));
  expect_error "CIR-E-PURPOSE"
    (mini "datum-mint"
       (edispatch [ arm SC.Minting (IR.EDatum (t_datum, fresh_sp ())) ]));
  (* Structural dispatch errors. *)
  expect_error "CIR-E-DUP"
    (mini "dup-arms"
       (edispatch [ arm SC.Spending eunit; arm SC.Spending eunit ]));
  expect_error "CIR-E-ARITY" (mini "no-arms" (edispatch []));
  expect_error "CIR-E-PURPOSE"
    (mini ~purpose:SC.Spending "fixed-mismatch"
       (edispatch [ arm SC.Minting eunit ]));
  (* Matching fixed purpose validates. *)
  (match
     IR.validate
       (mini ~purpose:SC.Spending "fixed-ok"
          (edispatch [ arm SC.Spending eunit ]))
   with
  | Ok () -> ()
  | Error ds ->
      assert_failure ("fixed dispatch should validate: " ^ diag_text ds));
  (* Purpose-polymorphic subject stays legal anywhere. *)
  (match
     IR.validate
       (mini "subject-top"
          (elet "_s" IR.TOpaqueData (IR.EScriptSubject (fresh_sp ())) eunit))
   with
  | Ok () -> ()
  | Error ds ->
      assert_failure ("subject should validate: " ^ diag_text ds))

(* ------------------------------------------------------------------ *)
(* TxInInfo / reference-input projections.                             *)
(* ------------------------------------------------------------------ *)

let pkh_b = Bytes.make 28 'K'
let inline_datum = uI 42

let out_pkh =
  txout (addr_pkh pkh_b) 1_000_000 [ (policy_b, token_b, 7) ] (Some inline_datum)

let out_script = txout (addr_script script_h) 500 [] None
let in0 = txin 0 out_pkh
let in1 = txin 1 out_script
let ref0 = txin 5 out_pkh

let inputs_ctx ?(redeemer = uC 1 []) () =
  ctx_of ~inputs:[ in0; in1 ] ~outputs:[] ~range:range_all ~sigs:[]
    ~redeemer ~scriptinfo:(uC 1 []) ()

let refinputs_ctx_with_refs =
  (* [ctx_of] has no reference-input slot; build the context directly. *)
  uC 0
    [
      uC 0
        [
          uL [];
          uL [ ref0 ];
          uL [];
          uI 1;
          uM [];
          uL [];
          uM [];
          range_all;
          uL [];
          uM [];
          uM [];
          uB txid_b;
          uM [];
          uL [];
          nothing;
          nothing;
        ];
      uC 1 [];
      uC 1 [];
    ]

let txin_sum_prog coll expected =
  mini "txin-sum"
    (reqn "sum"
       (ebinop IR.Eq
          (fold_int coll (eint 0)
             (ebinop IR.Add (evar "s")
                (etxin (IR.InTxOut IR.OutLovelace) (evar "x"))))
          (eint expected))
       eunit)

let test_txin_fold_sum _ =
  check_accept ~label:"inputs lovelace sum" (o3 (txin_sum_prog IR.TxInputs 1_000_500))
    (inputs_ctx ());
  check_reject ~expect:(site "sum") ~label:"inputs lovelace wrong sum"
    (o3 (txin_sum_prog IR.TxInputs 1))
    (inputs_ctx ())

let test_txref_fold_sum _ =
  check_accept ~label:"refinputs lovelace sum"
    (o3 (txin_sum_prog IR.TxRefInputs 1_000_000))
    refinputs_ctx_with_refs

let idx0 = ebinop IR.Eq (etxin IR.InOutRefIdx (evar "x")) (eint 0)
let idx1 = ebinop IR.Eq (etxin IR.InOutRefIdx (evar "x")) (eint 1)

(** Raw bytes back to hex. *)
let hex_of_bytes b =
  let hexd = Bytes.of_string "0123456789abcdef" in
  let n = Bytes.length b in
  let s = Bytes.create (n * 2) in
  for i = 0 to n - 1 do
    Bytes.set s (2 * i) (Bytes.get hexd (Char.code (Bytes.get b i) lsr 4));
    Bytes.set s (2 * i + 1)
      (Bytes.get hexd (Char.code (Bytes.get b i) land 15))
  done;
  Bytes.to_string s

(** Flip the first byte of a hex digest (still valid hex, wrong value). *)
let tamper_hex hex =
  let b = hx hex in
  Bytes.set b 0 (Char.chr (Char.code (Bytes.get b 0) lxor 0x01));
  hex_of_bytes b

let check_proj ~label ty proj expected =
  let prog =
    o3
      (mini "txin-proj"
         (elet "v" ty
            (find_where IR.TxInputs idx0 ty (etxin proj (evar "x")))
            (reqn "proj" (ebinop IR.Eq (evar "v") expected) eunit)))
  in
  check_accept ~label prog (inputs_ctx ())

let test_txin_projections _ =
  (* First input: key address, lovelace, asset, inline datum. *)
  check_proj ~label:"InOutRefIdx" IR.TInt IR.InOutRefIdx (eint 0);
  check_proj ~label:"InOutRefTxId" IR.THash32 IR.InOutRefTxId
    (ebytes txid_b);
  check_proj ~label:"InTxOut pkh" IR.TBytes
    (IR.InTxOut IR.OutPaymentPkh) (ebytes pkh_b);
  check_proj ~label:"InTxOut lovelace" IR.TInt
    (IR.InTxOut IR.OutLovelace) (eint 1_000_000);
  check_proj ~label:"InTxOut asset" IR.TInt
    (IR.InTxOut (IR.OutAsset { policy = ebytes policy_b; token = ebytes token_b }))
    (eint 7);
  check_proj ~label:"InTxOut hasInlineDatum" IR.TBool
    (IR.InTxOut IR.OutHasInlineDatum) (ebool true);
  (* Inline datum decodes as TInt 42. *)
  let prog2 =
    o3
      (mini "inline-datum"
         (elet "d" IR.TOpaqueData
            (find_where IR.TxInputs idx0 IR.TOpaqueData
               (etxin (IR.InTxOut IR.OutInlineDatum) (evar "x")))
            (reqn "datum"
               (ebinop IR.Eq
                  (IR.EUnop (IR.DecodeData IR.TInt, evar "d", fresh_sp ()))
                  (eint 42))
               eunit)))
  in
  check_accept ~label:"InTxOut inlineDatum" prog2 (inputs_ctx ());
  (* Second input: script address, no datum. *)
  let prog3 =
    o3
      (mini "script-out"
         (elet "h" IR.THash28
            (find_where IR.TxInputs idx1 IR.THash28
               (etxin (IR.InTxOut IR.OutScriptHash) (evar "x")))
            (elet "noinline" IR.TBool
               (find_where IR.TxInputs idx1 IR.TBool
                  (etxin (IR.InTxOut IR.OutHasInlineDatum) (evar "x")))
               (reqn "hash"
                  (ebinop IR.Eq (evar "h") (ebytes script_h))
                  (reqn "noinline" (ebinop IR.Eq (evar "noinline") (ebool false))
                     eunit)))))
  in
  check_accept ~label:"script output projections" prog3 (inputs_ctx ());
  (* Pays predicates over the first input. *)
  let prog4 =
    o3
      (mini "pays"
         (elet "kp" IR.TBool
            (find_where IR.TxInputs idx0 IR.TBool
               (etxin (IR.InTxOut (IR.OutPaysPkh (ebytes pkh_b))) (evar "x")))
            (elet "ks" IR.TBool
               (find_where IR.TxInputs idx0 IR.TBool
                  (etxin (IR.InTxOut (IR.OutPaysScript (ebytes script_h)))
                     (evar "x")))
               (reqn "pays-pkh"
                  (ebinop IR.Eq (evar "kp") (ebool true))
                  (reqn "pays-script"
                     (ebinop IR.Eq (evar "ks") (ebool false))
                     eunit)))))
  in
  check_accept ~label:"pays predicates" prog4 (inputs_ctx ());
  (* InOutRef equals the expected TxOutRef Data. *)
  let prog5 =
    o3
      (mini "outref"
         (elet "r" IR.TOpaqueData
            (find_where IR.TxInputs idx0 IR.TOpaqueData
               (etxin IR.InOutRef (evar "x")))
            (reqn "ref"
               (ebinop IR.Eq (evar "r")
                  (IR.ERedeemer (IR.TOpaqueData, fresh_sp ())))
               eunit)))
  in
  let ctx =
    ctx_of ~inputs:[ in0; in1 ] ~outputs:[] ~range:range_all ~sigs:[]
      ~redeemer:(uC 0 [ uB txid_b; uI 0 ])
      ~scriptinfo:(uC 1 []) ()
  in
  check_accept ~label:"InOutRef data" prog5 ctx

let test_txref_projections _ =
  let prog =
    o3
      (mini "ref-proj"
         (elet "pkh" IR.TBytes
            (IR.EFindUnique
               ( {
                   find_coll = IR.TxRefInputs;
                   find_elem = "x";
                   find_index = "i";
                   find_pred = ebool true;
                   find_ty = IR.TBytes;
                   find_body =
                     etxin (IR.InTxOut IR.OutPaymentPkh) (evar "x");
                 },
                 fresh_sp () ))
            (reqn "pkh" (ebinop IR.Eq (evar "pkh") (ebytes pkh_b)) eunit)))
  in
  check_accept ~label:"refinput pkh" prog refinputs_ctx_with_refs

(* ------------------------------------------------------------------ *)
(* TxFee, TxId, withdrawals and mint helpers.                          *)
(* ------------------------------------------------------------------ *)

let cred_a = uC 0 [ uB (Bytes.make 28 'a') ]
let cred_b = uC 0 [ uB (Bytes.make 28 'b') ]
let cred_z = uC 0 [ uB (Bytes.make 28 'z') ]

let test_fee_txid _ =
  let prog =
    o3
      (mini "fee-txid"
         (elet "id" IR.THash32 etxid
            (reqn "fee" (ebinop IR.Eq efee (eint 1))
               (reqn "txid"
                  (ebinop IR.Eq (evar "id")
                     (IR.ERedeemer (IR.THash32, fresh_sp ())))
                  eunit))))
  in
  let ctx = bare ~redeemer:(uB txid_b) () in
  check_accept ~label:"fee and txid" prog ctx;
  let bad_fee =
    o3
      (mini "bad-fee"
         (reqn "fee" (ebinop IR.Eq efee (eint 2)) eunit))
  in
  check_reject ~expect:(site "fee") ~label:"wrong fee" bad_fee (bare ())

let test_withdraw_helper _ =
  let prog name cred_expr expected =
    o3
      (mini name
         (elet "w" IR.TInt (ewithdraw cred_expr)
            (reqn "wdrl" (ebinop IR.Eq (evar "w") (eint expected)) eunit)))
  in
  let hit =
    prog "wdrl-hit" (IR.ERedeemer (IR.TOpaqueData, fresh_sp ())) 5
  in
  let ctx =
    bare ~wdrl:[ (cred_a, uI 5); (cred_b, uI 7) ] ~redeemer:cred_a ()
  in
  check_accept ~label:"withdraw present" hit ctx;
  check_reject ~expect:(site "wdrl") ~label:"withdraw wrong amount"
    (prog "wdrl-bad" (IR.ERedeemer (IR.TOpaqueData, fresh_sp ())) 6)
    ctx;
  let miss =
    prog "wdrl-miss" (IR.ERedeemer (IR.TOpaqueData, fresh_sp ())) 0
  in
  check_accept ~label:"withdraw missing is zero" miss
    (bare ~wdrl:[ (cred_a, uI 5) ] ~redeemer:cred_z ())

let test_mintqty_helper _ =
  let prog name tok expected =
    o3
      (mini name
         (reqn "mint"
            (ebinop IR.Eq
               (emintqty (ebytes policy_b) (ebytes tok))
               (eint expected))
            eunit))
  in
  let ctx =
    ctx_of
      ~mint:[ (uB policy_b, uM [ (uB token_b, uI 3) ]) ]
      ~inputs:[] ~outputs:[] ~range:range_all ~sigs:[]
      ~redeemer:(uC 1 [])
      ~scriptinfo:(uC 1 []) ()
  in
  check_accept ~label:"mint qty present" (prog "mint-hit" token_b 3) ctx;
  check_accept ~label:"mint qty missing token is zero"
    (prog "mint-miss" (Bytes.of_string "ZZZ") 0)
    ctx;
  check_reject ~expect:(site "mint") ~label:"mint qty wrong"
    (prog "mint-bad" token_b 4)
    ctx

(* ------------------------------------------------------------------ *)
(* Crypto, ByteString, TMap and TList.                                 *)
(* ------------------------------------------------------------------ *)

let test_hashes _ =
  let abc = ebytes (Bytes.of_string "abc") in
  let req_hex name op hex =
    reqn name
      (ebinop IR.Eq
         (IR.EUnop (op, abc, fresh_sp ()))
         (ebytes_h hex))
  in
  let prog =
    o3
      (mini "hashes"
         (req_hex "sha2" IR.Sha2_256
            "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad"
            (req_hex "sha3" IR.Sha3_256
               "3a985da74fe225b2045c172d6bd390bd855f086e3e9d525b46bfe24511431532"
               (req_hex "blake256" IR.Blake2b_256
                  "bddd813c634239723171ef3fee98579b94964e3bb1cb3e427262c8c068d52319"
                  (req_hex "blake224" IR.Blake2b_224
                     "9bd237b02a29e43bdd6738afa5b53ff0eee178d6210b618e4511aec8"
                     (req_hex "keccak" IR.Keccak_256
                        "4e03657aea45a94fc7d47ba826c8d667c0d1e6e33a64a036ec44f58fa12d6c45"
                        eunit))))))
  in
  check_accept ~label:"all five hashes" prog (bare ());
  let bad =
    o3
      (mini "hash-bad"
         (reqn "sha2"
            (ebinop IR.Eq
               (IR.EUnop (IR.Sha2_256, abc, fresh_sp ()))
               (ebytes_h
                  "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ae"))
            eunit))
  in
  check_reject ~expect:(site "sha2") ~label:"tampered digest" bad (bare ())

(* Deterministic vectors: keys are sha256(tag); messages are sha256(tag)
   except ed25519 which signs b"abc" directly. *)
let ed_pk = "402e328251f221237f0b738f6acb8492fd70614d61deb1f6f8e020eb5ced7b38"

let ed_sig =
  "e582db5abcb31bc0a54aeff12c9c615c8503cbb6bad2d08e9487076fd4c39d78e15aa157a10484d1bf6a9d8d8f6061d0626169da092e30114b6cd89b8f6d010b"

let ec_pk = "0212ea0bc990a7bbdfeeb99b7314f4d1dc842ee658e660add69229e065d0f796c8"
let ec_msg = "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad"

let ec_sig =
  "4494160407bed3c78ca2c6d77d1dbe6c50a9a996558fd6a3911b3edc5374fae1598df8efdb72e0d0c92cc435464e78612e6467e65722679e8355b3615bf0bf3c"

let schn_pk = "37732f2e11151843fa8d520a9130e111fbf0a4972a3baad858ea75aee0047f8d"
let schn_msg = "8b903a5fbb8c71afe3f7ee5bb550828b74a50a01cae940cafd626ea6043abce0"

let schn_sig =
  "7a8d79af8e83f2b1a50418412ddf070afa54e037b8c8d17e501558cc7643cee86546e8163c19e8e189721f7c86ba76736bdb4b1328389ff457acfc374807fe57"

let verify_prog name op pk msg s =
  o3
    (mini name
       (reqn "sig"
          (eternop op (ebytes_h pk) (ebytes_h msg) (ebytes_h s))
          eunit))

let test_verify_ed25519 _ =
  let msg = hex_of_bytes (Bytes.of_string "abc") in
  check_accept ~label:"ed25519 valid"
    (verify_prog "ed-ok" IR.VerifyEd25519 ed_pk msg ed_sig)
    (bare ());
  check_reject ~expect:(site "sig") ~label:"ed25519 tampered"
    (verify_prog "ed-bad" IR.VerifyEd25519 ed_pk msg (tamper_hex ed_sig))
    (bare ())

let test_verify_ecdsa _ =
  check_accept ~label:"ecdsa valid"
    (verify_prog "ec-ok" IR.VerifyEcdsaSecp256k1 ec_pk ec_msg ec_sig)
    (bare ());
  check_reject ~expect:(site "sig") ~label:"ecdsa tampered"
    (verify_prog "ec-bad" IR.VerifyEcdsaSecp256k1 ec_pk ec_msg
       (tamper_hex ec_sig))
    (bare ())

let test_verify_schnorr _ =
  check_accept ~label:"schnorr valid"
    (verify_prog "schn-ok" IR.VerifySchnorrSecp256k1 schn_pk schn_msg schn_sig)
    (bare ());
  check_reject ~expect:(site "sig") ~label:"schnorr tampered"
    (verify_prog "schn-bad" IR.VerifySchnorrSecp256k1 schn_pk schn_msg
       (tamper_hex schn_sig))
    (bare ())

let test_bytestring_ops _ =
  let prog =
    o3
      (mini "bytes-ops"
         (reqn "slice"
            (ebinop IR.Eq
               (eternop IR.SliceBytes (eint 1) (eint 2)
                  (ebytes (Bytes.of_string "abcdef")))
               (ebytes (Bytes.of_string "bc")))
            (reqn "append"
               (ebinop IR.Eq
                  (ebinop IR.AppendBytes (ebytes (Bytes.of_string "ab"))
                     (ebytes (Bytes.of_string "cd")))
                  (ebytes (Bytes.of_string "abcd")))
               (reqn "cons"
                  (ebinop IR.Eq
                     (ebinop IR.ConsByte (eint 65) (ebytes (Bytes.of_string "BC")))
                     (ebytes (Bytes.of_string "ABC")))
                  (reqn "index"
                     (ebinop IR.Eq
                        (ebinop IR.IndexByte
                           (ebytes (Bytes.of_string "ABC"))
                           (eint 0))
                        (eint 65))
                     (reqn "len"
                        (ebinop IR.Eq
                           (eunop IR.ByteLength
                              (ebytes (Bytes.of_string "abc")))
                           (eint 3))
                        (reqn "compl"
                           (ebinop IR.Eq
                              (eunop IR.ComplementBytes (ebytes (Bytes.make 1 '\x00')))
                              (ebytes (Bytes.make 1 '\xff')))
                           (reqn "and"
                              (ebinop IR.Eq
                                 (ebinop IR.BitAnd
                                    (ebytes (Bytes.make 1 '\xff'))
                                    (ebytes (Bytes.make 1 '\x0f')))
                                 (ebytes (Bytes.make 1 '\x0f')))
                              (reqn "or"
                                 (ebinop IR.Eq
                                    (ebinop IR.BitOr
                                       (ebytes (Bytes.make 1 '\xf0'))
                                       (ebytes (Bytes.make 1 '\x0f')))
                                    (ebytes (Bytes.make 1 '\xff')))
                                 (reqn "xor"
                                    (ebinop IR.Eq
                                       (ebinop IR.BitXor
                                          (ebytes (Bytes.make 1 '\xff'))
                                          (ebytes (Bytes.make 1 '\xff')))
                                       (ebytes (Bytes.make 1 '\x00')))
                                    eunit))))))))))
  in
  check_accept ~label:"bytestring operators" prog (bare ());
  (* SerialiseData of (Constr 0 [I 42]) is d8799f182aff. *)
  let sprog =
    o3
      (mini "serialise"
         (elet "s" IR.TBytes
            (IR.EUnop
               ( IR.SerialiseData,
                 IR.ERedeemer (IR.TOpaqueData, fresh_sp ()),
                 fresh_sp () ))
            (reqn "len"
               (ebinop IR.Eq (eunop IR.ByteLength (evar "s")) (eint 6))
               (reqn "b0"
                  (ebinop IR.Eq
                     (ebinop IR.IndexByte (evar "s") (eint 0))
                     (eint 216))
                  (reqn "b1"
                     (ebinop IR.Eq
                        (ebinop IR.IndexByte (evar "s") (eint 1))
                        (eint 121))
                     (reqn "b2"
                        (ebinop IR.Eq
                           (ebinop IR.IndexByte (evar "s") (eint 2))
                           (eint 159))
                        (reqn "b3"
                           (ebinop IR.Eq
                              (ebinop IR.IndexByte (evar "s") (eint 3))
                              (eint 24))
                           (reqn "b4"
                              (ebinop IR.Eq
                                 (ebinop IR.IndexByte (evar "s") (eint 4))
                                 (eint 42))
                              (reqn "b5"
                                 (ebinop IR.Eq
                                    (ebinop IR.IndexByte (evar "s") (eint 5))
                                    (eint 255))
                                 eunit)))))))))
  in
  check_accept ~label:"serialiseData golden" sprog
    (bare ~redeemer:(uC 0 [ uI 42 ]) ())

let test_tmap_unlocks _ =
  let t = IR.TMap { key = IR.TBytes; value = IR.TInt } in
  let m = uM [ (uB (Bytes.of_string "a"), uI 1); (uB (Bytes.of_string "b"), uI 2) ] in
  let sum_prog =
    o3
      (mini "tmap-sum"
         (elet "m" t (IR.ERedeemer (t, fresh_sp ()))
            (elet "sum" IR.TInt
               (fold_int (IR.UserList (evar "m")) (eint 0)
                  (ebinop IR.Add (evar "s") (eproject (evar "x") 1)))
               (reqn "sum" (ebinop IR.Eq (evar "sum") (eint 3)) eunit))))
  in
  check_accept ~label:"TMap bytes-key fold" sum_prog (bare ~redeemer:m ());
  let lookup hit =
    o3
      (mini "tmap-lookup"
         (elet "m" t (IR.ERedeemer (t, fresh_sp ()))
            (ematch
               (IR.EMapLookup
                  (evar "m", ebytes (Bytes.of_string "b"), fresh_sp ()))
               [
                 {
                   arm_tag = 0;
                   binders = [ ("v", IR.TInt) ];
                   arm_body =
                     (if hit then
                        reqn "hit" (ebinop IR.Eq (evar "v") (eint 2)) eunit
                      else ereject IR.TUnit "unexpected hit");
                 };
                 {
                   arm_tag = 1;
                   binders = [];
                   arm_body =
                     (if hit then ereject IR.TUnit "miss" else eunit);
                 };
               ])))
  in
  check_accept ~label:"TMap lookup hit" (lookup true) (bare ~redeemer:m ());
  check_reject ~label:"TMap lookup present key" (lookup false)
    (bare ~redeemer:m ())

let test_tlist_unlocks _ =
  let t = IR.TList IR.TInt in
  let r = bare ~redeemer:(uL [ uI 1; uI 2; uI 3 ]) () in
  let prog =
    o3
      (mini "tlist"
         (elet "xs" t (IR.ERedeemer (t, fresh_sp ()))
            (elet "sum" IR.TInt
               (fold_int (IR.UserList (evar "xs")) (eint 0)
                  (ebinop IR.Add (ebinop IR.Add (evar "s") (evar "x")) (evar "i")))
               (reqn "len"
                  (ebinop IR.Eq (elistlen (evar "xs")) (eint 3))
                  (reqn "mem-hit"
                     (elistmem (eint 2) (evar "xs"))
                     (reqn "mem-miss"
                        (eunop IR.Not (elistmem (eint 9) (evar "xs")))
                        (reqn "sum"
                           (ebinop IR.Eq (evar "sum") (eint 9))
                           eunit)))))))
  in
  check_accept ~label:"TList len/mem/fold" prog r;
  (* Raw Data list: length and encoded-element membership. *)
  let dprog =
    o3
      (mini "datalist"
         (elet "xs" IR.TOpaqueData (IR.ERedeemer (IR.TOpaqueData, fresh_sp ()))
            (reqn "len"
               (ebinop IR.Eq (elistlen (evar "xs")) (eint 2))
               (reqn "mem"
                  (elistmem
                     (IR.EUnop (IR.EncodeData IR.TInt, eint 2, fresh_sp ()))
                     (evar "xs"))
                  eunit))))
  in
  check_accept ~label:"Data list len/mem" dprog
    (bare ~redeemer:(uL [ uI 1; uI 2 ]) ());
  check_reject ~expect:(site "len") ~label:"Data list wrong length"
    (o3
       (mini "datalist-bad"
          (elet "xs" IR.TOpaqueData
             (IR.ERedeemer (IR.TOpaqueData, fresh_sp ()))
             (reqn "len" (ebinop IR.Eq (elistlen (evar "xs")) (eint 5)) eunit))))
    (bare ~redeemer:(uL [ uI 1; uI 2 ]) ())

let suite =
  "cardano_ir_unlocks"
  >::: [
        "dispatch-accept" >:: test_dispatch_accept;
        "dispatch-reject" >:: test_dispatch_reject;
        "dispatch-validate" >:: test_dispatch_validate;
        "txin-fold-sum" >:: test_txin_fold_sum;
        "txref-fold-sum" >:: test_txref_fold_sum;
        "txin-projections" >:: test_txin_projections;
        "txref-projections" >:: test_txref_projections;
        "fee-txid" >:: test_fee_txid;
        "withdraw-helper" >:: test_withdraw_helper;
        "mintqty-helper" >:: test_mintqty_helper;
        "hashes" >:: test_hashes;
        "verify-ed25519" >:: test_verify_ed25519;
        "verify-ecdsa" >:: test_verify_ecdsa;
        "verify-schnorr" >:: test_verify_schnorr;
        "bytestring-ops" >:: test_bytestring_ops;
        "tmap-unlocks" >:: test_tmap_unlocks;
        "tlist-unlocks" >:: test_tlist_unlocks;
      ]

let () = run_test_tt_main suite
