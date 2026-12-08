(** Wave 3c-2 — Wave 3c-1 unlocks through authentic Wirthian Pascal.

    Every cell compiles a PasCard program at -O3 and (labelled) -O1 and
    runs value-level accepts/rejects under pinned pluc, so the claims are
    about what the UPLC does, not about source text. Covers:

    - multi-purpose [case Ctx.ScriptInfo of Spending: ...; Minting: ...]
      dispatch (accepts per arm, fail-closed on unhandled purposes,
      purpose-scoped expressions checked per arm, located refusals for
      else/duplicate/prior-cast/shape errors);
    - TxInInfo / Tx.Inputs / Tx.RefInputs projections (field and builtin
      forms, own-input selection by [Spend.TxOutRef] equality);
    - [Tx.Fee], [Tx.Id] (field and builtin forms);
    - [WithdrawalOf], [MintQty] (present and missing entries);
    - [Cert.Certificate] / [Prop.Proposal] subject args;
    - all five hashes, all three signatures, ByteString ops (slice,
      append, cons, index, length, complement, and/or/xor, SerialiseData
      golden), [TMap] lookup/fold, [TList] length/membership/fold. *)

open OUnit2
open Pas_test_support

let anywhen = interval (bound neginf true) (bound posinf true)

let header name =
  Printf.sprintf
    "program %s;\nuses PlutusV3;\nplutus v3;\nparams Ctx: TScriptContext;\n" name

let cell label src ~accepts ~rejects =
  let p = progs ~filename:(label ^ ".pascard") src in
  List.iteri
    (fun i c -> check_accept ~label:(Printf.sprintf "%s accept#%d" label i) p c)
    accepts;
  List.iteri
    (fun i (expect, c) ->
      check_reject ~expect ~label:(Printf.sprintf "%s reject#%d" label i) p c)
    rejects

let key28 c = Bytes.make 28 c

(* ------------------------------------------------------------------ *)
(* Multi-purpose dispatch.                                             *)
(* ------------------------------------------------------------------ *)

let multi_src =
  header "Multi"
  ^ {|var
  Spend : TSpendingScript;
  Mnt   : TMintingScript;
begin
  case Ctx.ScriptInfo of
    Spending:
      begin
        Spend := Ctx.ScriptInfo as TSpendingScript;
        require(SignedBy(Ctx.TxInfo, Spend.Datum as PaymentKeyHash));
        accept
      end;
    Minting:
      begin
        Mnt := Ctx.ScriptInfo as TMintingScript;
        require(MintsExactlyOne(Ctx.TxInfo));
        accept
      end
  end
end.
|}

let si_minting = uC 0 [ uB policy_b ]

let mint_of entries =
  U.Map
    (List.map
       (fun (pol, toks) ->
         (uB pol, U.Map (List.map (fun (t, q) -> (uB t, uI q)) toks)))
       entries)

let test_dispatch _ =
  let target = key28 'k' in
  let spend_ctx sigs =
    ctx_of ~inputs:[ spent_input ] ~outputs:[] ~range:anywhen ~sigs
      ~redeemer:(uB target)
      ~scriptinfo:(scriptinfo_spending spent_ref (uB target)) ()
  in
  let mint_ctx mint =
    ctx_of ~mint ~inputs:[ spent_input ] ~outputs:[] ~range:anywhen ~sigs:[]
      ~redeemer:(uI 0) ~scriptinfo:si_minting ()
  in
  let one = mint_of [ (policy_b, [ (token_b, 1) ]) ] in
  cell "dispatch" multi_src
    ~accepts:
      [
        spend_ctx [ target ];
        mint_ctx one;
        mint_ctx (mint_of [ (policy_b, [ (token_b, 1) ]); (key28 'z', [ (token_b, 5) ]) ]);
      ]
    ~rejects:
      [
        ( "cir: require failed @dispatch.pascard:13",
          spend_ctx [] );
        ( "cir: require failed @dispatch.pascard:19",
          mint_ctx (mint_of [ (policy_b, [ (token_b, 2) ]) ]) );
        ( "cir: unhandled purpose",
          ctx_of ~inputs:[ spent_input ] ~outputs:[] ~range:anywhen ~sigs:[]
            ~redeemer:(uB target)
            ~scriptinfo:(uC 2 [ uC 0 [ uB target ] ]) () );
        ( "cir: unhandled purpose",
          ctx_of ~inputs:[ spent_input ] ~outputs:[] ~range:anywhen ~sigs:[]
            ~redeemer:(uI 0)
            ~scriptinfo:(uC 4 [ uC 1 [ uC 0 [ uB target ] ] ]) () );
      ]

