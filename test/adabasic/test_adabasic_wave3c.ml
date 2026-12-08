(** Wave 3c-2 unlocks through the [adabasic] frontend: multi-purpose
    [VALIDATOR .. MULTI] dispatch ([EDispatch]), [TxInInfo] projections over
    [Ctx.Inputs]/[Ctx.RefInputs], [Ctx.Fee]/[Ctx.TxId], [WITHDRAWAL_OF],
    [MINT_QTY], [Ctx.Cert]/[Ctx.Proposal], all five hashes, the three
    signature verifiers, the full ByteString operator set plus
    [SERIALISE_DATA], [TMap] lookup/fold and [TList]/[Data]-list
    [LIST_LEN]/[LIST_MEM]/fold, and the MULTI shape errors. Every program
    compiles at [-O3] and at [-O1] with labels and runs under the pinned
    [pluc]: accepts on both, rejects name the firing check at [-O1]. *)

open OUnit2
open Ab_support

module D = Cabol_backend.Diagnostic

let wrap body =
  "CONTRACT T\nTARGET Cardano.PlutusV3\n" ^ body ^ "\nEND CONTRACT\n"

let range_any = interval (bound neginf true) (bound posinf true)
let ben = Bytes.make 28 'B'
let other = Bytes.make 28 'X'
let ben_hex = String.concat "" (List.init 28 (fun _ -> "42"))
let owner =
  Bytes.of_string
    "\x82\xfd\xbc\x92\x27\xc2\x6b\x0a\xa3\x18\xe0\x46\xcc\xdd\xa1\x32\xb4\xb9\xf8\xd0\xea\x5e\x28\xa8\x78\xb5\x6d\x0b"

let spend ?(inputs = [ spent_input ]) ?(outputs = []) ?(sigs = []) ?(datum = uI 0)
    ?(redeemer = uI 0) ?(refinputs = []) ?(fee = 1) () =
  ctx_of ~inputs ~refinputs ~outputs ~range:range_any ~fee ~sigs ~redeemer
    ~scriptinfo:(scriptinfo_spending spent_ref datum) ()

(* ------------------------------------------------------------------ *)
(* Multi-purpose dispatch.                                             *)
(* ------------------------------------------------------------------ *)

let multi_src =
  wrap
    {|
CONST Owner AS PaymentKeyHash = PaymentKeyHash("82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b")
CONST ThisPolicy AS PolicyId = PolicyId("50505050505050505050505050505050505050505050505050505050")

VALIDATOR Main MULTI CONTEXT Ctx
  SELECT CASE Ctx.Purpose
    CASE SPENDING
      REQUIRE Owner IN Ctx.Signers
      ACCEPT
    CASE MINTING
      DIM Policy AS PolicyId = Ctx.Subject
      REQUIRE Policy = ThisPolicy
      REQUIRE MINT_QTY(ThisPolicy, AssetName("544b4e")) = 1
      ACCEPT
  END SELECT
END VALIDATOR|}

let mint_ctx qty =
  let mint = uM [ (uB policy_b, uM [ (uB token_b, uI qty) ]) ] in
  ctx_of ~mint ~inputs:[] ~outputs:[] ~range:range_any ~sigs:[]
    ~redeemer:(uI 0) ~scriptinfo:(uC 0 [ uB policy_b ]) ()

let rewarding_ctx =
  let cred = uC 0 [ uB ben ] in
  ctx_of ~inputs:[] ~outputs:[] ~range:range_any ~sigs:[] ~redeemer:(uC 0 [ cred ])
    ~scriptinfo:(uC 2 [ cred ]) ()

let test_multi_dispatch _ =
  let p = progs ~filename:"multi.abas" multi_src in
  check_accept ~label:"multi spending signed" p (spend ~sigs:[ owner ] ());
  check_accept ~label:"multi minting qty one" p (mint_ctx 1);
  check_reject ~label:"multi spending unsigned" p (spend ~sigs:[ other ] ());
  check_reject ~label:"multi minting qty two" p (mint_ctx 2);
  check_reject ~label:"multi minting empty" p (mint_ctx 0);
  check_reject ~expect:"cir: unhandled purpose" ~label:"multi rewarding closed"
    p rewarding_ctx

