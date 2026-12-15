(** Wave 3d-3 — Karda over the Phase 3d-1 full-Plutus-V3 substrate.

    Every test compiles a pure-K (zero SQL, zero q) program through the real
    [Karda] route and runs it under pinned pluc at [-O3] and the labelled
    [-O1] build, with an accept and at least one reject per checked leg:

    - TxInfo datums ([tx.datums @ h] hit + miss), output datum hashes
      ([tx.out.dh] / [tx.in.dh], inline-datum rejection);
    - TxInfo redeemers ([tx.redeemers @ p] hit + miss);
    - votes-map view ([tx.votes @ voter]), raw mint Value ([tx.mintdata],
      keys via [!m], entries via [?m], nested lookups), output raw Value
      ([tx.out.val @ oi] with nested token lookup);
    - governance ScriptInfo views ([ctx.voter], [ctx.reward_cred],
      [ctx.cert_idx], [ctx.proposal_idx]) with wrong-purpose gates;
    - raw validity ([tx.validity]);
    - int/bytes verbs ([intToBytes], [bytesToInt], [shift], [rotate],
      [bit], [setBits], [popcnt], [ffs]), [ripemd160], [expMod];
    - generic BuiltinData ([iData]/[bData]/[listData]/[mapData],
      [unConstrTag]/[unConstrFields]/[unI]/[unB]/[unList]/[unMap],
      value-level [constr[tag; fields]]) with structural folds over
      user Data lists;
    - BLS12-381 ([blsG1*], [blsG2*], [blsMillerLoop], [blsMulMl],
      [blsFinalVerify]) with the pairing bilinearity check. *)

open OUnit2
open Karda_test_support

let hx b = hex_of_bytes b

let prelude sellers = "imports:`PlutusV3;\n" ^ sellers

(** A single-purpose spending validator over datum/redeemer codecs with
    one body line. *)
let spend_src ?(dty = "`data") ?(rty = "`data") body =
  prelude ""
  ^ "p:{[tx;d;r;own]\n  " ^ body ^ " };\n"
  ^ "validator: PlutusV3.spending[" ^ dty ^ "; " ^ rty ^ "; p];\n"
  ^ "PlutusV3.export[`validator; validator];\n"

let gov_src comb body =
  prelude ""
  ^ "p:{[tx;r;own]\n  " ^ body ^ " };\n"
  ^ "validator: PlutusV3." ^ comb ^ "[`data; p];\n"
  ^ "PlutusV3.export[`validator; validator];\n"

let spend_ctx ?votes ?wdrl ?mint ?dats ?red ?certs ?props ?(datum = uI 0)
    ?(redeemer = uI 0) ?(outputs = []) ?(inputs = [ spent_input ])
    ?(sigs = []) ?(range = range_all) () =
  ctx_of ~inputs ~outputs ~range ~sigs ~redeemer ?votes ?wdrl ?mint ?dats
    ?red ?certs ?props ~scriptinfo:(script_info ~datum SC.Spending 2) ()

(** An output carrying an [OutputDatumHash] datum ([Constr 1 [hash]]). *)
let txout_dh addr lovelace assets hash =
  uC 0 [ addr; value lovelace assets; uC 1 [ uB hash ]; uC 1 [] ]

(* ------------------------------------------------------------------ *)
(* TxInfo datums: lookup hit/miss.                                     *)
(* ------------------------------------------------------------------ *)

let datum_hash_b = Bytes.make 32 'D'
let datum_val = uC 2 [ uB (Bytes.make 8 'm'); uI 41 ]

let test_datums _ =
  let hit =
    progs ~path:"datums-hit.karda"
      (spend_src ~rty:"`bytes32"
         "lk: tx.datums @ r; $[lk.tag ~ `Some; (PlutusV3.unConstrTag[lk.v]) = 2; 0b]")
  in
  let ctx h = spend_ctx ~redeemer:(uB h) ~dats:(uM [ (uB datum_hash_b, datum_val) ]) () in
  check_accept ~label:"datums/hit+tag" hit (ctx datum_hash_b);
  let miss =
    progs ~path:"datums-miss.karda"
      (spend_src ~rty:"`bytes32"
         "lk: tx.datums @ r; $[lk.tag ~ `Some; 0b; 1b]")
  in
  check_accept ~label:"datums/miss" miss (ctx (Bytes.make 32 'Z'));
  (* The hit leg rejects on a miss, and the miss leg on a hit. *)
  check_reject ~label:"datums/hit-on-miss" hit (ctx (Bytes.make 32 'Z'));
  check_reject ~label:"datums/miss-on-hit" miss (ctx datum_hash_b)

(* ------------------------------------------------------------------ *)
(* Output datum hashes (out + in paths).                               *)
(* ------------------------------------------------------------------ *)