let dispatch6_src =
  header "Multi6"
  ^ {|begin
  case Ctx.ScriptInfo of
    Spending: accept;
    Minting: accept;
    Rewarding: accept;
    Certifying: accept;
    Voting: accept;
    Proposing: accept
  end
end.
|}

let test_dispatch_six _ =
  let p = progs ~filename:"dispatch6.pascard" dispatch6_src in
  let si tag payload = uC tag [ payload ] in
  let cred = uC 0 [ uB (key28 'r') ] in
  let ctx si =
    ctx_of ~inputs:[ spent_input ] ~outputs:[] ~range:anywhen ~sigs:[]
      ~redeemer:(uI 0) ~scriptinfo:si ()
  in
  List.iter
    (fun (label, si) -> check_accept ~label p (ctx si))
    [
      ("spending", scriptinfo_spending spent_ref (uI 0));
      ("minting", si 0 (uB policy_b));
      ("rewarding", si 2 cred);
      ("certifying", uC 3 [ uI 0; uC 0 [] ]);
      ("voting", si 4 (uC 1 [ cred ]));
      ("proposing", uC 5 [ uI 0; uC 0 [] ]);
    ]

(* ------------------------------------------------------------------ *)
(* TxInInfo / Inputs / RefInputs projections.                          *)
(* ------------------------------------------------------------------ *)

let own_select_src =
  header "OwnSelect"
  ^ {|var
  Spend : TSpendingScript;
  In    : Data;
  Total, Own : Integer;
begin
  Spend := Ctx.ScriptInfo as TSpendingScript;
  Total := 0;
  Own := 0;
  for In in Ctx.TxInfo.Inputs do
    if In.OutRef = Spend.TxOutRef then
    begin
      Own := Own + 1;
      Total := Total + In.Lovelace + InLovelace(In);
      require(InOutRefIdx(In) = 0);
      require(In.OutRefIdx = 0);
      require(InPaysKey(In, OwnScriptHash(Ctx.TxInfo, Spend.TxOutRef)) = false);
      require(InPaysscript(In, OwnScriptHash(Ctx.TxInfo, Spend.TxOutRef)))
    end;
  require(Own = 1);
  require(Total = 200);
  accept
end.
|}

let test_own_select _ =
  let own = txin 0 (txout (addr_script script_h) 100 [] None) in
  let other = txin 3 (txout (addr_pkh (key28 'o')) 7 [] None) in
  let ctx inputs =
    ctx_of ~inputs ~outputs:[] ~range:anywhen ~sigs:[] ~redeemer:(uI 0)
      ~scriptinfo:(scriptinfo_spending spent_ref (uI 0)) ()
  in
  cell "ownselect" own_select_src
    ~accepts:[ ctx [ other; own ]; ctx [ own; other ]; ctx [ own ] ]
    ~rejects:
      [
        ("cir: require failed @ownselect.pascard:23", ctx [ other ]);
        ("cir: require failed @ownselect.pascard:23", ctx []);
      ]

let txin_detail_src =
  header "TxInDetail"
  ^ {|var
  Spend : TSpendingScript;
  In    : Data;
  Seen  : Integer;
  Got   : Integer;
begin
  Spend := Ctx.ScriptInfo as TSpendingScript;
  Seen := 0;
  Got := 0;
  for In in Ctx.TxInfo.Inputs do
  begin
    Seen := Seen + 1;
    Got := InAsset(In, Ctx.Redeemer as Bytes, 'TKN');
    require(In.InlineDatum as Integer = 7);
    require(InInlineDatum(In) as Integer = 7);
    require(In.HasInlineDatum);
    require(InHasInlineDatum(In));
    require(In.PaymentKey = SomeKey(Spend.Datum as PaymentKeyHash));
    require(InPaysKey(In, Spend.Datum as PaymentKeyHash));
    require(In.PaymentKeyHash = Spend.Datum as PaymentKeyHash);
    require(InPaymentKeyHash(In) = Spend.Datum as PaymentKeyHash);
    require(InOutRefTxId(In) = Ctx.TxInfo.TxId);
    require(In.OutRefTxId = Ctx.TxInfo.TxId)
  end;
  require(Seen = 1);
  require(Got = 2);
  accept
end.
|}