let test_multi_cert_propose _ =
  let src =
    wrap
      {|
TYPE Payload CONSTR 0
  Who AS Credential
END TYPE

TYPE RegStaking CONSTR 0
  Cred AS Credential
  Deposit AS Data
END TYPE

VALIDATOR Main MULTI CONTEXT Ctx
  SELECT CASE Ctx.Purpose
    CASE SPENDING
      REQUIRE Ctx.TxId = Ctx.TxId
      ACCEPT
    CASE CERTIFYING
      DIM Pay AS Payload = Ctx.Redeemer
      DIM Reg AS RegStaking = Ctx.Cert
      REQUIRE Reg.Cred = Pay.Who
      ACCEPT
    CASE PROPOSING
      DIM Idx AS Integer = Ctx.Subject
      REQUIRE Idx = 0
      DIM Got AS Data = Ctx.Proposal
      DIM Want AS Data = Ctx.Redeemer
      REQUIRE Got = Want
      ACCEPT
  END SELECT
END VALIDATOR|}
  in
  let p = progs ~filename:"multicp.abas" src in
  let cred = uC 0 [ uB ben ] in
  let cert = uC 0 [ cred; nothing ] in
  let cert_ctx ok =
    let got = if ok then cert else uC 0 [ uC 0 [ uB other ]; nothing ] in
    ctx_of ~certs:[ got ] ~inputs:[] ~outputs:[] ~range:range_any ~sigs:[]
      ~redeemer:(uC 0 [ cred ])
      ~scriptinfo:(uC 3 [ uI 0; got ]) ()
  in
  let prop = uC 0 [ uI 7; cred; uC 6 [] ] in
  let prop_ctx ok_idx =
    let idx = if ok_idx then 0 else 3 in
    ctx_of ~props:[ prop ] ~inputs:[] ~outputs:[] ~range:range_any ~sigs:[]
      ~redeemer:prop
      ~scriptinfo:(uC 5 [ uI idx; prop ]) ()
  in
  check_accept ~label:"multicp spending" p (spend ());
  check_accept ~label:"multicp certifying" p (cert_ctx true);
  check_reject ~label:"multicp certifying wrong cert" p (cert_ctx false);
  check_accept ~label:"multicp proposing" p (prop_ctx true);
  check_reject ~label:"multicp proposing wrong index" p (prop_ctx false);
  check_reject ~expect:"cir: unhandled purpose" ~label:"multicp voting closed" p
    (ctx_of ~inputs:[] ~outputs:[] ~range:range_any ~sigs:[] ~redeemer:(uI 0)
       ~scriptinfo:(uC 4 [ uC 0 [ cred ] ]) ())

(* ------------------------------------------------------------------ *)
(* TxInInfo projections over Inputs and RefInputs.                      *)
(* ------------------------------------------------------------------ *)

let txin_src =
  wrap
    (Printf.sprintf
       {|
VALIDATOR Main SPENDING CONTEXT Ctx
  DIM Total AS Integer = 0
  DIM Count AS Integer = 0
  FOR EACH I AT Pos IN Ctx.Inputs
    Total = Total + IN_LOVELACE(I)
    Count = Count + 1
    IF Pos = 0 THEN
      REQUIRE IN_INDEX(I) = 3
      REQUIRE IN_TXID(I) = Ctx.TxId
      REQUIRE OUTREF_IDX(I) = IN_INDEX(I)
      REQUIRE OUTREF_TXID(I) = IN_TXID(I)
      REQUIRE OUTREF(I) = IN_REF(I)
      REQUIRE IN_PAYS_PKH(I, PaymentKeyHash("%s"))
      REQUIRE IN_ASSET(I, PolicyId("50505050505050505050505050505050505050505050505050505050"), AssetName("544b4e")) = 1
    END IF
  NEXT I
  REQUIRE Total = 9000 AND Count = 2
  ACCEPT
END VALIDATOR|} ben_hex)

let in0 =
  txin 3 (txout (addr_pkh ben) 5000 [ (policy_b, token_b, 1) ] None)

let in1 = txin 9 (txout (addr_pkh other) 4000 [] None)