let test_out_datum_hash _ =
  let dh_out = txout_dh (addr_pkh (key28 'K')) 2_000_000 [] datum_hash_b in
  let dh_other = txout_dh (addr_pkh (key28 'K')) 1_000_000 [] (Bytes.make 32 'E') in
  let plain_out = txout (addr_pkh (key28 'K')) 2_000_000 [] None in
  let body =
    "oidx: & ((tx.out.dh) = h); $[1 = #oidx; [oi: *oidx; 1b]; 0b]"
  in
  let p =
    progs ~path:"dh.karda"
      (prelude ("h: 0x" ^ hx datum_hash_b ^ ";\n")
      ^ "p:{[tx;d;r;own]\n  " ^ body ^ " };\n"
      ^ "validator: PlutusV3.spending[`data; `data; p];\n"
      ^ "PlutusV3.export[`validator; validator];\n")
  in
  let ctx outs = spend_ctx ~outputs:outs () in
  (* The projection runs per row, so every scanned output carries a
     datum hash; exactly one matches. *)
  check_accept ~label:"dh/exact-output" p (ctx [ dh_other; dh_out ]);
  check_reject ~label:"dh/wrong-hash"
    (progs ~path:"dh-bad.karda"
       (prelude ("h: 0x" ^ hx (Bytes.make 32 'Z') ^ ";\n")
       ^ "p:{[tx;d;r;own]\n  " ^ body ^ " };\n"
       ^ "validator: PlutusV3.spending[`data; `data; p];\n"
       ^ "PlutusV3.export[`validator; validator];\n"))
    (ctx [ dh_other; dh_out ]);
  (* An inline datum (or datum-less) output fails the projection closed. *)
  let inl_out = txout (addr_pkh (key28 'K')) 2_000_000 [] (Some (uI 7)) in
  check_reject ~label:"dh/inline-datum-fails-closed" p (ctx [ inl_out ]);
  (* The input path reads the resolved output the same way. *)
  let pi =
    progs ~path:"dh-in.karda"
      (prelude ("h: 0x" ^ hx datum_hash_b ^ ";\n")
      ^ "p:{[tx;d;r;own]\n  iidx: & tx.in.ix = 0; $[1 = #iidx; [ii: *iidx; ((tx.in.dh @ ii) = h)]; 0b] };\n"
      ^ "validator: PlutusV3.spending[`data; `data; p];\n"
      ^ "PlutusV3.export[`validator; validator];\n")
  in
  let dh_in = txin 0 dh_out in
  check_accept ~label:"dh/input-path" pi
    (spend_ctx ~inputs:[ dh_in ] ());
  check_reject ~label:"dh/input-path-plain" pi
    (spend_ctx ~inputs:[ txin 0 plain_out ] ())

(* ------------------------------------------------------------------ *)
(* TxInfo redeemers: lookup hit/miss.                                  *)
(* ------------------------------------------------------------------ *)

let cred_r = uC 0 [ uB (key28 'r') ]
let purpose_r = uC 2 [ cred_r ]
let purpose_z = uC 2 [ uC 0 [ uB (key28 'z') ] ]

let test_redeemers _ =
  let hit =
    progs ~path:"red-hit.karda"
      (spend_src
         "lk: tx.redeemers @ r; $[lk.tag ~ `Some; (PlutusV3.unI[lk.v]) = 7; 0b]")
  in
  let ctx red = spend_ctx ~redeemer:red ~red:(uM [ (purpose_r, uI 7) ]) () in
  check_accept ~label:"redeemers/hit+value" hit (ctx purpose_r);
  let miss =
    progs ~path:"red-miss.karda"
      (spend_src "lk: tx.redeemers @ r; $[lk.tag ~ `Some; 0b; 1b]")
  in
  check_accept ~label:"redeemers/miss" miss (ctx purpose_z);
  check_reject ~label:"redeemers/hit-on-miss" hit (ctx purpose_z)

(* ------------------------------------------------------------------ *)
(* Votes map, mint Value and output raw Value.                         *)
(* ------------------------------------------------------------------ *)

let voter_v = uC 0 [ uB (key28 'v') ]
let gov_action = uB (Bytes.of_string "gov1")
let ballots_v = uM [ (gov_action, uC 0 []) ]

let test_votes_map _ =
  let pb =
    progs ~path:"votes.karda"
      (prelude "B: PlutusV3.map[`bytes; `data];\n"
      ^ "p:{[tx;d;r;own]\n  lk: tx.votes @ r; $[lk.tag ~ `Some; [bl: B $ lk.v; q: bl @ \"gov1\"; $[q.tag ~ `Some; 1b; 0b]]; 0b] };\n"
      ^ "validator: PlutusV3.spending[`data; `data; p];\n"
      ^ "PlutusV3.export[`validator; validator];\n")
  in
  let ctx v =
    spend_ctx ~redeemer:v ~votes:[ (voter_v, ballots_v) ] ()
  in
  check_accept ~label:"votes/hit" pb (ctx voter_v);
  let pm =
    progs ~path:"votes-miss.karda"
      (prelude ""
      ^ "p:{[tx;d;r;own]\n  lk: tx.votes @ r; $[lk.tag ~ `Some; 0b; 1b] };\n"
      ^ "validator: PlutusV3.spending[`data; `data; p];\n"
      ^ "PlutusV3.export[`validator; validator];\n")
  in
  check_accept ~label:"votes/miss" pm
    (ctx (uC 0 [ uB (key28 'z') ]));
  check_reject ~label:"votes/hit-on-miss" pb
    (ctx (uC 0 [ uB (key28 'z') ]))