let test_txin_detail _ =
  let inp =
    txin 0 (txout (addr_pkh seller_b) 50 [ (policy_b, token_b, 2) ] (Some (uI 7)))
  in
  let ctx inputs =
    ctx_of ~inputs ~outputs:[] ~range:anywhen ~sigs:[] ~redeemer:(uB policy_b)
      ~scriptinfo:(scriptinfo_spending spent_ref (uB seller_b)) ()
  in
  cell "txindetail" txin_detail_src
    ~accepts:[ ctx [ inp ] ]
    ~rejects:
      [
        ("cir: require failed @txindetail.pascard:29", ctx []);
        ( "cir: require failed @txindetail.pascard:30",
          ctx
            [
              txin 0
                (txout (addr_pkh seller_b) 50 [ (policy_b, token_b, 9) ]
                   (Some (uI 7)));
            ] );
      ]

let txref_src =
  header "TxRef"
  ^ {|var
  Spend : TSpendingScript;
  In    : Data;
  Total : Integer;
begin
  Spend := Ctx.ScriptInfo as TSpendingScript;
  Total := 0;
  for In in Ctx.TxInfo.ReferenceInputs do
    Total := Total + In.Lovelace;
  require(Total = 30);
  accept
end.
|}

let test_txref _ =
  let r1 = txin 1 (txout (addr_pkh seller_b) 10 [] None) in
  let r2 = txin 2 (txout (addr_pkh seller_b) 20 [] None) in
  let ctx refinputs =
    ctx_of ~inputs:[ spent_input ] ~refinputs ~outputs:[] ~range:anywhen
      ~sigs:[] ~redeemer:(uI 0)
      ~scriptinfo:(scriptinfo_spending spent_ref (uI 0)) ()
  in
  cell "txref" txref_src
    ~accepts:[ ctx [ r1; r2 ] ]
    ~rejects:
      [
        ("cir: require failed @txref.pascard:14", ctx [ r1 ]);
        ("cir: require failed @txref.pascard:14", ctx []);
      ]

(* ------------------------------------------------------------------ *)
(* Fee and TxId.                                                       *)
(* ------------------------------------------------------------------ *)

let fee_src =
  header "Fee"
  ^ {|var
  Spend : TSpendingScript;
begin
  Spend := Ctx.ScriptInfo as TSpendingScript;
  require(Ctx.TxInfo.Fee = 1);
  require(TxFee(Ctx.TxInfo) = 1);
  require(Ctx.TxInfo.TxId = Ctx.Redeemer as TxId);
  require(Ctx.TxInfo.Id = Ctx.Redeemer as TxId);
  accept
end.
|}

let test_fee_txid _ =
  let ctx redeemer =
    ctx_of ~inputs:[ spent_input ] ~outputs:[] ~range:anywhen ~sigs:[]
      ~redeemer
      ~scriptinfo:(scriptinfo_spending spent_ref (uI 0)) ()
  in
  cell "fee" fee_src
    ~accepts:[ ctx (uB txid_b) ]
    ~rejects:
      [
        ("cir: require failed @fee.pascard:11", ctx (uB (Bytes.make 32 'X')));
      ]

(* ------------------------------------------------------------------ *)
(* WithdrawalOf and MintQty.                                           *)
(* ------------------------------------------------------------------ *)

let withdraw_src =
  header "Withdraw"
  ^ {|var
  Spend : TSpendingScript;
begin
  Spend := Ctx.ScriptInfo as TSpendingScript;
  require(WithdrawalOf(Ctx.TxInfo, Ctx.Redeemer as PaymentKeyHash) = 5);
  accept
end.
|}

let test_withdrawal _ =
  let target = key28 'w' in
  let ctx wdrl =
    ctx_of ~wdrl ~inputs:[ spent_input ] ~outputs:[] ~range:anywhen ~sigs:[]
      ~redeemer:(uB target)
      ~scriptinfo:(scriptinfo_spending spent_ref (uI 0)) ()
  in
  cell "withdraw" withdraw_src
    ~accepts:[ ctx [ (uC 0 [ uB target ], uI 5) ] ]
    ~rejects:
      [
        ("cir: require failed @withdraw.pascard:9", ctx []);
        ("cir: require failed @withdraw.pascard:9", ctx [ (uC 0 [ uB target ], uI 3) ]);
        ("cir: require failed @withdraw.pascard:9", ctx [ (uC 0 [ uB (key28 'x') ], uI 5) ]);
      ]