let test_txin_projections _ =
  let p = progs ~filename:"txin.abas" txin_src in
  let go inputs = spend ~inputs () in
  check_accept ~label:"txin both" p (go [ in0; in1 ]);
  check_reject ~label:"txin lovelace short" p (go [ in0 ]);
  check_reject ~label:"txin wrong index" p
    (go [ txin 4 (txout (addr_pkh ben) 5000 [ (policy_b, token_b, 1) ] None); in1 ]);
  check_reject ~label:"txin wrong payer" p
    (go
       [ txin 3 (txout (addr_pkh other) 5000 [ (policy_b, token_b, 1) ] None); in1 ]);
  check_reject ~label:"txin asset missing" p
    (go [ txin 3 (txout (addr_pkh ben) 5000 [] None); in1 ])

let txref_src =
  wrap
    {|
VALIDATOR Main SPENDING CONTEXT Ctx
  DIM Hit AS Integer = 0
  DIM Seen AS Integer = 0
  FOR EACH R IN Ctx.RefInputs
    Seen = Seen + 1
    IF IN_AT_SCRIPT(R, ScriptHash("48484848484848484848484848484848484848484848484848484848")) THEN
      Hit = Hit + 1
    END IF
  NEXT R
  REQUIRE Seen = 2 AND Hit = 1
  ACCEPT
END VALIDATOR|}

let test_txref_projections _ =
  let p = progs ~filename:"txref.abas" txref_src in
  let script_h = Bytes.make 28 'H' in
  let r_script = txin 0 (txout (addr_script script_h) 0 [] None) in
  let r_key = txin 1 (txout (addr_pkh ben) 0 [] None) in
  let go refs = spend ~refinputs:refs () in
  check_accept ~label:"txref one script" p (go [ r_script; r_key ]);
  check_reject ~label:"txref no script" p (go [ r_key ]);
  check_reject ~label:"txref two scripts" p (go [ r_script; r_script ])

let indatum_src =
  wrap
    {|
TYPE Point CONSTR 0
  X AS Integer
  Y AS Integer
END TYPE

VALIDATOR Main SPENDING CONTEXT Ctx
  DIM N AS Integer = 0
  DIM Sum AS Integer = 0
  FOR EACH I IN Ctx.Inputs
    IF IN_HAS_INLINE_DATUM(I) THEN
      DIM P AS Point = IN_INLINE_DATUM(I, Point)
      REQUIRE P.X + P.Y = 7
      N = N + 1
      DIM O AS TxOut = IN_OUTPUT(I)
      Sum = Sum + O.Lovelace
    END IF
  NEXT I
  REQUIRE N = 1 AND Sum = 250
  ACCEPT
END VALIDATOR|}

let test_indatum_projections _ =
  let p = progs ~filename:"indatum.abas" indatum_src in
  let pt = uC 0 [ uI 3; uI 4 ] in
  let with_datum =
    txin 0 (txout (addr_pkh ben) 250 [] (Some pt))
  in
  let no_datum = txin 1 (txout (addr_pkh ben) 100 [] None) in
  check_accept ~label:"indatum one inline" p (spend ~inputs:[ with_datum ] ());
  check_accept ~label:"indatum mixed" p
    (spend ~inputs:[ no_datum; with_datum ] ());
  check_reject ~label:"indatum none" p (spend ~inputs:[ no_datum ] ());
  check_reject ~label:"indatum wrong sum" p
    (spend ~inputs:[ txin 0 (txout (addr_pkh ben) 250 [] (Some (uC 0 [ uI 1; uI 1 ]))) ] ())

(* ------------------------------------------------------------------ *)
(* Fee, TxId, withdrawals, mint quantities.                             *)
(* ------------------------------------------------------------------ *)

let fee_src =
  wrap
    {|
VALIDATOR Main SPENDING CONTEXT Ctx
  REQUIRE Ctx.Fee = 42
  REQUIRE Ctx.TxId = TxId("5454545454545454545454545454545454545454545454545454545454545454")
  ACCEPT
END VALIDATOR|}

let test_fee_txid _ =
  let p = progs ~filename:"fee.abas" fee_src in
  check_accept ~label:"fee exact" p (spend ~fee:42 ());
  check_reject ~label:"fee differs" p (spend ~fee:43 ());
  check_reject ~label:"fee zero" p (spend ~fee:0 ())

let withdraw_src =
  wrap
    {|
VALIDATOR Main REWARDING CONTEXT Ctx
  DIM C AS Credential = Ctx.Redeemer
  REQUIRE WITHDRAWAL_OF(C) = 5
  ACCEPT
END VALIDATOR|}

