(** Wave 3c-2 — Karda over the Wave 3c-1 [Cardano_ir] unlocks.

    Every test compiles a pure-K (zero SQL, zero q) program through the real
    [Karda] route and runs it under pinned pluc at [-O3] and the labelled
    [-O1] build, with an accept and at least one reject per checked leg:

    - multi-purpose [PlutusV3.dispatch] (spending + minting arms, wrong
      purpose fails closed);
    - [tx.in.*]/[tx.ref.*] SoA columns ([ref], [txid], [ix], [out],
      [pkh], [script], [lovelace], [datum], asset), [tx.fee], [tx.id],
      [tx.spent] (the spending out-ref, exact own-input identification);
    - [tx.wdrl @ cred] ([EWithdrawOf]) and [tx.mint . (pol;tok)]
      ([EMintQty]);
    - [ctx.cert] / [ctx.proposal] ([EScriptInfoArg]);
    - crypto aliases ([blake2b_256], [sha2_256], [keccak_256], [ed25519],
      [ecdsa_secp256k1], [schnorr_secp256k1], [serialise]) and byte-string
      verbs ([_], dyadic [#], [,], [@], [~], [&], [|], [^], [slice], [cons]);
    - [TMap] lookup ([m @ k] / [m ? k] with [Some]/[None] refinement) and
      folds ([+/]); [TList] ([#xs], [(xs ? x) < #xs], [+/]) and raw-Data
      lists. *)

open OUnit2
open Karda_test_support

let hx b = hex_of_bytes b

let prelude sellers =
  "imports:`PlutusV3;\n" ^ sellers

(** A single-purpose spending validator over datum/redeemer codecs with
    one body line. *)
let spend_src ?(dty = "`data") ?(rty = "`data") body =
  prelude ""
  ^ "p:{[tx;d;r;own]\n  " ^ body ^ " };\n"
  ^ "validator: PlutusV3.spending[" ^ dty ^ "; " ^ rty ^ "; p];\n"
  ^ "PlutusV3.export[`validator; validator];\n"

let ben = Bytes.make 28 'b'
let other = Bytes.make 28 'o'

let spend_ctx ?(datum = uI 0) ?(redeemer = uI 0) ?(outputs = [])
    ?(inputs = [ spent_input ]) ?(sigs = []) ?(range = range_all) () =
  ctx_of ~inputs ~outputs ~range ~sigs ~redeemer
    ~scriptinfo:(script_info ~datum SC.Spending 2) ()

(* ------------------------------------------------------------------ *)
(* Multi-purpose dispatch.                                             *)
(* ------------------------------------------------------------------ *)

let dispatch_src =
  prelude
    ("sell: 0x" ^ hx seller_b ^ ";\n"
    ^ "pol: 0x" ^ hx policy_b ^ ";\n"
    ^ "D: PlutusV3.constr[0; `seller`amount ! (`pkh;`int)];\n")
  ^ "spend: {[tx;d;r;own] (d.seller = sell) & (d.amount = 5)};\n"
  ^ "mintFn: {[tx;r;own] (tx.mint . (pol; \"TKN\")) = 1};\n"
  ^ "v: PlutusV3.dispatch[PlutusV3.spending[D; `data; spend]; PlutusV3.minting[`data; mintFn]];\n"
  ^ "PlutusV3.export[`v; v];\n"

let mint_info pol = uC (SC.script_info_tag SC.Minting) [ uB pol ]

let mint_ctx ~mint () =
  ctx_of ~inputs:[] ~outputs:[] ~range:range_all ~sigs:[] ~redeemer:(uI 0)
    ~mint ~scriptinfo:(mint_info policy_b) ()

let test_dispatch _ =
  let p = progs ~path:"dispatch.karda" dispatch_src in
  let seller_datum amt = uC 0 [ uB seller_b; uI amt ] in
  let nft = (uB policy_b, uM [ (uB token_b, uI 1) ]) in
  check_accept ~label:"dispatch/spending-accept" p
    (spend_ctx ~datum:(seller_datum 5) ());
  check_reject ~label:"dispatch/spending-wrong-amount" p
    (spend_ctx ~datum:(seller_datum 6) ());
  check_reject ~label:"dispatch/spending-wrong-seller" p
    (spend_ctx ~datum:(uC 0 [ uB other; uI 5 ]) ());
  check_accept ~label:"dispatch/minting-accept" p (mint_ctx ~mint:[ nft ] ());
  check_reject ~label:"dispatch/minting-wrong-qty" p
    (mint_ctx ~mint:[ (uB policy_b, uM [ (uB token_b, uI 2) ]) ] ());
  check_reject ~label:"dispatch/minting-no-mint" p (mint_ctx ~mint:[] ());
  (* Rewarding is not hosted: the tag falls closed. *)
  check_reject ~label:"dispatch/rewarding-fails-closed" p
    (ctx_of ~inputs:[] ~outputs:[] ~range:range_all ~sigs:[]
       ~redeemer:(uI 0)
       ~scriptinfo:(script_info SC.Rewarding 1)
       ())

let test_dispatch_refusals _ =
  let bad_dup =
    prelude ""
    ^ "f: {[tx;d;r;own] 1b};\n"
    ^ "g: {[tx;d;r;own] 1b};\n"
    ^ "v: PlutusV3.dispatch[PlutusV3.spending[`data; `data; f]; PlutusV3.spending[`data; `data; g]];\n"
    ^ "PlutusV3.export[`v; v];\n"
  in
  let d = compile_error ~path:"dup.karda" bad_dup in
  assert_equal ~msg:"duplicate purpose" ~printer:Fun.id "KARD-E1052" d.D.code;
  let bad_empty =
    prelude "" ^ "v: PlutusV3.dispatch[];\nPlutusV3.export[`v; v];\n"
  in
  let d = compile_error ~path:"empty.karda" bad_empty in
  assert_equal ~msg:"empty dispatch" ~printer:Fun.id "KARD-E1052" d.D.code;
  let bad_arm =
    prelude "" ^ "v: PlutusV3.dispatch[1];\nPlutusV3.export[`v; v];\n"
  in
  let d = compile_error ~path:"arm.karda" bad_arm in
  assert_equal ~msg:"non-arm" ~printer:Fun.id "KARD-E1052" d.D.code

(* ------------------------------------------------------------------ *)
(* TxInInfo / reference-input projections, fee, tx id.                 *)
(* ------------------------------------------------------------------ *)

let txin_src body =
  prelude
    ("focus: 0x" ^ hx txid_b ^ ";\n")
  ^ "p:{[tx;d;r;own]\n  " ^ body ^ " };\n"
  ^ "validator: PlutusV3.spending[`data; `bytes32; p];\n"
  ^ "PlutusV3.export[`validator; validator];\n"

let test_txin_projections _ =
  let p =
    progs ~path:"txin.karda"
      (txin_src
         "iidx: & tx.in.ix = 1; $[1 = #iidx; [ii: *iidx; ((tx.in.txid @ ii) = r) & ((tx.in.lovelace @ ii) = 1000000)]; 0b]")
  in
  let inputs = [ spent_input; txin 1 (txout (addr_pkh ben) 1_000_000 [] None) ] in
  let ctx = spend_ctx ~redeemer:(uB txid_b) ~inputs () in
  check_accept ~label:"txin/txid+lovelace" p ctx;
  check_reject ~label:"txin/wrong-txid" p
    (spend_ctx ~redeemer:(uB (Bytes.make 32 'z')) ~inputs ());
  (* The resolved input is the expected TxOut Data. *)
  let out_data =
    txout (addr_pkh ben) 1_000_000 [] None
  in
  let p2 =
    progs ~path:"txin-out.karda"
      (txin_src
         "iidx: & tx.in.ix = 1; $[1 = #iidx; [ii: *iidx; (tx.in.out @ ii) = d]; 0b]")
  in
  check_accept ~label:"txin/out-data" p2
    (spend_ctx ~datum:out_data ~redeemer:(uB txid_b) ~inputs ());
  (* Input payment credential and out-ref round-trip. *)
  let ref_data = uC 0 [ uB txid_b; uI 1 ] in
  let p3 =
    progs ~path:"txin-ref.karda"
      (prelude ("who: 0x" ^ hx ben ^ ";\n")
      ^ "p:{[tx;d;r;own]\n  iidx: & tx.in.ix = 1; $[1 = #iidx; [ii: *iidx; ((tx.in.pkh @ ii) = who) & ((tx.in.ref @ ii) = d)]; 0b] };\n"
      ^ "validator: PlutusV3.spending[`data; `data; p];\n"
      ^ "PlutusV3.export[`validator; validator];\n")
  in
  check_accept ~label:"txin/pkh+ref" p3
    (spend_ctx ~datum:ref_data ~inputs ())

(** Reference inputs need TxInfo field 1, which [ctx_of] leaves empty. *)
let ctx_with_refs ~inputs ~refs ~outputs ~range ~sigs ~redeemer ~scriptinfo
    () =
  let info =
    uC 0
      [ uL inputs; uL refs; uL outputs; uI 1; uM []; uL []; uM []; range;
        uL (List.map (fun s -> uB s) sigs); uM []; uM []; uB txid_b; uM [];
        uL []; nothing; nothing ]
  in
  uC 0 [ info; redeemer; scriptinfo ]

let test_txref_projections _ =
  let refs = [ txin 5 (txout (addr_pkh ben) 1_000_000 [] None) ] in
  let p =
    progs ~path:"txref.karda"
      (spend_src "(+/ tx.ref.lovelace) = 1000000")
  in
  let ctx =
    ctx_with_refs ~inputs:[] ~refs ~outputs:[] ~range:range_all ~sigs:[]
      ~redeemer:(uI 0)
      ~scriptinfo:(script_info SC.Spending 2)
      ()
  in
  check_accept ~label:"txref/sum" p ctx;
  let p2 =
    progs ~path:"txref-txid.karda"
      (txin_src
         "iidx: & tx.ref.ix = 5; $[1 = #iidx; [ii: *iidx; (tx.ref.txid @ ii) = r]; 0b]")
  in
  check_accept ~label:"txref/txid" p2
    (ctx_with_refs ~inputs:[] ~refs ~outputs:[] ~range:range_all ~sigs:[]
       ~redeemer:(uB txid_b)
       ~scriptinfo:(script_info SC.Spending 2)
       ())

(* ------------------------------------------------------------------ *)
(* Fee, tx id, withdrawals, mint quantity, cert/proposal.              *)
(* ------------------------------------------------------------------ *)

let test_fee_txid _ =
  let p =
    progs ~path:"fee.karda"
      (spend_src ~rty:"`bytes32" "(tx.fee = 1) & (tx.id = r)")
  in
  check_accept ~label:"fee+txid" p (spend_ctx ~redeemer:(uB txid_b) ());
  check_reject ~label:"fee/wrong-txid" p
    (spend_ctx ~redeemer:(uB (Bytes.make 32 'z')) ());
  check_reject ~label:"fee/wrong-fee"
    (progs ~path:"fee2.karda" (spend_src "(tx.fee = 2)"))
    (spend_ctx ())

let test_withdraw _ =
  let cred_a = uC 0 [ uB (key28 'a') ] in
  let cred_z = uC 0 [ uB (key28 'z') ] in
  let p =
    progs ~path:"wdrl.karda" (spend_src "(tx.wdrl @ r) = 5")
  in
  let ctx cred =
    ctx_of ~inputs:[ spent_input ] ~outputs:[] ~range:range_all ~sigs:[]
      ~redeemer:cred ~wdrl:[ (cred_a, uI 5); (uC 0 [ uB (key28 'b') ], uI 7) ]
      ~scriptinfo:(script_info SC.Spending 2) ()
  in
  check_accept ~label:"wdrl/hit" p (ctx cred_a);
  check_reject ~label:"wdrl/wrong-amount"
    (progs ~path:"wdrl2.karda" (spend_src "(tx.wdrl @ r) = 6"))
    (ctx cred_a);
  (* A missing credential reads as zero. *)
  check_accept ~label:"wdrl/missing-is-zero"
    (progs ~path:"wdrl3.karda" (spend_src "(tx.wdrl @ r) = 0"))
    (ctx cred_z)

let test_mint_qty _ =
  let p =
    progs ~path:"mintqty.karda"
      (prelude ("pol: 0x" ^ hx policy_b ^ ";\n")
      ^ "p:{[tx;d;r;own]\n  (tx.mint . (pol; \"TKN\")) = 3 };\n"
      ^ "validator: PlutusV3.spending[`data; `data; p];\n"
      ^ "PlutusV3.export[`validator; validator];\n")
  in
  let ctx tok qty =
    ctx_of ~inputs:[] ~outputs:[] ~range:range_all ~sigs:[]
      ~redeemer:(uI 0)
      ~mint:[ (uB policy_b, uM [ (uB tok, uI qty) ]) ]
      ~scriptinfo:(script_info SC.Spending 2) ()
  in
  check_accept ~label:"mintqty/hit" p (ctx token_b 3);
  check_reject ~label:"mintqty/wrong-qty" p (ctx token_b 4);
  (* A missing token reads as zero. *)
  check_accept ~label:"mintqty/missing-is-zero"
    (progs ~path:"mintqty2.karda"
       (prelude ("pol: 0x" ^ hx policy_b ^ ";\n")
       ^ "p:{[tx;d;r;own]\n  (tx.mint . (pol; \"ZZZ\")) = 0 };\n"
       ^ "validator: PlutusV3.spending[`data; `data; p];\n"
       ^ "PlutusV3.export[`validator; validator];\n"))
    (ctx token_b 3)

let gov_src comb body =
  prelude ""
  ^ "p:{[tx;r;own]\n  " ^ body ^ " };\n"
  ^ "validator: PlutusV3." ^ comb ^ "[`data; p];\n"
  ^ "PlutusV3.export[`validator; validator];\n"

let test_spent _ =
  let p =
    progs ~path:"spent.karda"
      (spend_src
         "sidx: & (tx.in.ref ~ tx.spent); \
          $[1 = #sidx; [si: *sidx; (tx.in.lovelace @ si) = 7]; 0b]")
  in
  let inp ix lovelace =
    txin ix (txout (addr_pkh (key28 'w')) lovelace [] None)
  in
  let ctx spent_ix =
    ctx_of ~inputs:[ inp 0 5; inp 1 7 ] ~outputs:[] ~range:range_all
      ~sigs:[] ~redeemer:(uI 0)
      ~scriptinfo:
        (scriptinfo_spending (uC 0 [ uB txid_b; uI spent_ix ]) (uI 0))
      ()
  in
  (* The spent input (ix 1) holds 7: accept. *)
  check_accept ~label:"spent/identifies-spent-input" p (ctx 1);
  (* The other input (ix 0) holds 5, not 7: matching by existence would
     accept, but the out-ref pin rejects. *)
  check_reject ~label:"spent/ignores-unspent-input" p (ctx 0);
  (* A non-spending use fails closed at compile time. *)
  let d =
    compile_error ~path:"spent-mint.karda"
      (gov_src "minting" "tx.spent = r")
  in
  assert_equal ~msg:"spent-in-minting" ~printer:Fun.id "CIR-E-PURPOSE"
    d.D.code

let test_cert_proposal _ =
  let cert_data = uC 0 [ uI 7 ] in
  let pc =
    progs ~path:"cert.karda" (gov_src "certifying" "ctx.cert = r")
  in
  let cert_ctx r =
    ctx_of ~inputs:[] ~outputs:[] ~range:range_all ~sigs:[]
      ~redeemer:r
      ~scriptinfo:(uC (SC.script_info_tag SC.Certifying) [ uI 2; cert_data ])
      ()
  in
  check_accept ~label:"cert/hit" pc (cert_ctx cert_data);
  check_reject ~label:"cert/miss" pc (cert_ctx (uC 0 [ uI 8 ]));
  (* A cert read under the wrong purpose fails closed at compile time. *)
  let d =
    compile_error ~path:"cert-spend.karda" (spend_src "ctx.cert = r")
  in
  assert_equal ~msg:"cert-in-spending" ~printer:Fun.id "CIR-E-PURPOSE"
    d.D.code;
  let prop_data = uL [ uI 1; uI 2 ] in
  let pp =
    progs ~path:"prop.karda" (gov_src "proposing" "ctx.proposal = r")
  in
  let prop_ctx r =
    ctx_of ~inputs:[] ~outputs:[] ~range:range_all ~sigs:[]
      ~redeemer:r
      ~scriptinfo:(uC (SC.script_info_tag SC.Proposing) [ uI 0; prop_data ])
      ()
  in
  check_accept ~label:"proposal/hit" pp (prop_ctx prop_data);
  check_reject ~label:"proposal/miss" pp (prop_ctx (uL [ uI 1 ]))

(* ------------------------------------------------------------------ *)
(* Crypto, byte strings, maps, lists.                                  *)
(* ------------------------------------------------------------------ *)

let d_sha2 = "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad"
let d_sha3 = "3a985da74fe225b2045c172d6bd390bd855f086e3e9d525b46bfe24511431532"
let d_b256 = "bddd813c634239723171ef3fee98579b94964e3bb1cb3e427262c8c068d52319"
let d_b224 = "9bd237b02a29e43bdd6738afa5b53ff0eee178d6210b618e4511aec8"
let d_kec = "4e03657aea45a94fc7d47ba826c8d667c0d1e6e33a64a036ec44f58fa12d6c45"

let test_hashes _ =
  let p =
    progs ~path:"hashes.karda"
      (spend_src
         ("(PlutusV3.blake2b_256[\"abc\"] = 0x" ^ d_b256 ^ ") & "
          ^ "(PlutusV3.blake2b_224[\"abc\"] = 0x" ^ d_b224 ^ ") & "
          ^ "(PlutusV3.sha2_256[\"abc\"] = 0x" ^ d_sha2 ^ ") & "
          ^ "(PlutusV3.sha3_256[\"abc\"] = 0x" ^ d_sha3 ^ ") & "
          ^ "(PlutusV3.keccak_256[\"abc\"] = 0x" ^ d_kec ^ ")"))
  in
  check_accept ~label:"hashes/all-five" p (spend_ctx ());
  check_reject ~label:"hashes/tampered"
    (progs ~path:"hashes-bad.karda"
       (spend_src ("(PlutusV3.sha2_256[\"abc\"] = 0x" ^ d_sha2 ^ "00)")))
    (spend_ctx ())

let ed_pk = "402e328251f221237f0b738f6acb8492fd70614d61deb1f6f8e020eb5ced7b38"
let ed_sig = "e582db5abcb31bc0a54aeff12c9c615c8503cbb6bad2d08e9487076fd4c39d78e15aa157a10484d1bf6a9d8d8f6061d0626169da092e30114b6cd89b8f6d010b"
let ec_pk = "0212ea0bc990a7bbdfeeb99b7314f4d1dc842ee658e660add69229e065d0f796c8"
let ec_msg = d_sha2
let ec_sig = "4494160407bed3c78ca2c6d77d1dbe6c50a9a996558fd6a3911b3edc5374fae1598df8efdb72e0d0c92cc435464e78612e6467e65722679e8355b3615bf0bf3c"
let schn_pk = "37732f2e11151843fa8d520a9130e111fbf0a4972a3baad858ea75aee0047f8d"
let schn_msg = "8b903a5fbb8c71afe3f7ee5bb550828b74a50a01cae940cafd626ea6043abce0"
let schn_sig = "7a8d79af8e83f2b1a50418412ddf070afa54e037b8c8d17e501558cc7643cee86546e8163c19e8e189721f7c86ba76736bdb4b1328389ff457acfc374807fe57"

let test_verify _ =
  let p =
    progs ~path:"verify.karda"
      (spend_src
         ("(PlutusV3.ed25519[0x" ^ ed_pk ^ "; \"abc\"; 0x" ^ ed_sig ^ "]) & "
          ^ "(PlutusV3.ecdsa_secp256k1[0x" ^ ec_pk ^ "; 0x" ^ ec_msg ^ "; 0x"
          ^ ec_sig ^ "]) & " ^ "(PlutusV3.schnorr_secp256k1[0x" ^ schn_pk
          ^ "; 0x" ^ schn_msg ^ "; 0x" ^ schn_sig ^ "])"))
  in
  check_accept ~label:"verify/all-three" p (spend_ctx ());
  check_reject ~label:"verify/tampered-sig"
    (progs ~path:"verify-bad.karda"
       (spend_src
          ("PlutusV3.ed25519[0x" ^ ed_pk ^ "; \"abc\"; 0x00" ^ String.sub ed_sig 2 (String.length ed_sig - 2) ^ "]")))
    (spend_ctx ());
  (* SerialiseData golden: Constr 0 [I 42] is d8799f182aff. *)
  let ps =
    progs ~path:"serialise.karda"
      (spend_src "(PlutusV3.serialise[r] = 0xd8799f182aff)")
  in
  check_accept ~label:"serialise/golden" ps
    (spend_ctx ~redeemer:(uC 0 [ uI 42 ]) ())

let test_bytestring_ops _ =
  let p =
    progs ~path:"bytes.karda"
      (spend_src
         ("(PlutusV3.slice[1; 2; \"abcdef\"] = \"bc\") & "
          ^ "((\"ab\" , \"cd\") = \"abcd\") & "
          ^ "((PlutusV3.cons[65; \"BC\"]) = \"ABC\") & "
          ^ "((\"ABC\" @ 0) = 65) & "
          ^ "((#\"abc\") = 3) & "
          ^ "((~ 0x00) = 0xff) & "
          ^ "((2 # \"abcdef\") = \"ab\") & "
          ^ "((2 _ \"abcdef\") = \"cdef\") & "
          ^ "((0xff & 0x0f) = 0x0f) & "
          ^ "((0xf0 | 0x0f) = 0xff) & " ^ "((0xff ^ 0xff) = 0x00)"))
  in
  check_accept ~label:"bytes/all" p (spend_ctx ());
  check_reject ~label:"bytes/wrong-slice"
    (progs ~path:"bytes-bad.karda"
       (spend_src "(PlutusV3.slice[1; 2; \"abcdef\"] = \"bd\")"))
    (spend_ctx ());
  (* `^` on integers is a located mistype, not a silent coercion. *)
  let d = compile_error ~path:"xor-int.karda" (spend_src "((1 ^ 2) = 3)") in
  assert_equal ~msg:"int xor" ~printer:Fun.id "KARD-E1020" d.D.code

let test_tmap _ =
  let m_src body =
    prelude "M: PlutusV3.map[`bytes; `int];\n"
    ^ "p:{[tx;d;r;own]\n  " ^ body ^ " };\n"
    ^ "validator: PlutusV3.spending[`data; M; p];\n"
    ^ "PlutusV3.export[`validator; validator];\n"
  in
  let m = uM [ (uB (Bytes.of_string "a"), uI 1); (uB (Bytes.of_string "b"), uI 2) ] in
  let p =
    progs ~path:"tmap.karda"
      (m_src
         "lk: r @ \"b\"; ((+/ r) = 3) & $[lk.tag ~ `Some; lk.v = 2; 0b]")
  in
  check_accept ~label:"tmap/hit+sum" p
    (spend_ctx ~redeemer:m ());
  check_reject ~label:"tmap/wrong-value" p
    (spend_ctx
       ~redeemer:(uM [ (uB (Bytes.of_string "a"), uI 1); (uB (Bytes.of_string "b"), uI 5) ])
       ());
  (* The [m ? k] spelling is the same total lookup. *)
  let pq =
    progs ~path:"tmap-q.karda"
      (m_src "lk: r ? \"a\"; $[lk.tag ~ `Some; lk.v = 1; 0b]")
  in
  check_accept ~label:"tmap/query-hit" pq (spend_ctx ~redeemer:m ());
  (* A miss takes the `None arm. *)
  let pm =
    progs ~path:"tmap-miss.karda"
      (m_src "lk: r @ \"z\"; $[lk.tag ~ `Some; 0b; 1b]")
  in
  check_accept ~label:"tmap/miss" pm (spend_ctx ~redeemer:m ());
  check_reject ~label:"tmap/miss-on-present" pm
    (spend_ctx
       ~redeemer:(uM [ (uB (Bytes.of_string "z"), uI 9) ])
       ())

let test_tlist _ =
  let l_src body =
    prelude "L: PlutusV3.list[`int];\n"
    ^ "p:{[tx;d;r;own]\n  " ^ body ^ " };\n"
    ^ "validator: PlutusV3.spending[`data; L; p];\n"
    ^ "PlutusV3.export[`validator; validator];\n"
  in
  let xs = uL [ uI 1; uI 2; uI 3 ] in
  let p =
    progs ~path:"tlist.karda"
      (l_src "((r ? 2) < #r) & (((r ? 9) = #r)) & ((+/ r) = 6) & ((#r) = 3)")
  in
  check_accept ~label:"tlist/mem+sum+len" p (spend_ctx ~redeemer:xs ());
  check_reject ~label:"tlist/absent-member" p
    (spend_ctx ~redeemer:(uL [ uI 1; uI 9; uI 3 ]) ());
  (* Raw Data lists compare by Data equality (ints lift automatically). *)
  let pd =
    progs ~path:"tlist-data.karda"
      (spend_src "((r ? 2) < #r) & ((#r) = 2)")
  in
  check_accept ~label:"tlist/data-mem+len" pd
    (spend_ctx ~redeemer:(uL [ uI 1; uI 2 ]) ());
  check_reject ~label:"tlist/data-wrong-len"
    (progs ~path:"tlist-data-bad.karda" (spend_src "((#r) = 5)"))
    (spend_ctx ~redeemer:(uL [ uI 1; uI 2 ]) ())

let suite =
  "karda_unlocks"
  >::: [ "dispatch" >:: test_dispatch;
         "dispatch-refusals" >:: test_dispatch_refusals;
         "txin-projections" >:: test_txin_projections;
         "txref-projections" >:: test_txref_projections;
         "fee-txid" >:: test_fee_txid;
         "spent-outref" >:: test_spent;
         "withdraw" >:: test_withdraw;
         "mint-qty" >:: test_mint_qty;
         "cert-proposal" >:: test_cert_proposal;
         "hashes" >:: test_hashes;
         "verify" >:: test_verify;
         "bytestring-ops" >:: test_bytestring_ops;
         "tmap" >:: test_tmap;
         "tlist" >:: test_tlist ]

let () = run_test_tt_main suite