let mintqty_src =
  header "MintQty"
  ^ {|var
  Spend : TSpendingScript;
begin
  Spend := Ctx.ScriptInfo as TSpendingScript;
  require(MintQty(Ctx.TxInfo, Ctx.Redeemer as Bytes, 'TKN') = 3);
  accept
end.
|}

let test_mintqty _ =
  let ctx mint =
    ctx_of ~mint ~inputs:[ spent_input ] ~outputs:[] ~range:anywhen ~sigs:[]
      ~redeemer:(uB policy_b)
      ~scriptinfo:(scriptinfo_spending spent_ref (uI 0)) ()
  in
  cell "mintqty" mintqty_src
    ~accepts:[ ctx (mint_of [ (policy_b, [ (token_b, 3) ]) ]) ]
    ~rejects:
      [
        ("cir: require failed @mintqty.pascard:9", ctx (mint_of []));
        ("cir: require failed @mintqty.pascard:9",
          ctx (mint_of [ (policy_b, [ (Bytes.of_string "ZZZ", 3) ]) ]));
        ("cir: require failed @mintqty.pascard:9",
          ctx (mint_of [ (policy_b, [ (token_b, 4) ]) ]));
      ]

(* ------------------------------------------------------------------ *)
(* Hashes.                                                             *)
(* ------------------------------------------------------------------ *)

let hashes_src =
  header "Hashes"
  ^ {|var
  Spend : TSpendingScript;
begin
  Spend := Ctx.ScriptInfo as TSpendingScript;
  require(Sha256('abc') = Hex('ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad'));
  require(Sha3_256('abc') = Hex('3a985da74fe225b2045c172d6bd390bd855f086e3e9d525b46bfe24511431532'));
  require(Blake2b_256('abc') = Hex('bddd813c634239723171ef3fee98579b94964e3bb1cb3e427262c8c068d52319'));
  require(Blake2b_224('abc') = Hex('9bd237b02a29e43bdd6738afa5b53ff0eee178d6210b618e4511aec8'));
  require(Keccak_256('abc') = Hex('4e03657aea45a94fc7d47ba826c8d667c0d1e6e33a64a036ec44f58fa12d6c45'));
  accept
end.
|}

let test_hashes _ =
  let ctx =
    ctx_of ~inputs:[ spent_input ] ~outputs:[] ~range:anywhen ~sigs:[]
      ~redeemer:(uI 0) ~scriptinfo:(scriptinfo_spending spent_ref (uI 0)) ()
  in
  cell "hashes" hashes_src ~accepts:[ ctx ] ~rejects:[]

let hashes_bad_src =
  header "HashesBad"
  ^ {|var
  Spend : TSpendingScript;
begin
  Spend := Ctx.ScriptInfo as TSpendingScript;
  require(Sha256('abc') = Hex('ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ae'));
  accept
end.
|}

let test_hashes_bad _ =
  let ctx =
    ctx_of ~inputs:[ spent_input ] ~outputs:[] ~range:anywhen ~sigs:[]
      ~redeemer:(uI 0) ~scriptinfo:(scriptinfo_spending spent_ref (uI 0)) ()
  in
  cell "hashesbad" hashes_bad_src ~accepts:[]
    ~rejects:[ ("cir: require failed @hashesbad.pascard:9", ctx) ]

(* ------------------------------------------------------------------ *)
(* Signatures.                                                         *)
(* ------------------------------------------------------------------ *)

let sigs_src =
  header "Sigs"
  ^ {|var
  Spend : TSpendingScript;
begin
  Spend := Ctx.ScriptInfo as TSpendingScript;
  require(VerifyEd25519(Hex('402e328251f221237f0b738f6acb8492fd70614d61deb1f6f8e020eb5ced7b38'), 'abc', Hex('e582db5abcb31bc0a54aeff12c9c615c8503cbb6bad2d08e9487076fd4c39d78e15aa157a10484d1bf6a9d8d8f6061d0626169da092e30114b6cd89b8f6d010b')));
  require(VerifyEcdsaSecp256k1(Hex('0212ea0bc990a7bbdfeeb99b7314f4d1dc842ee658e660add69229e065d0f796c8'), Sha256('abc'), Hex('4494160407bed3c78ca2c6d77d1dbe6c50a9a996558fd6a3911b3edc5374fae1598df8efdb72e0d0c92cc435464e78612e6467e65722679e8355b3615bf0bf3c')));
  require(VerifySchnorrSecp256k1(Hex('37732f2e11151843fa8d520a9130e111fbf0a4972a3baad858ea75aee0047f8d'), Hex('8b903a5fbb8c71afe3f7ee5bb550828b74a50a01cae940cafd626ea6043abce0'), Hex('7a8d79af8e83f2b1a50418412ddf070afa54e037b8c8d17e501558cc7643cee86546e8163c19e8e189721f7c86ba76736bdb4b1328389ff457acfc374807fe57')));
  accept
end.
|}