let test_withdrawal _ =
  let p = progs ~filename:"withdraw.abas" withdraw_src in
  let cred = uC 0 [ uB ben ] in
  let go r c w =
    ctx_of ~wdrl:[ (c, uI w) ] ~inputs:[] ~outputs:[] ~range:range_any ~sigs:[]
      ~redeemer:r
      ~scriptinfo:(uC 2 [ r ]) ()
  in
  check_accept ~label:"withdraw present" p (go cred cred 5);
  check_reject ~label:"withdraw short" p (go cred cred 4);
  check_reject ~label:"withdraw missing is zero" p
    (go (uC 0 [ uB other ]) cred 5)

let mintqty_src =
  wrap
    {|
VALIDATOR Main MINTING CONTEXT Ctx
  REQUIRE MINT_QTY(PolicyId("50505050505050505050505050505050505050505050505050505050"), AssetName("544b4e")) = 3
  ACCEPT
END VALIDATOR|}

let test_mintqty _ =
  let p = progs ~filename:"mintqty.abas" mintqty_src in
  let mint q = uM [ (uB policy_b, uM [ (uB token_b, uI q) ]) ] in
  let go m =
    ctx_of ~mint:m ~inputs:[] ~outputs:[] ~range:range_any ~sigs:[]
      ~redeemer:(uI 0) ~scriptinfo:(uC 0 [ uB policy_b ]) ()
  in
  check_accept ~label:"mintqty three" p (go (mint 3));
  check_reject ~label:"mintqty two" p (go (mint 2));
  check_reject ~label:"mintqty absent is zero" p (go (uM []))

(* ------------------------------------------------------------------ *)
(* Certifying / Proposing argument projections.                         *)
(* ------------------------------------------------------------------ *)

let cert_src =
  wrap
    {|
TYPE Payload CONSTR 0
  Who AS Credential
END TYPE

TYPE RegStaking CONSTR 0
  Cred AS Credential
  Deposit AS Data
END TYPE

VALIDATOR Main CERTIFYING CONTEXT Ctx
  DIM Idx AS Integer = Ctx.Subject
  REQUIRE Idx = 0
  DIM Pay AS Payload = Ctx.Redeemer
  DIM Reg AS RegStaking = Ctx.Cert
  REQUIRE Reg.Cred = Pay.Who
  ACCEPT
END VALIDATOR|}

let test_certifying_arg _ =
  let p = progs ~filename:"sicert.abas" cert_src in
  let cred = uC 0 [ uB ben ] in
  let go idx cert =
    ctx_of ~certs:[ cert ] ~inputs:[] ~outputs:[] ~range:range_any ~sigs:[]
      ~redeemer:(uC 0 [ cred ])
      ~scriptinfo:(uC 3 [ uI idx; cert ]) ()
  in
  check_accept ~label:"sicert match" p (go 0 (uC 0 [ cred; nothing ]));
  check_reject ~label:"sicert mismatch" p
    (go 0 (uC 0 [ uC 0 [ uB other ]; nothing ]));
  check_reject ~label:"sicert wrong index" p
    (go 2 (uC 0 [ cred; nothing ]))

let prop_src =
  wrap
    {|
VALIDATOR Main PROPOSING CONTEXT Ctx
  DIM Idx AS Integer = Ctx.Subject
  REQUIRE Idx = 0
  DIM Got AS Data = Ctx.Proposal
  DIM Want AS Data = Ctx.Redeemer
  REQUIRE Got = Want
  ACCEPT
END VALIDATOR|}

let test_proposing_arg _ =
  let p = progs ~filename:"siproposal.abas" prop_src in
  let prop = uC 0 [ uI 7; uC 0 [ uB ben ]; uC 6 [] ] in
  let go idx =
    ctx_of ~props:[ prop ] ~inputs:[] ~outputs:[] ~range:range_any ~sigs:[]
      ~redeemer:prop
      ~scriptinfo:(uC 5 [ uI idx; prop ]) ()
  in
  check_accept ~label:"siproposal index zero" p (go 0);
  check_reject ~label:"siproposal index one" p (go 1)

(* ------------------------------------------------------------------ *)
(* Crypto: five hashes and three signature verifiers.                   *)
(* ------------------------------------------------------------------ *)