let test_mintdata _ =
  let mint =
    [
      (uB policy_b, uM [ (uB token_b, uI 9); (uB (Bytes.of_string "U2"), uI 3) ]);
      (uB (key28 'Q'), uM [ (uB (Bytes.of_string "T"), uI 2) ]);
    ]
  in
  let ctx =
    spend_ctx ~mint
      ~redeemer:(uI 0) ()
  in
  (* Explicit per-pair quantities sum the whole multi-asset Value. *)
  let pq =
    progs ~path:"mintdata-qty.karda"
      (prelude ("pol: 0x" ^ hx policy_b ^ ";\nq: 0x" ^ hx (key28 'Q') ^ ";\n")
      ^ "p:{[tx;d;r;own]\n  ((tx.mint . (pol; \"TKN\")) + (tx.mint . (pol; \"U2\")) + (tx.mint . (q; \"T\"))) = 14 };\n"
      ^ "validator: PlutusV3.spending[`data; `data; p];\n"
      ^ "PlutusV3.export[`validator; validator];\n")
  in
  check_accept ~label:"mintdata/quantities" pq ctx;
  check_reject ~label:"mintdata/wrong-total"
    (progs ~path:"mintdata-bad.karda"
       (prelude ("pol: 0x" ^ hx policy_b ^ ";\n")
       ^ "p:{[tx;d;r;own]\n  ((tx.mint . (pol; \"TKN\")) + (tx.mint . (pol; \"U2\"))) = 14 };\n"
       ^ "validator: PlutusV3.spending[`data; `data; p];\n"
       ^ "PlutusV3.export[`validator; validator];\n"))
    ctx;
  (* Keys enumerate the policies; entries enumerate the pairs. *)
  let ke =
    progs ~path:"mintdata-keys.karda"
      (prelude ("pol: 0x" ^ hx policy_b ^ ";\n")
      ^ "p:{[tx;d;r;own]\n  ks: !tx.mintdata; es: ?tx.mintdata; ((#ks) = 2) & ((#es) = 2) & ((ks ? pol) < #ks) };\n"
      ^ "validator: PlutusV3.spending[`data; `data; p];\n"
      ^ "PlutusV3.export[`validator; validator];\n")
  in
  check_accept ~label:"mintdata/keys+entries" ke ctx;
  (* A nested lookup through the raw Value map. *)
  let nl =
    progs ~path:"mintdata-nested.karda"
      (prelude ("pol: 0x" ^ hx policy_b ^ ";\n")
      ^ "p:{[tx;d;r;own]\n  lk: tx.mintdata @ pol; $[lk.tag ~ `Some; [iq: lk.v @ \"TKN\"; $[iq.tag ~ `Some; iq.v = 9; 0b]]; 0b] };\n"
      ^ "validator: PlutusV3.spending[`data; `data; p];\n"
      ^ "PlutusV3.export[`validator; validator];\n")
  in
  check_accept ~label:"mintdata/nested-lookup" nl ctx

let test_out_value _ =
  let assets = [ (policy_b, token_b, 9); (policy_b, Bytes.of_string "U2", 3) ] in
  let out = txout (addr_pkh (key28 'K')) 2_000_000 assets None in
  let body =
    "oidx: & ((tx.out.lovelace) = 2000000); $[1 = #oidx; [oi: *oidx; vv: tx.out.val @ oi; \
     lk: vv @ pol; $[lk.tag ~ `Some; [iq: lk.v @ \"TKN\"; $[iq.tag ~ `Some; iq.v = 9; 0b]]; 0b]]; 0b]"
  in
  let p =
    progs ~path:"outval.karda"
      (prelude ("pol: 0x" ^ hx policy_b ^ ";\n")
      ^ "p:{[tx;d;r;own]\n  " ^ body ^ " };\n"
      ^ "validator: PlutusV3.spending[`data; `data; p];\n"
      ^ "PlutusV3.export[`validator; validator];\n")
  in
  check_accept ~label:"outval/nested-token" p (spend_ctx ~outputs:[ out ] ());
  let pk =
    progs ~path:"outval-keys.karda"
      (prelude ("pol: 0x" ^ hx policy_b ^ ";\n")
      ^ "p:{[tx;d;r;own]\n  oidx: & ((tx.out.lovelace) = 2000000); $[1 = #oidx; [oi: *oidx; vv: tx.out.val @ oi; ks: !vv; ((#ks) = 2) & ((ks ? pol) < #ks)]; 0b] };\n"
      ^ "validator: PlutusV3.spending[`data; `data; p];\n"
      ^ "PlutusV3.export[`validator; validator];\n")
  in
  check_accept ~label:"outval/policy-keys" pk (spend_ctx ~outputs:[ out ] ())