let test_sigs _ =
  let ctx =
    ctx_of ~inputs:[ spent_input ] ~outputs:[] ~range:anywhen ~sigs:[]
      ~redeemer:(uI 0) ~scriptinfo:(scriptinfo_spending spent_ref (uI 0)) ()
  in
  cell "sigs" sigs_src ~accepts:[ ctx ] ~rejects:[]

let sigs_bad_src =
  header "SigsBad"
  ^ {|var
  Spend : TSpendingScript;
begin
  Spend := Ctx.ScriptInfo as TSpendingScript;
  require(VerifyEd25519(Hex('402e328251f221237f0b738f6acb8492fd70614d61deb1f6f8e020eb5ced7b38'), 'abc', Hex('e582db5abcb31bc0a54aeff12c9c615c8503cbb6bad2d08e9487076fd4c39d78e15aa157a10484d1bf6a9d8d8f6061d0626169da092e30114b6cd89b8f6d010c')));
  accept
end.
|}

let test_sigs_bad _ =
  let ctx =
    ctx_of ~inputs:[ spent_input ] ~outputs:[] ~range:anywhen ~sigs:[]
      ~redeemer:(uI 0) ~scriptinfo:(scriptinfo_spending spent_ref (uI 0)) ()
  in
  cell "sigsbad" sigs_bad_src ~accepts:[]
    ~rejects:[ ("cir: require failed @sigsbad.pascard:9", ctx) ]

(* ------------------------------------------------------------------ *)
(* ByteString ops and SerialiseData.                                   *)
(* ------------------------------------------------------------------ *)

let bytes_src =
  header "Bytes"
  ^ {|var
  Spend : TSpendingScript;
begin
  Spend := Ctx.ScriptInfo as TSpendingScript;
  require(Slice(1, 2, 'abcdef') = 'bc');
  require(Append('ab', 'cd') = 'abcd');
  require(Cons(65, 'BC') = 'ABC');
  require(ByteAt('ABC', 0) = 65);
  require(Length('abc') = 3);
  require(ComplementBytes(Hex('00')) = Hex('ff'));
  require(BitAnd(Hex('ff'), Hex('0f')) = Hex('0f'));
  require(BitOr(Hex('f0'), Hex('0f')) = Hex('ff'));
  require(BitXor(Hex('ff'), Hex('ff')) = Hex('00'));
  require(Serialise(Ctx.Redeemer as Data) = Hex('d8799f182aff'));
  accept
end.
|}

let test_bytes _ =
  let ctx =
    ctx_of ~inputs:[ spent_input ] ~outputs:[] ~range:anywhen ~sigs:[]
      ~redeemer:(uC 0 [ uI 42 ])
      ~scriptinfo:(scriptinfo_spending spent_ref (uI 0)) ()
  in
  cell "bytes" bytes_src ~accepts:[ ctx ] ~rejects:[]

(* ------------------------------------------------------------------ *)
(* TMap lookup/fold and TList length/membership/fold.                   *)
(* ------------------------------------------------------------------ *)

let coll_src =
  header "Coll"
  ^ {|type
  TBag = record [constr 0]
    Prices : map of Integer to Integer;
    Items  : list of Integer;
  end;
var
  Spend : TSpendingScript;
  Bag   : TBag;
  E     : Data;
  X     : Integer;
  Sum, Cost : Integer;
begin
  Spend := Ctx.ScriptInfo as TSpendingScript;
  Bag := Ctx.Redeemer as TBag;
  Sum := 0;
  for X in Bag.Items do Sum := Sum + X;
  require(Sum = 6);
  require(Length(Bag.Items) = 3);
  require(ListContains(2, Bag.Items));
  require(ListMem(4, Bag.Items) = false);
  Cost := 0;
  for E in Bag.Prices do Cost := Cost + 1;
  require(Cost = 2);
  require(Length(Serialise(Bag.Prices)) > 0);
  case Lookup(Bag.Prices, 2) of
    Some(P): require(P = 20);
    None: reject
  end;
  case Lookup(Bag.Prices, 9) of
    Some(P): reject;
    None: Cost := 2
  end;
  accept
end.
|}