let hash_src =
  wrap
    {|
VALIDATOR Main SPENDING CONTEXT Ctx
  DIM M AS ByteString = TextBytes("abc")
  REQUIRE SHA2_256(M) = ByteString("ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad")
  REQUIRE SHA3_256(M) = ByteString("3a985da74fe225b2045c172d6bd390bd855f086e3e9d525b46bfe24511431532")
  REQUIRE BLAKE2B_256(M) = ByteString("bddd813c634239723171ef3fee98579b94964e3bb1cb3e427262c8c068d52319")
  REQUIRE BLAKE2B_224(M) = ByteString("9bd237b02a29e43bdd6738afa5b53ff0eee178d6210b618e4511aec8")
  REQUIRE KECCAK_256(M) = ByteString("4e03657aea45a94fc7d47ba826c8d667c0d1e6e33a64a036ec44f58fa12d6c45")
  ACCEPT
END VALIDATOR|}

let test_hashes _ =
  let p = progs ~filename:"hashes.abas" hash_src in
  check_accept ~label:"hashes abc" p (spend ());
  let bad =
    wrap
      {|
VALIDATOR Main SPENDING CONTEXT Ctx
  DIM M AS ByteString = TextBytes("abc")
  REQUIRE SHA2_256(M) = ByteString("ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ae")
  ACCEPT
END VALIDATOR|}
  in
  let q = progs ~filename:"hashbad.abas" bad in
  check_reject ~label:"hash tampered" q (spend ())

let verify_src =
  wrap
    {|
VALIDATOR Main SPENDING CONTEXT Ctx
  DIM Msg AS ByteString = TextBytes("abc")
  REQUIRE VERIFY_ED25519(ByteString("402e328251f221237f0b738f6acb8492fd70614d61deb1f6f8e020eb5ced7b38"), Msg, ByteString("e582db5abcb31bc0a54aeff12c9c615c8503cbb6bad2d08e9487076fd4c39d78e15aa157a10484d1bf6a9d8d8f6061d0626169da092e30114b6cd89b8f6d010b"))
  REQUIRE VERIFY_ECDSA_SECP256K1(ByteString("0212ea0bc990a7bbdfeeb99b7314f4d1dc842ee658e660add69229e065d0f796c8"), ByteString("ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad"), ByteString("4494160407bed3c78ca2c6d77d1dbe6c50a9a996558fd6a3911b3edc5374fae1598df8efdb72e0d0c92cc435464e78612e6467e65722679e8355b3615bf0bf3c"))
  REQUIRE VERIFY_SCHNORR_SECP256K1(ByteString("37732f2e11151843fa8d520a9130e111fbf0a4972a3baad858ea75aee0047f8d"), ByteString("8b903a5fbb8c71afe3f7ee5bb550828b74a50a01cae940cafd626ea6043abce0"), ByteString("7a8d79af8e83f2b1a50418412ddf070afa54e037b8c8d17e501558cc7643cee86546e8163c19e8e189721f7c86ba76736bdb4b1328389ff457acfc374807fe57"))
  ACCEPT
END VALIDATOR|}

let test_verify _ =
  let p = progs ~filename:"verify.abas" verify_src in
  check_accept ~label:"verify all three" p (spend ());
  let bad_src =
    wrap
      {|
VALIDATOR Main SPENDING CONTEXT Ctx
  REQUIRE VERIFY_ED25519(ByteString("402e328251f221237f0b738f6acb8492fd70614d61deb1f6f8e020eb5ced7b38"), TextBytes("abc"), ByteString("e582db5abcb31bc0a54aeff12c9c615c8503cbb6bad2d08e9487076fd4c39d78e15aa157a10484d1bf6a9d8d8f6061d0626169da092e30114b6cd89b8f6d010c"))
  ACCEPT
END VALIDATOR|}
  in
  let q = progs ~filename:"verifybad.abas" bad_src in
  check_reject ~label:"verify tampered sig" q (spend ())

(* ------------------------------------------------------------------ *)
(* ByteString operators and SERIALISE_DATA.                             *)
(* ------------------------------------------------------------------ *)