(* ------------------------------------------------------------------ *)
(* Governance ScriptInfo views and raw validity.                       *)
(* ------------------------------------------------------------------ *)

let test_governance _ =
  (* Voting: the voter behind the script purpose. *)
  let pv =
    progs ~path:"voter.karda" (gov_src "voting" "ctx.voter = r")
  in
  let vote_ctx r =
    ctx_of ~inputs:[] ~outputs:[] ~range:range_all ~sigs:[] ~redeemer:r
      ~scriptinfo:(uC (SC.script_info_tag SC.Voting) [ voter_v ])
      ()
  in
  check_accept ~label:"voter/hit" pv (vote_ctx voter_v);
  check_reject ~label:"voter/miss" pv
    (vote_ctx (uC 0 [ uB (key28 'z') ]));
  (* Rewarding: the staking credential behind the script purpose. *)
  let cred = uC 0 [ uB (key28 'w') ] in
  let pr =
    progs ~path:"rewardcred.karda" (gov_src "rewarding" "ctx.reward_cred = r")
  in
  let reward_ctx r =
    ctx_of ~inputs:[] ~outputs:[] ~range:range_all ~sigs:[] ~redeemer:r
      ~scriptinfo:(uC (SC.script_info_tag SC.Rewarding) [ cred ])
      ()
  in
  check_accept ~label:"reward-cred/hit" pr (reward_ctx cred);
  check_reject ~label:"reward-cred/miss" pr
    (reward_ctx (uC 0 [ uB (key28 'z') ]));
  (* Certifying / proposing indices ride the arm payloads. *)
  let cert_ctx idx red =
    ctx_of ~inputs:[] ~outputs:[] ~range:range_all ~sigs:[] ~redeemer:(uI red)
      ~scriptinfo:(uC (SC.script_info_tag SC.Certifying) [ uI idx; uC 0 [ uI 1 ] ])
      ()
  in
  let pc =
    progs ~path:"certidx.karda"
      (prelude ""
      ^ "p:{[tx;r;own]\n  ctx.cert_idx = r };\n"
      ^ "validator: PlutusV3.certifying[`int; p];\n"
      ^ "PlutusV3.export[`validator; validator];\n")
  in
  check_accept ~label:"cert-idx/hit" pc (cert_ctx 2 2);
  check_reject ~label:"cert-idx/miss" pc (cert_ctx 2 3);
  let prop_ctx idx red =
    ctx_of ~inputs:[] ~outputs:[] ~range:range_all ~sigs:[] ~redeemer:(uI red)
      ~scriptinfo:(uC (SC.script_info_tag SC.Proposing) [ uI idx; uL [ uI 3 ] ])
      ()
  in
  let pp =
    progs ~path:"propidx.karda"
      (prelude ""
      ^ "p:{[tx;r;own]\n  ctx.proposal_idx = r };\n"
      ^ "validator: PlutusV3.proposing[`int; p];\n"
      ^ "PlutusV3.export[`validator; validator];\n")
  in
  check_accept ~label:"proposal-idx/hit" pp (prop_ctx 0 0);
  check_reject ~label:"proposal-idx/miss" pp (prop_ctx 0 1);
  (* Governance views under the wrong purpose fail closed at compile time. *)
  let d = compile_error ~path:"voter-spend.karda" (spend_src "ctx.voter = r") in
  assert_equal ~msg:"voter-in-spending" ~printer:Fun.id "CIR-E-PURPOSE" d.D.code;
  let d2 =
    compile_error ~path:"idx-spend.karda"
      (spend_src ~rty:"`int" "ctx.cert_idx = r")
  in
  assert_equal ~msg:"cert-idx-in-spending" ~printer:Fun.id "CIR-E-PURPOSE" d2.D.code

let test_validity _ =
  let p =
    progs ~path:"validity.karda"
      (spend_src
         "(tx.validity = r) & ((PlutusV3.unConstrTag[tx.validity]) = 0)")
  in
  check_accept ~label:"validity/interval" p
    (spend_ctx ~redeemer:range_all ());
  check_reject ~label:"validity/wrong-range" p
    (spend_ctx ~redeemer:(range_from 100) ())

(* ------------------------------------------------------------------ *)
(* Integer/bytes verbs, ripemd160, expMod.                             *)
(* ------------------------------------------------------------------ *)