let test_coll _ =
  let items = uL [ uI 1; uI 2; uI 3 ] in
  let prices = uM [ (uI 1, uI 10); (uI 2, uI 20) ] in
  let bag = uC 0 [ prices; items ] in
  let ctx r =
    ctx_of ~inputs:[ spent_input ] ~outputs:[] ~range:anywhen ~sigs:[]
      ~redeemer:r ~scriptinfo:(scriptinfo_spending spent_ref (uI 0)) ()
  in
  cell "coll" coll_src ~accepts:[ ctx bag ]
    ~rejects:
      [
        ( "cir: require failed @coll.pascard:21",
          ctx (uC 0 [ prices; uL [ uI 1; uI 2; uI 4 ] ]) );
        ( "cir: require failed @coll.pascard:30",
          ctx (uC 0 [ uM [ (uI 1, uI 10); (uI 2, uI 99) ]; items ]) );
      ]

(* ------------------------------------------------------------------ *)
(* Certifying / Proposing subject args.                                *)
(* ------------------------------------------------------------------ *)

let cert_src =
  header "CertArg"
  ^ {|var
  Cert : TCertifyingScript;
  C    : Data;
begin
  Cert := Ctx.ScriptInfo as TCertifyingScript;
  C := Cert.Certificate;
  require(C = Ctx.Redeemer);
  accept
end.
|}

let test_certarg _ =
  let cert = uC 0 [] in
  let ctx r =
    ctx_of ~inputs:[] ~outputs:[] ~range:anywhen ~sigs:[] ~redeemer:r
      ~scriptinfo:(uC 3 [ uI 0; cert ]) ()
  in
  cell "certarg" cert_src ~accepts:[ ctx cert ]
    ~rejects:[ ("cir: require failed @certarg.pascard:11", ctx (uC 1 [])) ]

let prop_src =
  header "PropArg"
  ^ {|var
  Prop : TProposingScript;
  P    : Data;
begin
  Prop := Ctx.ScriptInfo as TProposingScript;
  P := Prop.Proposal;
  require(P = Ctx.Redeemer);
  accept
end.
|}

let test_proparg _ =
  let prop = uC 0 [ uI 1 ] in
  let ctx r =
    ctx_of ~inputs:[] ~outputs:[] ~range:anywhen ~sigs:[] ~redeemer:r
      ~scriptinfo:(uC 5 [ uI 0; prop ]) ()
  in
  cell "proparg" prop_src ~accepts:[ ctx prop ]
    ~rejects:[ ("cir: require failed @proparg.pascard:11", ctx (uC 0 [])) ]

(* ------------------------------------------------------------------ *)
(* Dispatch and scope refusals (compile-time, located).                 *)
(* ------------------------------------------------------------------ *)

let assert_refused ~label src ~sub =
  let text = compile_error ~filename:(label ^ ".pascard") src in
  assert_bool
    (label ^ ": expected " ^ sub ^ " in: " ^ text)
    (let n = String.length text and m = String.length sub in
     let rec scan i = i + m <= n && (String.sub text i m = sub || scan (i + 1)) in
     scan 0)

let dispatch_prefix =
  header "Neg" ^ "var\n  Spend : TSpendingScript;\nbegin\n"

let test_neg_else _ =
  assert_refused ~label:"neg-else"
    (dispatch_prefix
    ^ {|  case Ctx.ScriptInfo of
    Spending: accept
  else
    accept
  end
end.
|})
    ~sub:"no else branch"

let test_neg_dup _ =
  assert_refused ~label:"neg-dup"
    (dispatch_prefix
    ^ {|  case Ctx.ScriptInfo of
    Spending: accept;
    Minting: accept;
    Spending: accept
  end
end.
|})
    ~sub:"appears twice"

let test_neg_constr _ =
  assert_refused ~label:"neg-constr"
    (dispatch_prefix
    ^ {|  case Ctx.ScriptInfo of
    constr 1: accept
  end
end.
|})
    ~sub:"purpose names"