let bytes_src =
  wrap
    {|
TYPE W CONSTR 0
  F AS Integer
END TYPE

VALIDATOR Main SPENDING CONTEXT Ctx
  REQUIRE SLICE(TextBytes("abcdef"), 1, 2) = TextBytes("bc")
  REQUIRE SLICE_BYTES(TextBytes("abcdef"), 1, 2) = TextBytes("bc")
  REQUIRE TextBytes("ab") & TextBytes("cd") = TextBytes("abcd")
  REQUIRE APPEND_BYTES(TextBytes("ab"), TextBytes("cd")) = TextBytes("abcd")
  REQUIRE CONS_BYTE(65, TextBytes("BC")) = TextBytes("ABC")
  REQUIRE INDEX_BYTE(TextBytes("ABC"), 0) = 65
  REQUIRE LENGTH(TextBytes("abc")) = 3
  REQUIRE BYTE_LEN(TextBytes("abc")) = 3
  REQUIRE COMPLEMENT(TextBytes("abc")) = COMPLEMENT_BYTES(TextBytes("abc"))
  REQUIRE COMPLEMENT_BYTES(ByteString("00")) = ByteString("ff")
  REQUIRE BIT_AND(ByteString("ff"), ByteString("0f")) = ByteString("0f")
  REQUIRE BIT_OR(ByteString("f0"), ByteString("0f")) = ByteString("ff")
  REQUIRE BIT_XOR(ByteString("ff"), ByteString("ff")) = ByteString("00")
  DIM WW AS W = Ctx.Redeemer
  DIM S AS ByteString = SERIALISE_DATA(WW)
  REQUIRE S = ByteString("d8799f182aff")
  REQUIRE INDEX_BYTE(S, 0) = 216
  REQUIRE INDEX_BYTE(S, 1) = 121
  REQUIRE INDEX_BYTE(S, 2) = 159
  REQUIRE INDEX_BYTE(S, 3) = 24
  REQUIRE INDEX_BYTE(S, 4) = 42
  REQUIRE INDEX_BYTE(S, 5) = 255
  REQUIRE BYTE_LEN(S) = 6
  ACCEPT
END VALIDATOR|}

let test_bytestring _ =
  let p = progs ~filename:"bytes.abas" bytes_src in
  let go r = spend ~redeemer:r () in
  check_accept ~label:"bytes all ops" p (go (uC 0 [ uI 42 ]));
  check_reject ~label:"bytes wrong constr" p (go (uC 1 [ uI 42 ]));
  check_reject ~label:"bytes wrong field" p (go (uC 0 [ uI 43 ]))

(* ------------------------------------------------------------------ *)
(* TMap lookup/fold, TList and Data-list length/membership.              *)
(* ------------------------------------------------------------------ *)

let tmap_src =
  wrap
    {|
VALIDATOR Main SPENDING CONTEXT Ctx
  DIM M AS MAP OF ByteString TO Integer = Ctx.Redeemer
  SELECT CASE LOOKUP(M, TextBytes("k1"))
    CASE Some(V)
      REQUIRE V = 10
    CASE None
      REJECT "missing k1"
  END SELECT
  SELECT CASE LOOKUP(M, TextBytes("zz"))
    CASE Some(V)
      REJECT "unexpected zz"
    CASE None
      REQUIRE TRUE
  END SELECT
  DIM Total AS Integer = 0
  DIM N AS Integer = 0
  FOR EACH E IN M
    Total = Total + E.Value
    N = N + 1
  NEXT E
  REQUIRE Total = 30 AND N = 2
  ACCEPT
END VALIDATOR|}

let test_tmap _ =
  let p = progs ~filename:"tmap.abas" tmap_src in
  let m = uM [ (uB (Bytes.of_string "k1"), uI 10); (uB (Bytes.of_string "k2"), uI 20) ] in
  let go r = spend ~redeemer:r () in
  check_accept ~label:"tmap hit miss fold" p (go m);
  check_reject ~label:"tmap wrong value" p
    (go (uM [ (uB (Bytes.of_string "k1"), uI 11); (uB (Bytes.of_string "k2"), uI 20) ]));
  check_reject ~label:"tmap missing key" p
    (go (uM [ (uB (Bytes.of_string "k2"), uI 30) ]));
  check_reject ~label:"tmap fold short" p
    (go (uM [ (uB (Bytes.of_string "k1"), uI 10) ]))