let test_int_bytes _ =
  let p =
    progs ~path:"intbytes.karda"
      (spend_src
         ("((PlutusV3.intToBytes[1b; 2; 258]) = 0x0102) & "
          ^ "((PlutusV3.intToBytes[0b; 2; 258]) = 0x0201) & "
          ^ "((PlutusV3.intToBytes[1b; 4; 1]) = 0x00000001) & "
          ^ "((PlutusV3.bytesToInt[1b; 0x0102]) = 258) & "
          ^ "((PlutusV3.bytesToInt[0b; 0x0201]) = 258)"))
  in
  check_accept ~label:"intbytes/roundtrip+width" p (spend_ctx ());
  check_reject ~label:"intbytes/tampered"
    (progs ~path:"intbytes-bad.karda"
       (spend_src "((PlutusV3.intToBytes[1b; 2; 258]) = 0x0103)"))
    (spend_ctx ());
  (* An over-wide value fails closed (a builtin-level failure, never a
     type mismatch). *)
  let bad =
    progs ~path:"intbytes-wide.karda"
      (spend_src "((PlutusV3.intToBytes[1b; 1; 258]) = 0x00)")
  in
  let go tag program =
    let result = pluc_run_args ~label:("intbytes-wide [" ^ tag ^ "]") program [ spend_ctx () ] in
    let output = pluc_blob result in
    assert_bool "intbytes-wide: expected a fail-closed script failure"
      (result.Pluc.status <> Pluc.Exited 0);
    assert_bool "intbytes-wide: type mismatch is a compiler bug, not a rejection"
      (not (includes output "Type mismatch"))
  in
  go "O3" bad.plain;
  go "O1,labels" bad.dbg

let test_shift_rotate_bit _ =
  let p =
    progs ~path:"shrot.karda"
      (spend_src
         ("((PlutusV3.shift[0x0001; 8]) = 0x0100) & "
          ^ "((PlutusV3.shift[0x0100; -8]) = 0x0001) & "
          ^ "((PlutusV3.rotate[0xf100; 12]) = 0x0f10) & "
          ^ "(PlutusV3.bit[0x08; 3]) & (~(PlutusV3.bit[0x08; 0]))"))
  in
  check_accept ~label:"shift/rotate/bit" p (spend_ctx ());
  check_reject ~label:"shift/wrong"
    (progs ~path:"shrot-bad.karda"
       (spend_src "((PlutusV3.shift[0x0001; 8]) = 0x0001)"))
    (spend_ctx ())

let test_write_bits _ =
  let mk body =
    prelude ""
    ^ "p:{[tx;d;r;own]\n  idx: PlutusV3.list[`int] $ r; " ^ body ^ " };\n"
    ^ "validator: PlutusV3.spending[`data; `data; p];\n"
    ^ "PlutusV3.export[`validator; validator];\n"
  in
  let idx_ctx = spend_ctx ~redeemer:(uL [ uI 3; uI 0 ]) () in
  let p =
    progs ~path:"writebits.karda"
      (mk "((PlutusV3.setBits[0x00; idx; 1b]) = 0x09)")
  in
  check_accept ~label:"writebits/set" p idx_ctx;
  let pc =
    progs ~path:"writebits-clear.karda"
      (mk "((PlutusV3.setBits[0x09; idx; 0b]) = 0x00)")
  in
  check_accept ~label:"writebits/clear" pc idx_ctx;
  check_reject ~label:"writebits/wrong"
    (progs ~path:"writebits-bad.karda"
       (mk "((PlutusV3.setBits[0x00; idx; 1b]) = 0x08)"))
    idx_ctx;
  (* A non-list index is a located mistype, not a silent coercion. *)
  let d =
    compile_error ~path:"setbits-int.karda" (spend_src "(PlutusV3.setBits[0x00; 3; 1b] = 0x08)")
  in
  assert_equal ~msg:"setbits-int" ~printer:Fun.id "KARD-E1020" d.D.code

let test_popcnt_ffs _ =
  let p =
    progs ~path:"popcnt.karda"
      (spend_src
         ("((PlutusV3.popcnt[0xff]) = 8) & "
          ^ "((PlutusV3.ffs[0x08]) = 3) & "
          ^ "((PlutusV3.ffs[0x00]) = -1)"))
  in
  check_accept ~label:"popcnt/ffs" p (spend_ctx ());
  check_reject ~label:"popcnt/wrong"
    (progs ~path:"popcnt-bad.karda" (spend_src "((PlutusV3.popcnt[0xff]) = 7)"))
    (spend_ctx ())

(** A raw builtin that fails by design on malformed input: the script
    fails and pluc names the failing condition ([needle]). *)
let assert_builtin_fail ~needle ~label p ctx =
  List.iteri
    (fun i program ->
      let result =
        pluc_run_args ~label:(Printf.sprintf "%s [%d]" label i) program [ ctx ]
      in
      let out = pluc_blob result in
      assert_bool
        (Printf.sprintf "%s: expected builtin failure %S, output %s" label
           needle (String.escaped out))
        (result.Pluc.status <> Pluc.Exited 0 && includes out needle))
    [ p.plain; p.dbg ]