let test_neg_prior_cast _ =
  assert_refused ~label:"neg-prior"
    (header "NegPrior"
    ^ {|var
  Spend : TSpendingScript;
begin
  Spend := Ctx.ScriptInfo as TSpendingScript;
  case Ctx.ScriptInfo of
    Spending: accept
  end
end.
|})
    ~sub:"no prior purpose cast"

let test_neg_cert_in_spending _ =
  assert_refused ~label:"neg-cert-spend"
    (header "NegCert"
    ^ {|var
  Spend : TSpendingScript;
  C : Data;
begin
  Spend := Ctx.ScriptInfo as TSpendingScript;
  C := Spend.Certificate;
  accept
end.
|})
    ~sub:"no field"

let test_neg_mint_in_spending _ =
  assert_refused ~label:"neg-mint-spend"
    (header "NegMint"
    ^ {|var
  Spend : TSpendingScript;
begin
  Spend := Ctx.ScriptInfo as TSpendingScript;
  require(MintsExactlyOne(Ctx.TxInfo));
  accept
end.
|})
    ~sub:"MintsExactlyOne"

(* ------------------------------------------------------------------ *)
(* Raw validity range: [Tx.Validity as <Interval record>].              *)
(* ------------------------------------------------------------------ *)

let rawvalidity_src =
  header "RawValidity"
  ^ {|type
  TExt = (
    NegInf [constr 0],
    Finite [constr 1] (T: Integer),
    PosInf [constr 2]
  );
  TBound = record [constr 0]
    Ext: TExt;
    Closed: Boolean;
  end;
  TInterval = record [constr 0]
    Lo: TBound;
    Hi: TBound;
  end;
var
  Spend : TSpendingScript;
  Iv    : TInterval;
  Raw   : Integer;
begin
  Spend := Ctx.ScriptInfo as TSpendingScript;
  Iv := Ctx.TxInfo.Validity as TInterval;
  Raw := -1;
  case Iv.Hi.Ext of
    Finite(T): Raw := T;
    NegInf: Raw := -1;
    PosInf: Raw := -1
  end;
  require(Raw = 1000);
  accept
end.
|}

let test_rawvalidity _ =
  let ctx range =
    ctx_of ~inputs:[ spent_input ] ~outputs:[] ~range ~sigs:[]
      ~redeemer:(uC 0 [])
      ~scriptinfo:(scriptinfo_spending spent_ref (uI 0)) ()
  in
  let lo = bound (finite 0) true in
  let fail = "cir: require failed @rawvalidity.pascard:32" in
  cell "rawvalidity" rawvalidity_src
    ~accepts:
      [
        (* the raw endpoint is read; the closure flag is never consulted *)
        ctx (interval lo (bound (finite 1000) false));
        ctx (interval lo (bound (finite 1000) true));
      ]
    ~rejects:
      [
        (fail, ctx (interval lo (bound (finite 999) false)));
        (fail, ctx (interval lo (bound (finite 1001) true)));
        (fail, ctx (interval lo (bound posinf false)));
        (fail, ctx (interval lo (bound neginf false)));
      ]

let suite =
  "pascard_unlocks"
  >::: [
         "dispatch" >:: test_dispatch;
         "dispatch-six" >:: test_dispatch_six;
         "own-select" >:: test_own_select;
         "txin-detail" >:: test_txin_detail;
         "txref" >:: test_txref;
         "fee-txid" >:: test_fee_txid;
         "withdrawal" >:: test_withdrawal;
         "mintqty" >:: test_mintqty;
         "rawvalidity" >:: test_rawvalidity;
         "hashes" >:: test_hashes;
         "hashes-bad" >:: test_hashes_bad;
         "sigs" >:: test_sigs;
         "sigs-bad" >:: test_sigs_bad;
         "bytes" >:: test_bytes;
         "coll" >:: test_coll;
         "certarg" >:: test_certarg;
         "proparg" >:: test_proparg;
         "neg-else" >:: test_neg_else;
         "neg-dup" >:: test_neg_dup;
         "neg-constr" >:: test_neg_constr;
         "neg-prior" >:: test_neg_prior_cast;
         "neg-cert-spending" >:: test_neg_cert_in_spending;
         "neg-mint-spending" >:: test_neg_mint_in_spending;
       ]

let () = run_test_tt_main suite