let tlist_src =
  wrap
    {|
VALIDATOR Main SPENDING CONTEXT Ctx
  DIM L AS LIST OF Integer = Ctx.Redeemer
  REQUIRE LIST_LEN(L) = 3
  REQUIRE LIST_MEM(2, L)
  REQUIRE NOT (LIST_MEM(9, L))
  REQUIRE 1 IN L
  REQUIRE NOT (9 IN L)
  DIM Total AS Integer = 0
  FOR EACH X IN L
    Total = Total + X
  NEXT X
  REQUIRE Total = 6
  DIM Raw AS Data = Ctx.Datum
  REQUIRE LIST_LEN(Raw) = 2
  REQUIRE LIST_MEM(7, Raw)
  ACCEPT
END VALIDATOR|}

let test_tlist _ =
  let p = progs ~filename:"tlist.abas" tlist_src in
  let go r d = spend ~redeemer:r ~datum:d () in
  let raw = uL [ uI 7; uI 8 ] in
  check_accept ~label:"tlist len mem fold raw" p
    (go (uL [ uI 1; uI 2; uI 3 ]) raw);
  check_reject ~label:"tlist len short" p (go (uL [ uI 1; uI 2 ]) raw);
  check_reject ~label:"tlist mem missing" p (go (uL [ uI 1; uI 9; uI 3 ]) raw);
  check_reject ~label:"tlist raw len" p
    (go (uL [ uI 1; uI 2; uI 3 ]) (uL [ uI 7 ]));
  check_reject ~label:"tlist raw mem" p
    (go (uL [ uI 1; uI 2; uI 3 ]) (uL [ uI 8; uI 9 ]))

(* ------------------------------------------------------------------ *)
(* TxOut credential projections.                                        *)
(* ------------------------------------------------------------------ *)

let outcred_src =
  wrap
    (Printf.sprintf
       {|
VALIDATOR Main SPENDING CONTEXT Ctx
  DIM Total AS Integer = 0
  FOR EACH O IN Ctx.Outputs
    Total = Total + O.Lovelace
    IF O.Lovelace > 0 THEN
      REQUIRE OUTPUT_PAYMENT_PKH(O) = PaymentKeyHash("%s")
    ELSE
      REQUIRE OUTPUT_SCRIPT_HASH(O) = ScriptHash("48484848484848484848484848484848484848484848484848484848")
    END IF
  NEXT O
  REQUIRE Total = 100
  ACCEPT
END VALIDATOR|} ben_hex)

let test_output_credentials _ =
  let p = progs ~filename:"outcred.abas" outcred_src in
  let script_h = Bytes.make 28 'H' in
  let key_out = txout (addr_pkh ben) 100 [] None in
  let script_out = txout (addr_script script_h) 0 [] None in
  let script_funded = txout (addr_script script_h) 100 [] None in
  check_accept ~label:"outcred key+script" p
    (spend ~outputs:[ key_out; script_out ] ());
  check_reject ~label:"outcred wrong pkh" p
    (spend ~outputs:[ txout (addr_pkh other) 100 [] None; script_out ] ());
  check_reject ~label:"outcred script as key fails closed" p
    (spend ~outputs:[ script_funded ] ())

(* ------------------------------------------------------------------ *)
(* MULTI and Wave 3c-2 shape errors; Wave 0 guardrails stay refused.     *)
(* ------------------------------------------------------------------ *)

let located ~code ?line source =
  let d = expect_error ~code ~filename:"g.abas" source in
  match (line, d.D.primary) with
  | Some l, Some p ->
      assert_equal ~msg:(code ^ " line") ~printer:string_of_int l p.D.line_start
  | _ -> ()