let test_replicate_byte _ =
  let p =
    progs ~path:"replicate.karda"
      (spend_src
         ("((PlutusV3.replicateByte[28; 0]) = 0x00000000000000000000000000000000000000000000000000000000) & "
          ^ "((PlutusV3.replicateByte[4; 255]) = 0xffffffff) & "
          ^ "((PlutusV3.replicateByte[3; 171]) = 0xababab) & "
          ^ "((PlutusV3.replicateByte[0; 7]) = 0x)"))
  in
  check_accept ~label:"replicateByte" p (spend_ctx ());
  check_reject ~label:"replicateByte/wrong-value"
    (progs ~path:"replicate-bad.karda"
       (spend_src "((PlutusV3.replicateByte[4; 255]) = 0xffffff00)"))
    (spend_ctx ());
  List.iter
    (fun (label, body, needle) ->
      assert_builtin_fail ~needle ~label
        (progs ~path:(label ^ ".karda") (spend_src body))
        (spend_ctx ()))
    [
      ( "replicate-neg-count",
        "((PlutusV3.replicateByte[-1; 0]) = 0x)",
        "Count out of range" );
      ( "replicate-byte-big",
        "((PlutusV3.replicateByte[2; 256]) = 0x0000)",
        "Byte value must be 0-255" );
      ( "replicate-byte-neg",
        "((PlutusV3.replicateByte[2; -1]) = 0x0000)",
        "Byte value must be 0-255" );
    ]

let test_ripemd_expmod _ =
  let p =
    progs ~path:"ripemd.karda"
      (spend_src
         ("((PlutusV3.ripemd160[\"abc\"]) = 0x8eb208f7e05d987a9b044a8e98c6b087f15a0bfc) & "
          ^ "((PlutusV3.expMod[2; 10; 1000]) = 24)"))
  in
  check_accept ~label:"ripemd160/expMod" p (spend_ctx ());
  check_reject ~label:"ripemd/tampered"
    (progs ~path:"ripemd-bad.karda"
       (spend_src "((PlutusV3.ripemd160[\"abc\"]) = 0x00)"))
    (spend_ctx ())

(* ------------------------------------------------------------------ *)
(* Generic BuiltinData and nested user-list folds.                     *)
(* ------------------------------------------------------------------ *)

let test_data_roundtrip _ =
  let p =
    progs ~path:"dataround.karda"
      (spend_src
         ("fs: PlutusV3.unConstrFields[r]; "
          ^ "c: PlutusV3.constr[7; fs]; "
          ^ "((PlutusV3.unConstrTag[c]) = 7) & (((#fs)) = 2) & "
          ^ "((fs ? PlutusV3.bData[\"ab\"]) < #fs)"))
  in
  let ctx = spend_ctx ~redeemer:(uC 5 [ uI 1; uB (Bytes.of_string "ab") ]) () in
  check_accept ~label:"constr/unConstr roundtrip" p ctx;
  check_reject ~label:"constr/wrong-tag"
    (progs ~path:"dataround-bad.karda"
       (spend_src
          "fs: PlutusV3.unConstrFields[r]; c: PlutusV3.constr[8; fs]; ((PlutusV3.unConstrTag[c]) = 7)"))
    ctx

let test_data_scalars _ =
  let p =
    progs ~path:"datascalars.karda"
      (spend_src
         ("((PlutusV3.unI[PlutusV3.iData[42]]) = 42) & "
          ^ "((PlutusV3.unB[PlutusV3.bData[0x0203]]) = 0x0203) & "
          ^ "((PlutusV3.unI[PlutusV3.iData[PlutusV3.unI[r]]]) = PlutusV3.unI[r])"))
  in
  check_accept ~label:"iData/bData scalars" p
    (spend_ctx ~redeemer:(uI 41) ());
  check_reject ~label:"iData/wrong"
    (progs ~path:"datascalars-bad.karda"
       (spend_src "((PlutusV3.unI[PlutusV3.iData[42]]) = 43)"))
    (spend_ctx ())

let test_data_list_fold _ =
  (* A bounded Merkle/MPF-style tally: sum the leaves of a dynamic
     Data list through a user-list fold. *)
  let p =
    progs ~path:"datafold.karda"
      (spend_src
         "xs: PlutusV3.unList[r]; ((+/ xs) = 6) & (((#xs)) = 3)")
  in
  let ctx = spend_ctx ~redeemer:(uL [ uI 1; uI 2; uI 3 ]) () in
  check_accept ~label:"data-list sum" p ctx;
  check_reject ~label:"data-list/wrong-sum"
    (progs ~path:"datafold-bad.karda"
       (spend_src "xs: PlutusV3.unList[r]; ((+/ xs) = 7)"))
    ctx