let test_multi_errors _ =
  located ~code:"ABAS-E2415"
    (wrap "VALIDATOR M MULTI CONTEXT Ctx\n  REQUIRE TRUE\n  ACCEPT\nEND VALIDATOR");
  located ~code:"ABAS-E2415"
    (wrap
       "VALIDATOR M MULTI CONTEXT Ctx\n  SELECT CASE Ctx.Datum\n    CASE SPENDING\n      ACCEPT\n  END SELECT\nEND VALIDATOR");
  located ~code:"ABAS-E2415"
    (wrap
       "VALIDATOR M MULTI CONTEXT Ctx\n  SELECT CASE Ctx.Purpose\n    CASE SPENDING\n      ACCEPT\n    CASE ELSE\n      REJECT\n  END SELECT\nEND VALIDATOR");
  located ~code:"ABAS-E2417"
    (wrap
       "VALIDATOR M MULTI CONTEXT Ctx\n  SELECT CASE Ctx.Purpose\n    CASE SPENDING\n      ACCEPT\n    CASE SPENDING\n      ACCEPT\n  END SELECT\nEND VALIDATOR");
  located ~code:"ABAS-E2315"
    (wrap
       "VALIDATOR M MULTI CONTEXT Ctx\n  SELECT CASE Ctx.Purpose\n    CASE FREEING\n      ACCEPT\n  END SELECT\nEND VALIDATOR");
  located ~code:"ABAS-E2415"
    (wrap
       "VALIDATOR M MULTI CONTEXT Ctx\n  SELECT CASE Ctx.Purpose\n  END SELECT\nEND VALIDATOR");
  located ~code:"ABAS-E2106"
    (wrap "VALIDATOR M MULTI SPENDING CONTEXT Ctx\n  ACCEPT\nEND VALIDATOR");
  located ~code:"ABAS-E2313"
    (wrap
       "VALIDATOR M MINTING CONTEXT Ctx\n  DIM D AS Integer = Ctx.Datum\n  ACCEPT\nEND VALIDATOR");
  located ~code:"ABAS-E2313"
    (wrap
       "VALIDATOR M SPENDING CONTEXT Ctx\n  DIM C AS Data = Ctx.Cert\n  ACCEPT\nEND VALIDATOR");
  located ~code:"ABAS-E2313"
    (wrap
       "VALIDATOR M MINTING CONTEXT Ctx\n  DIM P AS Data = Ctx.Proposal\n  ACCEPT\nEND VALIDATOR");
  located ~code:"ABAS-E2319"
    (wrap
       "VALIDATOR M SPENDING CONTEXT Ctx\n  DIM N AS Integer = 0\n  FOR EACH O IN Ctx.Outputs\n    N = N + IN_LOVELACE(O)\n  NEXT O\n  REQUIRE N = 0\n  ACCEPT\nEND VALIDATOR");
  located ~code:"ABAS-E2311"
    (wrap
       "VALIDATOR M SPENDING CONTEXT Ctx\n  REQUIRE Ctx.Nonsense = 1\n  ACCEPT\nEND VALIDATOR")

let test_wave0_guardrails_stay _ =
  located ~code:"ABAS-E2301"
    (wrap "VALIDATOR M SPENDING CONTEXT Ctx\n  FOR EACH O IN Ctx.Outputs\n  NEXT O\n  REQUIRE TRUE\n  FROM O IN Ctx.Outputs\n  ACCEPT\nEND VALIDATOR");
  located ~code:"ABAS-E2302"
    (wrap "VALIDATOR M SPENDING CONTEXT Ctx\n  GOTO Done\n  ACCEPT\nEND VALIDATOR");
  located ~code:"ABAS-E2303"
    (wrap
       "VALIDATOR M SPENDING CONTEXT Ctx\n  DIM X AS Integer = 1\n  SELECT X FROM Ctx.Outputs\n  ACCEPT\nEND VALIDATOR");
  located ~code:"ABAS-E2308"
    (wrap "VALIDATOR M SPENDING CONTEXT Ctx\n  DIM V AS Variant = 1\n  ACCEPT\nEND VALIDATOR")

let suite =
  "adabasic_wave3c"
  >::: [
        "multi-dispatch" >:: test_multi_dispatch;
        "multi-cert-propose" >:: test_multi_cert_propose;
        "txin-projections" >:: test_txin_projections;
        "txref-projections" >:: test_txref_projections;
        "indatum-projections" >:: test_indatum_projections;
        "fee-txid" >:: test_fee_txid;
        "withdrawal" >:: test_withdrawal;
        "mintqty" >:: test_mintqty;
        "certifying-arg" >:: test_certifying_arg;
        "proposing-arg" >:: test_proposing_arg;
        "hashes" >:: test_hashes;
        "verify" >:: test_verify;
        "bytestring" >:: test_bytestring;
        "tmap" >:: test_tmap;
        "tlist" >:: test_tlist;
        "output-credentials" >:: test_output_credentials;
        "multi-errors" >:: test_multi_errors;
        "wave0-guardrails-stay" >:: test_wave0_guardrails_stay;
      ]

let () = run_test_tt_main suite