let test_mapdata_roundtrip _ =
  (* MapData(UnMapData(m)) round-trips through the pair list back into
     a map; the decoded map answers the original lookups. *)
  let p =
    progs ~path:"mapround.karda"
      (prelude "M: PlutusV3.map[`bytes; `int];\n"
      ^ "p:{[tx;d;r;own]\n  k: PlutusV3.unMap[r]; m2: M $ PlutusV3.mapData[k]; lk: m2 @ \"b\"; ((#k) = 2) & $[lk.tag ~ `Some; lk.v = 2; 0b] };\n"
      ^ "validator: PlutusV3.spending[`data; `data; p];\n"
      ^ "PlutusV3.export[`validator; validator];\n")
  in
  let ctx =
    spend_ctx
      ~redeemer:(uM [ (uB (Bytes.of_string "a"), uI 1); (uB (Bytes.of_string "b"), uI 2) ])
      ()
  in
  check_accept ~label:"mapData/unMap roundtrip" p ctx;
  check_reject ~label:"mapData/wrong-value"
    (progs ~path:"mapround-bad.karda"
       (prelude "M: PlutusV3.map[`bytes; `int];\n"
       ^ "p:{[tx;d;r;own]\n  k: PlutusV3.unMap[r]; m2: M $ PlutusV3.mapData[k]; lk: m2 @ \"b\"; $[lk.tag ~ `Some; lk.v = 3; 0b] };\n"
       ^ "validator: PlutusV3.spending[`data; `data; p];\n"
       ^ "PlutusV3.export[`validator; validator];\n"))
    ctx

(* ------------------------------------------------------------------ *)
(* BLS12-381. Points come from hash-to-group; the pairing check is    *)
(* e(P+Q,R) = e(P,R) * e(Q,R) via blsMulMl. Distinct-point addition   *)
(* only: like pinned pluc, G1+G1 of equal points is out of scope.     *)
(* ------------------------------------------------------------------ *)

let bls_dst = "\"DST-v1-H2C-B2S-V Test\""
let bls_m1 = "\"bls-message-one\""
let bls_m2 = "\"bls-message-two\""
let bls_inf1 = "0xc0" ^ String.make 94 '0'
let bls_inf2 = "0xc0" ^ String.make 190 '0'

let bls_prelude =
  prelude ("dst: " ^ bls_dst ^ ";\nm1: " ^ bls_m1 ^ ";\nm2: " ^ bls_m2 ^ ";\n")

let test_bls_g1 _ =
  let p =
    progs ~path:"blsg1.karda"
      (bls_prelude
      ^ "p:{[tx;d;r;own]\n  g1: PlutusV3.blsG1Hash[dst; m1]; g2: PlutusV3.blsG1Hash[dst; m2]; "
      ^ "(PlutusV3.blsG1Eq[PlutusV3.blsG1Uncompress[PlutusV3.blsG1Compress[g1]]; g1]) & "
      ^ "(PlutusV3.blsG1Eq[PlutusV3.blsG1Add[g1; g2]; PlutusV3.blsG1Add[g2; g1]]) & "
      ^ "(PlutusV3.blsG1Eq[PlutusV3.blsG1Mul[1; g1]; g1]) & "
      ^ "(PlutusV3.blsG1Eq[PlutusV3.blsG1Mul[2; g1]; PlutusV3.blsG1Mul[2; g1]]) & "
      ^ "(PlutusV3.blsG1Eq[PlutusV3.blsG1Add[g1; PlutusV3.blsG1Neg[g1]]; PlutusV3.blsG1Uncompress["
      ^ bls_inf1 ^ "]]) };\n"
      ^ "validator: PlutusV3.spending[`data; `data; p];\n"
      ^ "PlutusV3.export[`validator; validator];\n")
  in
  check_accept ~label:"bls-g1" p (spend_ctx ());
  (* Negation is nontrivial: [g1 = -g1] is false. *)
  check_reject ~label:"bls-g1/neg"
    (progs ~path:"blsg1-neg.karda"
       (bls_prelude
       ^ "p:{[tx;d;r;own]\n  g1: PlutusV3.blsG1Hash[dst; m1]; (PlutusV3.blsG1Eq[PlutusV3.blsG1Neg[g1]; g1]) };\n"
       ^ "validator: PlutusV3.spending[`data; `data; p];\n"
       ^ "PlutusV3.export[`validator; validator];\n"))
    (spend_ctx ())

let test_bls_g2 _ =
  let p =
    progs ~path:"blsg2.karda"
      (bls_prelude
      ^ "p:{[tx;d;r;own]\n  g2: PlutusV3.blsG2Hash[dst; m1]; h2: PlutusV3.blsG2Hash[dst; m2]; "
      ^ "(PlutusV3.blsG2Eq[PlutusV3.blsG2Uncompress[PlutusV3.blsG2Compress[g2]]; g2]) & "
      ^ "(PlutusV3.blsG2Eq[PlutusV3.blsG2Add[g2; h2]; PlutusV3.blsG2Add[h2; g2]]) & "
      ^ "(PlutusV3.blsG2Eq[PlutusV3.blsG2Mul[1; g2]; g2]) & "
      ^ "(PlutusV3.blsG2Eq[PlutusV3.blsG2Add[g2; PlutusV3.blsG2Neg[g2]]; PlutusV3.blsG2Uncompress["
      ^ bls_inf2 ^ "]]) };\n"
      ^ "validator: PlutusV3.spending[`data; `data; p];\n"
      ^ "PlutusV3.export[`validator; validator];\n")
  in
  check_accept ~label:"bls-g2" p (spend_ctx ())

let test_bls_pairing _ =
  let p =
    progs ~path:"blspair.karda"
      (bls_prelude
      ^ "p:{[tx;d;r;own]\n  g1: PlutusV3.blsG1Hash[dst; m1]; q1: PlutusV3.blsG1Hash[dst; m2]; r2: PlutusV3.blsG2Hash[dst; m1]; "
      ^ "lhs: PlutusV3.blsMillerLoop[PlutusV3.blsG1Add[g1; q1]; r2]; "
      ^ "rhs: PlutusV3.blsMulMl[PlutusV3.blsMillerLoop[g1; r2]; PlutusV3.blsMillerLoop[q1; r2]]; "
      ^ "PlutusV3.blsFinalVerify[lhs; rhs] };\n"
      ^ "validator: PlutusV3.spending[`data; `data; p];\n"
      ^ "PlutusV3.export[`validator; validator];\n")
  in
  check_accept ~label:"bls-pairing" p (spend_ctx ());
  (* Reflexivity control: e(P,Q) verifies against itself. *)
  let ps =
    progs ~path:"blspair-self.karda"
      (bls_prelude
      ^ "p:{[tx;d;r;own]\n  g1: PlutusV3.blsG1Hash[dst; m1]; q2: PlutusV3.blsG2Hash[dst; m2]; "
      ^ "PlutusV3.blsFinalVerify[PlutusV3.blsMillerLoop[g1; q2]; PlutusV3.blsMillerLoop[g1; q2]] };\n"
      ^ "validator: PlutusV3.spending[`data; `data; p];\n"
      ^ "PlutusV3.export[`validator; validator];\n")
  in
  check_accept ~label:"bls-pairing/self" ps (spend_ctx ());
  (* A crossed pairing does not verify. *)
  check_reject ~label:"bls-pairing/crossed"
    (progs ~path:"blspair-bad.karda"
       (bls_prelude
       ^ "p:{[tx;d;r;own]\n  g1: PlutusV3.blsG1Hash[dst; m1]; q1: PlutusV3.blsG1Hash[dst; m2]; r2: PlutusV3.blsG2Hash[dst; m1]; s2: PlutusV3.blsG2Hash[dst; m2]; "
       ^ "PlutusV3.blsFinalVerify[PlutusV3.blsMillerLoop[g1; r2]; PlutusV3.blsMillerLoop[q1; s2]] };\n"
       ^ "validator: PlutusV3.spending[`data; `data; p];\n"
       ^ "PlutusV3.export[`validator; validator];\n"))
    (spend_ctx ())

let test_bls_gates _ =
  (* Pairing results compare only through blsFinalVerify. *)
  let d =
    compile_error ~path:"ml-eq.karda"
      (bls_prelude
      ^ "p:{[tx;d;r;own]\n  g1: PlutusV3.blsG1Hash[dst; m1]; h2: PlutusV3.blsG2Hash[dst; m1]; "
      ^ "m: PlutusV3.blsMillerLoop[g1; h2]; m = m };\n"
      ^ "validator: PlutusV3.spending[`data; `data; p];\n"
      ^ "PlutusV3.export[`validator; validator];\n")
  in
  assert_equal ~msg:"mlresult-eq" ~printer:Fun.id "KARD-E1020" d.D.code

let suite =
  "karda_wave3d"
  >::: [ "datums" >:: test_datums;
         "out-datum-hash" >:: test_out_datum_hash;
         "redeemers" >:: test_redeemers;
         "votes-map" >:: test_votes_map;
         "mintdata" >:: test_mintdata;
         "out-value" >:: test_out_value;
         "governance" >:: test_governance;
         "validity" >:: test_validity;
         "int-bytes" >:: test_int_bytes;
         "shift-rotate-bit" >:: test_shift_rotate_bit;
         "write-bits" >:: test_write_bits;
         "popcnt-ffs" >:: test_popcnt_ffs;
         "replicate-byte" >:: test_replicate_byte;
         "ripemd-expmod" >:: test_ripemd_expmod;
         "data-roundtrip" >:: test_data_roundtrip;
         "data-scalars" >:: test_data_scalars;
         "data-list-fold" >:: test_data_list_fold;
         "mapdata-roundtrip" >:: test_mapdata_roundtrip;
         "bls-g1" >:: test_bls_g1;
         "bls-g2" >:: test_bls_g2;
         "bls-pairing" >:: test_bls_pairing;
         "bls-gates" >:: test_bls_gates ]

let () = run_test_tt_main suite
