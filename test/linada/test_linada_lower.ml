(** LinAda Wave 2 gates: [Eval_reference == pluc] across all five
    reference contracts, the 32 SPADA shootout vectors (vesting 9 +
    escrow 13 + minting 10 from [shootout_vectors.json]), Hydra DOOM
    payout vectors, deep-ingress guards (records/variants/Option/
    List/Map/unread fields), honest settlement primitives
    ([settle_to_tagged]/[settle_to_single_input]/[continue_state]),
    mint sidecar round-trip through pluc, Source Map v3, and CLI
    subprocess smoke tests. *)
open OUnit2
module D = Cabol_backend.Diagnostic
module U = Cabol_uplc.Uplc_ast
module Pluc = Cabol_backend.Pluc_process
module L = Cabol_linada.Linada
module IR = Cabol_backend.Cardano_ir

let root =
  let rec up dir n =
    if n = 0 then Sys.getcwd ()
    else if Sys.file_exists (Filename.concat dir "dune-project") then dir
    else up (Filename.dirname dir) (n - 1)
  in
  up (Sys.getcwd ()) 8

let read_file path = In_channel.with_open_bin path In_channel.input_all

let example_path name =
  let p1 = Filename.concat root ("examples/linada/" ^ name) in
  let p2 = Filename.concat root ("examples/hydra_doom/" ^ name) in
  if Sys.file_exists p1 then p1 else p2

let uB s = U.B s
let uI n = U.I (Z.of_int n)
let uC tag fs = (U.Constr (Z.of_int tag, fs) : U.data)
let uL xs = U.DataList xs
let uM kvs = U.Map kvs
let just d = uC 0 [ d ]
let nothing = uC 1 []

let seller_b = Bytes.make 28 'S'
let buyer_b = Bytes.make 28 'B'
let policy_b = Bytes.make 28 'P'
let script_h = Bytes.make 28 'H'
let txid_b = Bytes.make 32 'T'

let addr_pkh pkh = uC 0 [ uC 0 [ uB pkh ]; uC 1 [] ]
let addr_script h = uC 0 [ uC 1 [ uB h ]; uC 1 [] ]

let value lovelace assets =
  let ada = (uB Bytes.empty, U.Map [ (uB Bytes.empty, uI lovelace) ]) in
  let assets_m =
    List.map (fun (pol, tok, q) -> (uB pol, U.Map [ (uB tok, uI q) ])) assets
  in
  U.Map (if lovelace = 0 then assets_m else ada :: assets_m)

let txout addr lovelace assets datum =
  let datum_f = match datum with None -> uC 0 [] | Some d -> uC 2 [ d ] in
  uC 0 [ addr; value lovelace assets; datum_f; uC 1 [] ]

let txin ref_idx out = uC 0 [ uC 0 [ uB txid_b; uI ref_idx ]; out ]

let bound ext closed = uC 0 [ ext; uC (if closed then 1 else 0) [] ]
let neginf = uC 0 []
let posinf = uC 2 []
let finite t = uC 1 [ uI t ]
let interval lb ub = uC 0 [ lb; ub ]

let txinfo ?(mint = U.Map []) ~inputs ~outputs ~range ~sigs () =
  uC 0
    [ uL inputs; uL []; uL outputs; uI 1; mint; uL []; uM []; range;
      uL (List.map (fun s -> uB s) sigs); uM []; uM []; uB txid_b;
      uM []; uL []; nothing; nothing ]

let spent_ref = uC 0 [ uB txid_b; uI 0 ]
let scriptinfo_spending datum = uC 1 [ spent_ref; just datum ]
let scriptinfo_minting = uC 0 [ uB policy_b ]

let ctx ~inputs ~outputs ~range ~sigs ~redeemer ~si ?(mint = U.Map []) () =
  uC 0 [ txinfo ~mint ~inputs ~outputs ~range ~sigs (); redeemer; si ]

let own_input lov assets = txin 0 (txout (addr_script script_h) lov assets None)
let full_range = interval (bound neginf true) (bound posinf true)

let includes hay needle =
  let n = String.length needle and h = String.length hay in
  let rec go i =
    if i + n > h then false
    else if String.sub hay i n = needle then true
    else go (i + 1)
  in
  go 0

let pluc_run ~label program datas =
  assert_bool (label ^ ": pluc is required")
    (Sys.command "command -v pluc >/dev/null 2>&1" = 0);
  let arg_flags =
    List.concat_map (fun d -> [ "--arg"; Pluc.data_constant d ]) datas
  in
  match
    Pluc.with_temp_files ~prefix:"linada_" (fun input _output ->
        match Pluc.try_write_text input program with
        | Error message -> Error message
        | Ok () ->
            let argv = Array.of_list ([ "pluc" ] @ arg_flags @ [ input ]) in
            (match
               Pluc.run_contained ~program:"pluc" ~argv
                 ~environment:(Unix.environment ()) ~cwd:(Sys.getcwd ())
                 ~stdin:Pluc.Dev_null_stdin ~wall_seconds:30.0
                 ~term_grace_seconds:0.25 ~kill_grace_seconds:0.5
                 ~output_bytes:Pluc.max_output_bytes
             with
             | Error failure -> Error (Pluc.contained_failure_message failure)
             | Ok result -> Ok result))
  with
  | Error message -> assert_failure (label ^ ": " ^ message)
  | Ok result -> result

let pluc_blob r = Bytes.to_string r.Pluc.stdout ^ Bytes.to_string r.Pluc.stderr

let pluc_accepts ~label program data =
  let r = pluc_run ~label program [ data ] in
  let out = pluc_blob r in
  r.Pluc.status = Pluc.Exited 0 && includes out "(con unit ())"

let compile_src ?params_sidecar ?level ~path source =
  match
    L.compile_source ?requested_optimization:level ?params_sidecar ~path source
  with
  | Error ds ->
      assert_failure
        (Printf.sprintf "compile %s failed: %s" path
           (String.concat "; " (List.map D.to_string ds)))
  | Ok outcome -> (
      match outcome.Cabol_backend.Compile.artifacts with
      | Some a -> a
      | None -> assert_failure ("compile " ^ path ^ " produced no artifacts"))

let compile_file ?params_sidecar name =
  let path = example_path name in
  compile_src ?params_sidecar ~path (read_file path)

let eval_accepts arts data =
  Cabol_backend.Eval_reference.is_unit_success
    (Cabol_backend.Eval_reference.evaluate_validator_with_data arts data)

let check_case ~label arts program ~data ~accept =
  let ev = eval_accepts arts data in
  assert_bool (label ^ ": Eval_reference verdict") (ev = accept);
  let pl = pluc_accepts ~label program data in
  assert_bool
    (Printf.sprintf "%s: pluc verdict (Eval_reference=%b expected=%b)" label ev
       accept)
    (pl = accept)

let pay pkh amt = txout (addr_pkh pkh) amt [] None

(* ---------- per-contract vectors ---------- *)

let vesting_cases () =
  let ben = Bytes.make 28 'V' in
  let datum deadline = uC 0 [ uB ben; uI deadline ] in
  let mk ~deadline ~sigs ~lower =
    ctx ~inputs:[ own_input 0 [] ] ~outputs:[] ~sigs
      ~range:(interval (bound (finite lower) true) (bound posinf true))
      ~redeemer:(uC 0 []) ~si:(scriptinfo_spending (datum deadline)) ()
  in
  [ ("accept-signed-after", mk ~deadline:1000 ~sigs:[ ben ] ~lower:1001, true);
    ("reject-deadline-equal", mk ~deadline:1000 ~sigs:[ ben ] ~lower:1000, false);
    ("reject-unsigned", mk ~deadline:1000 ~sigs:[] ~lower:1001, false);
    ("reject-wrong-signer", mk ~deadline:1000 ~sigs:[ seller_b ] ~lower:1001, false) ]

let escrow_cases () =
  let datum price = uC 0 [ uB buyer_b; uB seller_b; uI price ] in
  let mk ~redeemer ~sigs ~outs =
    ctx ~inputs:[ own_input 5 [] ] ~outputs:outs ~sigs ~range:full_range
      ~redeemer ~si:(scriptinfo_spending (datum 2_000_000)) ()
  in
  [ ("release-accept",
     mk ~redeemer:(uC 0 []) ~sigs:[ buyer_b ] ~outs:[ pay seller_b 2_000_000 ], true);
    ("release-split-outputs",
     mk ~redeemer:(uC 0 []) ~sigs:[ buyer_b ]
       ~outs:[ pay seller_b 1_000_000; pay seller_b 1_000_000 ], true);
    ("release-underpaid",
     mk ~redeemer:(uC 0 []) ~sigs:[ buyer_b ] ~outs:[ pay seller_b 1_999_999 ], false);
    ("release-unsigned",
     mk ~redeemer:(uC 0 []) ~sigs:[ seller_b ] ~outs:[ pay seller_b 2_000_000 ], false);
    ("release-wrong-payee",
     mk ~redeemer:(uC 0 []) ~sigs:[ buyer_b ] ~outs:[ pay buyer_b 2_000_000 ], false);
    ("refund-accept",
     mk ~redeemer:(uC 1 []) ~sigs:[ seller_b ] ~outs:[ pay buyer_b 2_000_000 ], true);
    ("refund-unsigned",
     mk ~redeemer:(uC 1 []) ~sigs:[ buyer_b ] ~outs:[ pay buyer_b 2_000_000 ], false);
    ("release-pkh-change-plus-pay",
     mk ~redeemer:(uC 0 []) ~sigs:[ buyer_b ]
       ~outs:[ pay buyer_b 12345; pay seller_b 2_000_000 ], true) ]

let treasury_cases () =
  let fee_t = Bytes.make 28 'F' in
  let datum pot = uC 0 [ uI pot; uB fee_t; uB seller_b ] in
  let mk ~redeemer ~sigs ~outs ~range =
    ctx ~inputs:[ own_input 0 [] ] ~outputs:outs ~sigs ~range
      ~redeemer ~si:(scriptinfo_spending (datum 1_000_000)) ()
  in
  let after t = interval (bound (finite t) true) (bound posinf true) in
  [ ("release-accept",
     mk ~redeemer:(uC 0 [ uI 500 ]) ~sigs:[ seller_b ]
       ~outs:[ pay seller_b 950_000 ] ~range:full_range, true);
    ("release-underpaid",
     mk ~redeemer:(uC 0 [ uI 500 ]) ~sigs:[ seller_b ]
       ~outs:[ pay seller_b 900_000 ] ~range:full_range, false);
    ("release-unsigned",
     mk ~redeemer:(uC 0 [ uI 500 ]) ~sigs:[] ~outs:[ pay seller_b 950_000 ]
       ~range:full_range, false);
    ("refund-accept",
     mk ~redeemer:(uC 1 [ uI 5000 ]) ~sigs:[ fee_t; seller_b ] ~outs:[]
       ~range:(after 5001), true);
    ("refund-too-early",
     mk ~redeemer:(uC 1 [ uI 5000 ]) ~sigs:[ fee_t; seller_b ] ~outs:[]
       ~range:(after 5000), false);
    ("release-fee-out-of-range",
     mk ~redeemer:(uC 0 [ uI 10001 ]) ~sigs:[ seller_b ]
       ~outs:[ pay seller_b 0 ] ~range:full_range, false);
    ("release-fee-negative",
     mk ~redeemer:(uC 0 [ uI (-1) ]) ~sigs:[ seller_b ]
       ~outs:[ pay seller_b 0 ] ~range:full_range, false) ]

let payout_cases () =
  let p1 = Bytes.make 28 '1' and p2 = Bytes.make 28 '2' in
  let winner = Bytes.make 28 'W' in
  let datum state =
    uC 0
      [ uB (Bytes.make 8 'M'); uB (Bytes.make 9 'w'); uB p1; uB p2;
        uI 3_000_000; uC state []; uI 7; uB (Bytes.make 4 'h') ]
  in
  let mk ~redeemer ~sigs ~outs ~state =
    ctx ~inputs:[ own_input 0 [] ] ~outputs:outs ~sigs ~range:full_range
      ~redeemer ~si:(scriptinfo_spending (datum state)) ()
  in
  [ ("settle-accept",
     mk ~redeemer:(uC 2 [ uB winner; uI 2_700_000; uI 300_000 ])
       ~sigs:[ winner ] ~outs:[ pay winner 2_700_000 ] ~state:2, true);
    ("settle-bad-sum",
     mk ~redeemer:(uC 2 [ uB winner; uI 2_700_000; uI 100_000 ])
       ~sigs:[ winner ] ~outs:[ pay winner 2_700_000 ] ~state:2, false);
    ("settle-unsigned",
     mk ~redeemer:(uC 2 [ uB winner; uI 2_700_000; uI 300_000 ])
       ~sigs:[ p1 ] ~outs:[ pay winner 2_700_000 ] ~state:2, false);
    ("abort-player1",
     mk ~redeemer:(uC 3 []) ~sigs:[ p1 ] ~outs:[] ~state:2, true);
    ("abort-player2",
     mk ~redeemer:(uC 3 []) ~sigs:[ p2 ] ~outs:[] ~state:2, true);
    ("abort-unsigned",
     mk ~redeemer:(uC 3 []) ~sigs:[ winner ] ~outs:[] ~state:2, false);
    ("not-active",
     mk ~redeemer:(uC 3 []) ~sigs:[ p1 ] ~outs:[] ~state:0, false);
    ("start-match-rejected-here",
     mk ~redeemer:(uC 0 [ uB (Bytes.make 9 'w') ]) ~sigs:[ p1 ] ~outs:[] ~state:2,
     false) ]

let rec test_compile_all _ =
  List.iter
    (fun name -> ignore (compile_file name))
    [ "vesting.lina"; "escrow.lina"; "treasury_split.lina";
      "payout_invariants.lina" ];
  ignore
    (compile_file ~params_sidecar:("mint.json", mint_sidecar_text ())
       "mint_policy.lina")

and mint_sidecar_text () =
  let owner_hex =
    let b = Buffer.create 64 in
    Buffer.add_string b "581c";
    for _ = 1 to 28 do Buffer.add_string b "0a" done;
    Buffer.contents b
  in
  Printf.sprintf
    {|{"params":[{"name":"owner","data":"%s"},{"name":"supply_cap","data":"1864"}]}|}
    owner_hex

let test_vectors _ =
  let check_file name cases =
    let arts = compile_file name in
    List.iter
      (fun (label, data, accept) ->
        check_case ~label:(name ^ " " ^ label) arts arts.uplc_text ~data ~accept)
      cases
  in
  check_file "vesting.lina" (vesting_cases ());
  check_file "escrow.lina" (escrow_cases ());
  check_file "treasury_split.lina" (treasury_cases ());
  check_file "payout_invariants.lina" (payout_cases ())

let test_mint_sidecar _ =
  let arts =
    compile_file ~params_sidecar:("mint.json", mint_sidecar_text ())
      "mint_policy.lina"
  in
  let owner = Bytes.make 28 '\x0a' in
  let lina = Bytes.of_string "LINA" in
  let evil = Bytes.of_string "EVIL" in
  let mintmap entries =
    U.Map
      (List.map
         (fun (pol, tok, q) -> (uB pol, U.Map [ (uB tok, uI q) ]))
         entries)
  in
  let mk ~redeemer ~sigs ~mint =
    ctx ~inputs:[ own_input 0 [] ] ~outputs:[] ~sigs ~range:full_range
      ~redeemer ~si:scriptinfo_minting ~mint ()
  in
  let cases =
    [ ("mint-accept",
       mk ~redeemer:(uC 0 [ uI 5 ]) ~sigs:[ owner ]
         ~mint:(mintmap [ (policy_b, lina, 5) ]), true);
      ("mint-wrong-token",
       mk ~redeemer:(uC 0 [ uI 5 ]) ~sigs:[ owner ]
         ~mint:(mintmap [ (policy_b, evil, 5) ]), false);
      ("mint-extra-token",
       mk ~redeemer:(uC 0 [ uI 5 ]) ~sigs:[ owner ]
         ~mint:(mintmap [ (policy_b, lina, 5); (policy_b, evil, 1) ]), false);
      ("mint-qty-mismatch",
       mk ~redeemer:(uC 0 [ uI 5 ]) ~sigs:[ owner ]
         ~mint:(mintmap [ (policy_b, lina, 3) ]), false);
      ("mint-over-cap",
       mk ~redeemer:(uC 0 [ uI 101 ]) ~sigs:[ owner ]
         ~mint:(mintmap [ (policy_b, lina, 101) ]), false);
      ("mint-unsigned",
       mk ~redeemer:(uC 0 [ uI 5 ]) ~sigs:[]
         ~mint:(mintmap [ (policy_b, lina, 5) ]), false);
      ("burn-accept",
       mk ~redeemer:(uC 1 [ uI (-3) ]) ~sigs:[ owner ]
         ~mint:(mintmap [ (policy_b, lina, -3) ]), true);
      ("burn-while-minting",
       mk ~redeemer:(uC 1 [ uI (-1) ]) ~sigs:[ owner ]
         ~mint:(mintmap [ (policy_b, lina, 5) ]), false);
      ("burn-none",
       mk ~redeemer:(uC 1 [ uI (-1) ]) ~sigs:[ owner ] ~mint:(U.Map []), false) ]
  in
  List.iter
    (fun (label, data, accept) ->
      check_case ~label:("mint_policy.lina " ^ label) arts arts.uplc_text ~data
        ~accept)
    cases;
  (* bad sidecar name is a hard compile error *)
  (match
     L.compile_source
       ~params_sidecar:
         ("bad.json", {|{"params":[{"name":"nope","data":"182a"}]}|})
       ~path:"mint_policy.lina"
       (read_file (example_path "mint_policy.lina"))
   with
  | Ok _ -> assert_failure "bad sidecar name accepted"
  | Error ds ->
      assert_bool "bad sidecar diagnostics"
        (List.exists
           (fun d -> includes d.D.message "nope" || includes d.D.code "PARAM")
           ds))

let test_deep_ingress _ =
  (* unread short fee_target on Release must still reject *)
  let fee_tshort = Bytes.make 10 'F' in
  let datum = uC 0 [ uI 1_000_000; uB fee_tshort; uB seller_b ] in
  let data =
    ctx ~inputs:[ own_input 0 [] ] ~outputs:[ pay seller_b 950_000 ]
      ~sigs:[ seller_b ] ~range:full_range ~redeemer:(uC 0 [ uI 500 ])
      ~si:(scriptinfo_spending datum) ()
  in
  let arts = compile_file "treasury_split.lina" in
  check_case ~label:"deep-ingress unread short hash" arts arts.uplc_text ~data
    ~accept:false;
  (* lovelace above the 45e15 ingress cap *)
  let big_datum = uC 0 [ uB buyer_b; uB seller_b; U.I (Z.of_string "45000000000000001") ] in
  let data2 =
    ctx ~inputs:[ own_input 5 [] ] ~outputs:[ pay seller_b 2_000_000 ]
      ~sigs:[ buyer_b ] ~range:full_range ~redeemer:(uC 0 [])
      ~si:(scriptinfo_spending big_datum) ()
  in
  let arts2 = compile_file "escrow.lina" in
  check_case ~label:"deep-ingress lovelace overflow" arts2 arts2.uplc_text
    ~data:data2 ~accept:false;
  (* short Pkh inside a variant arm field (winner_pkh) *)
  let p1 = Bytes.make 28 '1' and p2 = Bytes.make 28 '2' in
  let hdatum =
    uC 0
      [ uB (Bytes.make 8 'M'); uB (Bytes.make 9 'w'); uB p1; uB p2;
        uI 3_000_000; uC 2 []; uI 7; uB (Bytes.make 4 'h') ]
  in
  let data3 =
    ctx ~inputs:[ own_input 0 [] ] ~outputs:[ pay (Bytes.make 28 'W') 2_700_000 ]
      ~sigs:[ Bytes.make 10 'W' ] ~range:full_range
      ~redeemer:(uC 2 [ uB (Bytes.make 10 'W'); uI 2_700_000; uI 300_000 ])
      ~si:(scriptinfo_spending hdatum) ()
  in
  let arts3 = compile_file "payout_invariants.lina" in
  check_case ~label:"deep-ingress variant Pkh" arts3 arts3.uplc_text ~data:data3
    ~accept:false

let containers_src =
  {|validator Cont {
  datum record D @0 { beneficiary: Pkh, maybe: Option<Pkh>, items: List<Bps>, prices: Map<Pkh, Lovelace> }
  redeemer opaque R;
  spending validate(own: OwnInput, datum: D, redeemer: R) -> Bool {
    settle_lovelace(own, datum.beneficiary, 0);
    return true;
  }
}|}

let test_container_guards _ =
  let arts = compile_src ~path:"cont.lina" containers_src in
  let ben2 = Bytes.make 28 'Q' in
  let mk ~maybe ~items ~prices =
    let datum =
      uC 0 [ uB buyer_b; maybe; uL items; uM prices ]
    in
    ctx ~inputs:[ own_input 0 [] ] ~outputs:[] ~sigs:[] ~range:full_range
      ~redeemer:(uC 0 []) ~si:(scriptinfo_spending datum) ()
  in
  let cases =
    [ ("containers-ok",
       mk ~maybe:(just (uB ben2)) ~items:[ uI 500 ]
         ~prices:[ (uB ben2, uI 100) ], true);
      ("option-none-ok",
       mk ~maybe:nothing ~items:[] ~prices:[], true);
      ("option-bad-pkh",
       mk ~maybe:(just (uB (Bytes.make 10 'x'))) ~items:[]
         ~prices:[], false);
      ("list-bad-bps",
       mk ~maybe:nothing ~items:[ uI 10001 ] ~prices:[], false);
      ("map-bad-lovelace",
       mk ~maybe:nothing ~items:[] ~prices:[ (uB ben2, uI (-1)) ], false);
      ("map-bad-key",
       mk ~maybe:nothing ~items:[]
         ~prices:[ (uB (Bytes.make 3 'k'), uI 100) ], false) ]
  in
  List.iter
    (fun (label, data, accept) ->
      check_case ~label:("containers " ^ label) arts arts.uplc_text ~data ~accept)
    cases

let tagged_src =
  {|validator Tagged {
  datum record D @0 { beneficiary: Pkh }
  redeemer opaque R;
  spending validate(own: OwnInput, datum: D, redeemer: R) -> Bool {
    settle_to_tagged(own, datum.beneficiary, 1000);
    return true;
  }
}|}

let single_src =
  {|validator Single {
  datum record D @0 { beneficiary: Pkh }
  redeemer opaque R;
  spending validate(own: OwnInput, datum: D, redeemer: R) -> Bool {
    settle_to_single_input(own, datum.beneficiary, 1000);
    return true;
  }
}|}

let test_settlement_primitives _ =
  let ben = Bytes.make 28 'V' in
  let datum = uC 0 [ uB ben ] in
  let mk ~inputs ~outs =
    ctx ~inputs ~outputs:outs ~sigs:[] ~range:full_range
      ~redeemer:(uC 0 []) ~si:(scriptinfo_spending datum) ()
  in
  let arts = compile_src ~path:"tagged.lina" tagged_src in
  let tagged_out amt d = txout (addr_pkh ben) amt [] (Some d) in
  let cases =
    [ ("tagged-accept",
       mk ~inputs:[ own_input 5 [] ] ~outs:[ tagged_out 2000 spent_ref ], true);
      ("tagged-pkh-change-first",
       mk ~inputs:[ own_input 5 [] ]
         ~outs:[ pay ben 777; tagged_out 2000 spent_ref ], true);
      ("tagged-wrong-ref",
       mk ~inputs:[ own_input 5 [] ]
         ~outs:[ tagged_out 2000 (uC 0 [ uB txid_b; uI 9 ]) ], false);
      ("tagged-no-inline-datum",
       mk ~inputs:[ own_input 5 [] ] ~outs:[ pay ben 2000 ], false);
      ("tagged-underpaid",
       mk ~inputs:[ own_input 5 [] ] ~outs:[ tagged_out 500 spent_ref ], false) ]
  in
  List.iter
    (fun (label, data, accept) ->
      check_case ~label:("tagged " ^ label) arts arts.uplc_text ~data ~accept)
    cases;
  let arts1 = compile_src ~path:"single.lina" single_src in
  let other_script =
    txin 1 (txout (addr_script script_h) 5 [] None)
  in
  let cases1 =
    [ ("single-accept",
       mk ~inputs:[ own_input 5 [] ] ~outs:[ pay ben 2000 ], true);
      ("single-two-script-inputs",
       mk ~inputs:[ own_input 5 []; other_script ] ~outs:[ pay ben 2000 ],
       false) ]
  in
  List.iter
    (fun (label, data, accept) ->
      check_case ~label:("single " ^ label) arts1 arts1.uplc_text ~data ~accept)
    cases1

let continue_src =
  {|validator Cont {
  datum record D @0 { policy: PolicyId, n: Int }
  redeemer variant Go { Go @0 }
  spending validate(own: OwnInput, datum: D, redeemer: Go) -> Bool {
    continue_state(own, datum.policy, "NFT", datum);
    return true;
  }
}|}

let test_continue_state _ =
  let arts = compile_src ~path:"cont.lina" continue_src in
  let nft = Bytes.of_string "NFT" in
  let datumd = uC 0 [ uB policy_b; uI 7 ] in
  let own_with_nft =
    txin 0 (txout (addr_script script_h) 2_000_000 [ (policy_b, nft, 1) ] None)
  in
  let continuing amt d =
    txout (addr_script script_h) amt [ (policy_b, nft, 1) ] (Some d)
  in
  let mintmap q = U.Map [ (uB policy_b, U.Map [ (uB nft, uI q) ]) ] in
  let mk ~inputs ~outs ?(mint = U.Map []) () =
    ctx ~inputs ~outputs:outs ~sigs:[] ~range:full_range
      ~redeemer:(uC 0 []) ~si:(scriptinfo_spending datumd) ~mint ()
  in
  let cases =
    [ ("continue-accept-pkh-change-first",
       mk ~inputs:[ own_with_nft ]
         ~outs:[ pay seller_b 999; continuing 1_500_000 datumd ] (), true);
      ("continue-no-continuing-output",
       mk ~inputs:[ own_with_nft ] ~outs:[ pay seller_b 999 ] (), false);
      ("continue-wrong-datum",
       mk ~inputs:[ own_with_nft ]
         ~outs:[ continuing 1_500_000 (uC 0 [ uB policy_b; uI 8 ]) ] (), false);
      ("continue-own-missing-nft",
       mk ~inputs:[ own_input 2_000_000 [] ]
         ~outs:[ continuing 1_500_000 datumd ] (), false);
      ("continue-output-missing-nft",
       mk ~inputs:[ own_with_nft ]
         ~outs:
           [ txout (addr_pkh seller_b) 1_000_000 [ (policy_b, nft, 1) ] None;
             txout (addr_script script_h) 1_000_000 [] (Some datumd) ] (),
       false);
      ("continue-burn-collapse-blocked",
       mk ~inputs:[ own_with_nft ] ~outs:[ continuing 1_500_000 datumd ]
         ~mint:(mintmap (-1)) (), false) ]
  in
  List.iter
    (fun (label, data, accept) ->
      check_case ~label:("continue " ^ label) arts arts.uplc_text ~data ~accept)
    cases

(* ---------- shootout JSON replay (32 vectors) ---------- *)

let bytes_of_hex_str s =
  let n = String.length s / 2 in
  let b = Bytes.create n in
  let v c =
    match c with
    | '0'..'9' -> Char.code c - Char.code '0'
    | 'a'..'f' -> 10 + Char.code c - Char.code 'a'
    | 'A'..'F' -> 10 + Char.code c - Char.code 'A'
    | _ -> 0
  in
  for i = 0 to n - 1 do
    Bytes.set b i (Char.chr ((v s.[2 * i] * 16) + v s.[(2 * i) + 1]))
  done;
  b

let rec data_of_json (j : Yojson.Safe.t) : U.data =
  match j with
  | `Assoc fields ->
      let get k = List.assoc k fields in
      if List.mem_assoc "constr" fields then
        let tag =
          match get "constr" with `Int n -> n | _ -> 0
        in
        let fs =
          match get "fields" with
          | `List xs -> List.map data_of_json xs
          | _ -> []
        in
        U.Constr (Z.of_int tag, fs)
      else if List.mem_assoc "bytes" fields then
        (match get "bytes" with
        | `String s -> U.B (bytes_of_hex_str s)
        | _ -> U.B Bytes.empty)
      else if List.mem_assoc "int" fields then
        (match get "int" with
        | `String s -> U.I (Z.of_string s)
        | `Int n -> U.I (Z.of_int n)
        | _ -> U.I Z.zero)
      else if List.mem_assoc "list" fields then
        (match get "list" with
        | `List xs -> U.DataList (List.map data_of_json xs)
        | _ -> U.DataList [])
      else if List.mem_assoc "map" fields then
        (match get "map" with
        | `List kvs ->
            U.Map
              (List.map
                 (function
                   | `List [ k; v ] -> (data_of_json k, data_of_json v)
                   | _ -> (U.I Z.zero, U.I Z.zero))
                 kvs)
        | _ -> U.Map [])
      else U.I Z.zero
  | _ -> U.I Z.zero

(* NOTE (M4): this inline source is the SPADA shootout minting ABI
   (opaque redeemer, "TKN", qty 1); examples/linada/mint_policy.lina
   deliberately follows the LinAda blueprint instead (Mint/Burn
   variant, "LINA", supply_cap param), so the 32-vector replay must
   compile this inline twin rather than the shipped example. *)
let shootout_mint_src =
  {|validator ShootoutMint {
  params { owner: Pkh }
  redeemer opaque R;
  minting policy(auth: MintAuth, redeemer: R) -> Bool {
    require(tx.signed_by(owner));
    mint_single_token(auth, "TKN", 1);
    return true;
  }
}|}

let shootout_mint_sidecar =
  let b = Buffer.create 64 in
  Buffer.add_string b "581c";
  for _ = 1 to 28 do Buffer.add_string b "0a" done;
  ( "shootout-mint.json",
    Printf.sprintf {|{"params":[{"name":"owner","data":"%s"}]}|}
      (Buffer.contents b) )

let test_shootout _ =
  let json_path =
    Filename.concat root "test/spada/shootout_vectors.json"
  in
  let doc = Yojson.Safe.from_string (read_file json_path) in
  let by_name name =
    match doc with
    | `Assoc fields -> (
        match List.assoc_opt name fields with Some v -> v | None -> `List [])
    | _ -> `List []
  in
  let vest = compile_file "vesting.lina" in
  let escr = compile_file "escrow.lina" in
  let mint =
    compile_src ~params_sidecar:shootout_mint_sidecar
      ~path:"shootout-mint.lina" shootout_mint_src
  in
  let replay label arts contract =
    (match by_name contract with
    | `List vectors ->
        assert_bool (label ^ ": vector count > 0") (vectors <> []);
        List.iter
          (fun v ->
            match v with
            | `Assoc fields ->
                let name =
                  match List.assoc "name" fields with
                  | `String s -> s
                  | _ -> "?"
                in
                let accept =
                  match List.assoc "accept" fields with
                  | `Bool b -> b
                  | _ -> false
                in
                let data = data_of_json (List.assoc "context" fields) in
                check_case ~label:(contract ^ "/" ^ name) arts arts.uplc_text
                  ~data ~accept
            | _ -> ())
          vectors
    | _ -> ())
  in
  replay "vesting" vest "vesting";
  replay "escrow" escr "escrow";
  replay "minting" mint "minting"

let test_source_map _ =
  let outcome =
    match
      L.compile_source ~path:(example_path "vesting.lina")
        (read_file (example_path "vesting.lina"))
    with
    | Ok o -> o
    | Error ds ->
        assert_failure (String.concat "; " (List.map D.to_string ds))
  in
  let arts =
    match outcome.Cabol_backend.Compile.artifacts with
    | Some a -> a
    | None -> assert_failure "no artifacts"
  in
  (match arts.Cabol_backend.Backend_artifacts.source_map_v3 with
  | None -> assert_failure "source_map_v3 missing (emit_source_map must be on)"
  | Some sm ->
      let j = Yojson.Safe.from_string sm in
      (match j with
      | `Assoc fields ->
          assert_bool "sourcemap version 3"
            (match List.assoc_opt "version" fields with Some (`Int 3) -> true | _ -> false);
          assert_bool "sourcemap mappings present"
            (match List.assoc_opt "mappings" fields with
            | Some (`String s) -> String.length s > 0
            | _ -> false);
          assert_bool "sourcemap sources vesting"
            (match List.assoc_opt "sources" fields with
            | Some (`List xs) ->
                List.exists
                  (function `String s -> includes s "vesting" | _ -> false)
                  xs
            | _ -> false)
      | _ -> assert_failure "sourcemap is not an object"))

let linada_exe () =
  let c1 =
    Filename.concat root "_build/default/src/linada/linada_main.exe"
  in
  if Sys.file_exists c1 then Some c1
  else begin
    let c2 = Filename.concat (Sys.getcwd ()) "../../src/linada/linada_main.exe" in
    if Sys.file_exists c2 then Some c2 else None
  end

let run_cli args =
  match linada_exe () with
  | None -> assert_failure "linada_main.exe not found for CLI smoke"
  | Some exe ->
      let out = Filename.temp_file "linada_cli" ".out" in
      let cmd =
        String.concat " "
          ([ exe ] @ args @ [ ">"; out; "2>&1" ])
      in
      let code = Sys.command cmd in
      let text =
        try read_file out with _ -> ""
      in
      ignore (Sys.remove out);
      (code, text)

let test_cli _ =
  let (code, text) = run_cli [ "--version" ] in
  assert_equal ~msg:"--version exit" 0 code;
  assert_bool "--version text" (includes text "linada 0.9.1");
  let (code, _) =
    run_cli [ "check"; example_path "escrow.lina" ]
  in
  assert_equal ~msg:"check escrow exit" 0 code;
  let (code, text) = run_cli [ "compile"; example_path "escrow.lina"; "-O9" ] in
  assert_bool "bad -O9 rejected nonzero" (code <> 0);
  assert_bool "bad -O9 message" (includes text "invalid optimization");
  let out = Filename.temp_file "linada_cli" ".json" in
  let (code, _) =
    run_cli
      [
        "compile"; example_path "escrow.lina"; "--emit-flat"; "--json";
        "-o"; out;
      ]
  in
  assert_equal ~msg:"compile --json --emit-flat exit" 0 code;
  let text = read_file out in
  ignore (Sys.remove out);
  let j = Yojson.Safe.from_string text in
  assert_bool "flat_hex present"
    (match j with
    | `Assoc fields ->
        (match List.assoc_opt "flat_hex" fields with
        | Some (`String s) -> String.length s > 0
        | _ -> false)
    | _ -> false);
  (* Non-JSON --emit-flat writes raw Flat bytes (not hex text): its
     length is exactly half the flat_hex length. *)
  let out_flat = Filename.temp_file "linada_cli_flat" ".flat" in
  let (code, _) =
    run_cli
      [ "compile"; example_path "escrow.lina"; "--emit-flat"; "-o"; out_flat ]
  in
  assert_equal ~msg:"compile raw --emit-flat exit" 0 code;
  let raw_len = String.length (read_file out_flat) in
  ignore (Sys.remove out_flat);
  let hex_len =
    match j with
    | `Assoc fields -> (
        match List.assoc_opt "flat_hex" fields with
        | Some (`String s) -> String.length s
        | _ -> 0)
    | _ -> 0
  in
  assert_equal ~msg:"raw flat bytes = flat_hex/2" (hex_len / 2) raw_len;
  assert_bool "raw flat length is even hex/2 (not 2n+1 hex text)"
    (raw_len * 2 = hex_len);
  (* cost verb parity with the other family CLIs. *)
  let (code, text) = run_cli [ "cost"; example_path "vesting.lina" ] in
  assert_equal ~msg:"cost vesting exit" 0 code;
  assert_bool "cost prints flat_bytes" (includes text "flat_bytes");
  let (code, _) = run_cli [ "ir"; example_path "vesting.lina" ] in
  assert_equal ~msg:"ir exit" 0 code;
  (* M1: check --json emits a JSON verdict *)
  let (code, text) = run_cli [ "check"; example_path "escrow.lina"; "--json" ] in
  assert_equal ~msg:"check --json exit" 0 code;
  assert_bool "check --json ok:true" (includes text "\"ok\":true");
  (* M1: ir --params with a missing sidecar is a hard error *)
  let (code, _) =
    run_cli [ "ir"; example_path "vesting.lina"; "--params"; "/nonexistent/linada-nope.json" ]
  in
  assert_bool "ir --params missing sidecar rejected" (code <> 0);
  (* M1: compile --source-map -o writes the .map sidecar *)
  let out2 = Filename.temp_file "linada_cli_srcmap" ".uplc" in
  let (code, _) =
    run_cli
      [ "compile"; example_path "escrow.lina"; "--source-map"; "-o"; out2 ]
  in
  assert_equal ~msg:"compile --source-map exit" 0 code;
  assert_bool "source-map sidecar written" (Sys.file_exists (out2 ^ ".map"));
  let map_text = read_file (out2 ^ ".map") in
  assert_bool "source-map sidecar is v3 json" (includes map_text "\"mappings\"");
  ignore (Sys.remove out2);
  ignore (Sys.remove (out2 ^ ".map"))


(* ---------- C5: let mut accumulators thread through for ---------- *)

let forbug_src =
  {|validator ForBug {
  datum record D @0 { beneficiary: Pkh }
  redeemer opaque R;
  spending validate(own: OwnInput, datum: D, redeemer: R) -> Bool {
    let mut required_amt = 0;
    for i in 0..5 {
      required_amt := required_amt + 1000000;
    }
    settle_lovelace(own, datum.beneficiary, required_amt);
    return true;
  }
}|}

let forbug2_src =
  {|validator ForBug2 {
  datum record D @0 { beneficiary: Pkh }
  redeemer opaque R;
  spending validate(own: OwnInput, datum: D, redeemer: R) -> Bool {
    let mut a = 0;
    let mut b = 0;
    for i in 0..5 {
      a := a + 1000000;
      b := b + 2000000;
    }
    settle_lovelace(own, datum.beneficiary, a + b);
    return true;
  }
}|}

let forfold_src =
  {|validator ForFold {
  datum record D @0 { beneficiary: Pkh }
  redeemer opaque R;
  spending validate(own: OwnInput, datum: D, redeemer: R) -> Bool {
    let mut n = 0;
    for x in tx.inputs {
      n := n + (&own).lovelace();
    }
    settle_lovelace(own, datum.beneficiary, n);
    return true;
  }
}|}

let test_for_accumulators _ =
  let ben = Bytes.make 28 'V' in
  let datumd = uC 0 [ uB ben ] in
  let mk _src ~outs ~inputs =
    ctx ~inputs ~outputs:outs ~sigs:[] ~range:full_range
      ~redeemer:(uC 0 []) ~si:(scriptinfo_spending datumd) ()
  in
  let arts = compile_src ~path:"forbug.lina" forbug_src in
  List.iter
    (fun (label, data, accept) ->
      check_case ~label:("for-range-1mut " ^ label) arts arts.uplc_text ~data
        ~accept)
    [ ("accept-exact-5m", mk forbug_src ~inputs:[ own_input 0 [] ]
         ~outs:[ pay ben 5_000_000 ], true);
      ("reject-zero-paid", mk forbug_src ~inputs:[ own_input 0 [] ] ~outs:[], false);
      ("reject-underpaid", mk forbug_src ~inputs:[ own_input 0 [] ]
         ~outs:[ pay ben 4_999_999 ], false) ];
  let arts2 = compile_src ~path:"forbug2.lina" forbug2_src in
  List.iter
    (fun (label, data, accept) ->
      check_case ~label:("for-range-2mut " ^ label) arts2 arts2.uplc_text ~data
        ~accept)
    [ ("accept-exact-15m", mk forbug2_src ~inputs:[ own_input 0 [] ]
         ~outs:[ pay ben 15_000_000 ], true);
      ("reject-5m-only", mk forbug2_src ~inputs:[ own_input 0 [] ]
         ~outs:[ pay ben 5_000_000 ], false);
      ("reject-zero-paid", mk forbug2_src ~inputs:[ own_input 0 [] ] ~outs:[], false) ];
  let arts3 = compile_src ~path:"forfold.lina" forfold_src in
  List.iter
    (fun (label, data, accept) ->
      check_case ~label:("for-fold-1mut " ^ label) arts3 arts3.uplc_text ~data
        ~accept)
    [ ("accept-own-lovelace", mk forfold_src ~inputs:[ own_input 2_000_000 [] ]
         ~outs:[ pay ben 2_000_000 ], true);
      ("reject-zero-paid", mk forfold_src ~inputs:[ own_input 2_000_000 [] ]
         ~outs:[], false) ]

(* ---------- C6: params + plain/chained alias ingress guards ---------- *)

let params_fee_src =
  {|validator PF {
  params { fee: Bps }
  datum record D @0 { beneficiary: Pkh }
  redeemer opaque R;
  spending validate(own: OwnInput, datum: D, redeemer: R) -> Bool {
    require(fee == 0);
    settle_lovelace(own, datum.beneficiary, 0);
    return true;
  }
}|}

let alias_datum_src =
  {|validator AD {
  type Owner = Pkh;
  type Fee = Bps;
  datum record D @0 { beneficiary: Pkh, maybe_owner: Option<Owner>, fees: List<Fee> }
  redeemer opaque R;
  spending validate(own: OwnInput, datum: D, redeemer: R) -> Bool {
    settle_lovelace(own, datum.beneficiary, 0);
    return true;
  }
}|}

let wide_src =
  {|validator WD {
  type Wide = Bps range -5..99999;
  datum record D @0 { beneficiary: Pkh, w: Wide }
  redeemer opaque R;
  spending validate(own: OwnInput, datum: D, redeemer: R) -> Bool {
    settle_lovelace(own, datum.beneficiary, 0);
    return true;
  }
}|}

let test_alias_params_guards _ =
  let ben = Bytes.make 28 'V' in
  let datumd = uC 0 [ uB ben ] in
  let base_ctx datum =
    ctx ~inputs:[ own_input 0 [] ] ~outputs:[] ~sigs:[] ~range:full_range
      ~redeemer:(uC 0 []) ~si:(scriptinfo_spending datum) ()
  in
  (* params { fee: Bps } with fee = 99999 must reject at ingress *)
  let arts_bad =
    compile_src
      ~params_sidecar:
        ("pf.json", {|{"params":[{"name":"fee","data":"1a0001869f"}]}|})
      ~path:"pf.lina" params_fee_src
  in
  check_case ~label:"params fee=99999 rejected" arts_bad arts_bad.uplc_text
    ~data:(base_ctx datumd) ~accept:false;
  let arts_ok =
    compile_src
      ~params_sidecar:("pf.json", {|{"params":[{"name":"fee","data":"1800"}]}|})
      ~path:"pf.lina" params_fee_src
  in
  check_case ~label:"params fee=0 accepted" arts_ok arts_ok.uplc_text
    ~data:(base_ctx datumd) ~accept:true;
  (* plain aliases inside Option/List must still be guarded *)
  let arts_a = compile_src ~path:"ad.lina" alias_datum_src in
  let mk_alias ~maybe ~fees =
    base_ctx (uC 0 [ uB ben; maybe; uL fees ])
  in
  List.iter
    (fun (label, data, accept) ->
      check_case ~label:("plain-alias " ^ label) arts_a arts_a.uplc_text ~data
        ~accept)
    [ ("ok", mk_alias ~maybe:(just (uB ben)) ~fees:[ uI 100 ], true);
      ("option-short-pkh", mk_alias ~maybe:(just (uB (Bytes.make 3 'x'))) ~fees:[], false);
      ("list-fee-too-big", mk_alias ~maybe:nothing ~fees:[ uI 99999 ], false);
      ("list-fee-negative", mk_alias ~maybe:nothing ~fees:[ uI (-1) ], false) ];
  (* Wide = Bps range -5..99999: Bps bounds still apply *)
  let arts_w = compile_src ~path:"wd.lina" wide_src in
  List.iter
    (fun (label, w, accept) ->
      check_case ~label:("wide " ^ label) arts_w arts_w.uplc_text
        ~data:(base_ctx (uC 0 [ uB ben; uI w ])) ~accept)
    [ ("in-bps-range", 500, true);
      ("above-bps-range", 99999, false);
      ("below-bps-range", -3, false) ]

(* ---------- H2: Option/Tuple/tx.*/helpers execute on pluc ---------- *)

let opt_int_src =
  {|validator OI {
  datum record D @0 { beneficiary: Pkh }
  redeemer opaque R;
  spending validate(own: OwnInput, datum: D, redeemer: R) -> Bool {
    let o = Some(41);
    match o {
      Some(v) => { settle_lovelace(own, datum.beneficiary, v); return true; }
      None => { reject(own, "none"); }
    }
  }
}|}

let opt_own_src =
  {|validator OO {
  datum record D @0 { beneficiary: Pkh }
  redeemer opaque R;
  spending validate(own: OwnInput, datum: D, redeemer: R) -> Bool {
    let o = Some(own);
    match o {
      Some(o2) => { settle_lovelace(o2, datum.beneficiary, 41); return true; }
      None => { return true; }
    }
  }
}|}

let tuple_src =
  {|validator TP {
  datum record D @0 { beneficiary: Pkh }
  redeemer opaque R;
  fn pair(x: Int) -> (Int, Int) { return (x, x); }
  fn consume(t: (Int, Int)) -> Bool { return true; }
  fn idv(x: Int) -> Int { return x; }
  spending validate(own: OwnInput, datum: D, redeemer: R) -> Bool {
    let p = pair(21);
    let ok = consume(p);
    require(ok);
    settle_lovelace(own, datum.beneficiary, idv(41));
    return true;
  }
}|}

let nonown_src =
  {|validator NO {
  datum record D @0 { beneficiary: Pkh }
  redeemer opaque R;
  fn check_lov(a: OwnInput, h: Pkh) -> Bool { let lov = (&a).lovelace(); settle_to_tagged(a, h, lov); return true; }
  spending validate(inp: OwnInput, datum: D, redeemer: R) -> Bool {
    return check_lov(inp, datum.beneficiary);
  }
}|}

let posix_src =
  {|validator PX {
  datum record D @0 { beneficiary: Pkh }
  redeemer opaque R;
  fn after(t: PosixTime) -> Bool { return tx.starts_at_or_after(t); }
  spending validate(own: OwnInput, datum: D, redeemer: R) -> Bool {
    let ok = after(1000);
    require(ok);
    settle_lovelace(own, datum.beneficiary, 0);
    return true;
  }
}|}

let mintfn_src =
  {|validator MF {
  redeemer opaque R;
  fn do_burn(a: MintAuth) -> Bool { burn_only(a); return true; }
  minting policy(auth: MintAuth, redeemer: R) -> Bool { return do_burn(auth); }
}|}

let decode_src =
  {|validator DC {
  datum record D @0 { beneficiary: Pkh, raw: Data }
  redeemer opaque R;
  spending validate(own: OwnInput, datum: D, redeemer: R) -> Bool {
    let v = decode<Int>(datum.raw);
    require(v == 7);
    settle_lovelace(own, datum.beneficiary, 0);
    return true;
  }
}|}

let test_h2_runtime _ =
  let ben = Bytes.make 28 'V' in
  let datumd = uC 0 [ uB ben ] in
  let mk ~outs ?(inputs = [ own_input 2_000_000 [] ]) ?(range = full_range) datum =
    ctx ~inputs ~outputs:outs ~sigs:[] ~range
      ~redeemer:(uC 0 []) ~si:(scriptinfo_spending datum) ()
  in
  let run2 label src cases =
    let arts = compile_src ~path:(label ^ ".lina") src in
    List.iter
      (fun (clabel, data, accept) ->
        check_case ~label:(label ^ " " ^ clabel) arts arts.uplc_text ~data ~accept)
      cases
  in
  run2 "option-int" opt_int_src
    [ ("pay-41", mk datumd ~outs:[ pay ben 41 ], true);
      ("no-pay", mk datumd ~outs:[], false) ];
  run2 "option-own" opt_own_src
    [ ("pay-41", mk datumd ~outs:[ pay ben 41 ], true);
      ("no-pay", mk datumd ~outs:[], false) ];
  run2 "tuple-fn" tuple_src
    [ ("pay-41", mk datumd ~outs:[ pay ben 41 ], true);
      ("no-pay", mk datumd ~outs:[], false) ];
  run2 "tx-outputs-binding"
    {|validator TB {
  datum record D @0 { beneficiary: Pkh }
  redeemer opaque R;
  spending validate(own: OwnInput, datum: D, redeemer: R) -> Bool {
    let outs = tx.outputs;
    let sigs = tx.signatories;
    settle_lovelace(own, datum.beneficiary, 0);
    return true;
  }
}|}
    [ ("accept", mk datumd ~outs:[ pay ben 1 ], true) ];
  run2 "listlit-for"
    {|validator LL {
  datum record D @0 { beneficiary: Pkh }
  redeemer opaque R;
  spending validate(own: OwnInput, datum: D, redeemer: R) -> Bool {
    let mut n = 0;
    let xs = [1, 2, 3];
    for x in xs { n := n + x; }
    settle_lovelace(own, datum.beneficiary, n);
    return true;
  }
}|}
    [ ("pay-6", mk datumd ~outs:[ pay ben 6 ], true);
      ("no-pay", mk datumd ~outs:[], false) ];
  run2 "decode-int" decode_src
    [ ("raw-7", mk (uC 0 [ uB ben; uI 7 ]) ~outs:[], true);
      ("raw-8", mk (uC 0 [ uB ben; uI 8 ]) ~outs:[], false) ];
  run2 "posix-fn" posix_src
    [ ("at-1000",
       mk datumd ~outs:[]
         ~range:(interval (bound (finite 1000) true) (bound posinf true)),
       true);
      ("at-999",
       mk datumd ~outs:[]
         ~range:(interval (bound (finite 999) true) (bound posinf true)),
       false) ];
  (* non-own param name + OwnInput helper fn with tagged settle *)
  let arts_n = compile_src ~path:"nonown.lina" nonown_src in
  let tagged amt d = txout (addr_pkh ben) amt [] (Some d) in
  List.iter
    (fun (label, data, accept) ->
      check_case ~label:("nonown " ^ label) arts_n arts_n.uplc_text ~data ~accept)
    [ ("tagged-accept", mk datumd ~outs:[ tagged 2_000_000 spent_ref ], true);
      ("tagged-missing", mk datumd ~outs:[], false) ];
  (* MintAuth helper fn in a minting validator *)
  let arts_m = compile_src ~path:"mintfn.lina" mintfn_src in
  let lina = Bytes.of_string "LINA" in
  let mintmap q = U.Map [ (uB policy_b, U.Map [ (uB lina, uI q) ]) ] in
  let mk_mint ~mint =
    ctx ~inputs:[ own_input 0 [] ] ~outputs:[] ~sigs:[] ~range:full_range
      ~redeemer:(uC 0 []) ~si:scriptinfo_minting ~mint ()
  in
  List.iter
    (fun (label, data, accept) ->
      check_case ~label:("mintfn " ^ label) arts_m arts_m.uplc_text ~data ~accept)
    [ ("burn-accept", mk_mint ~mint:(mintmap (-3)), true);
      ("burn-none", mk_mint ~mint:(U.Map []), false) ];
  (* M2: raw \xff string literal evaluates cleanly *)
  run2 "raw-ff-string"
    {|validator FF {
  datum record D @0 { beneficiary: Pkh }
  redeemer opaque R;
  spending validate(own: OwnInput, datum: D, redeemer: R) -> Bool {
    let s = "\xff";
    require(s == s);
    settle_lovelace(own, datum.beneficiary, 0);
    return true;
  }
}|}
    [ ("accept", mk datumd ~outs:[], true) ];
  (* H3: 20 sequential ifs compile and run *)
  let ifs =
    String.concat "\n"
      (List.init 20 (fun _ ->
           "    if tx.signed_by(datum.beneficiary) { require(true); }"))
  in
  run2 "seq-ifs"
    ("validator SI {\n  datum record D @0 { beneficiary: Pkh }\n"
     ^ "  redeemer opaque R;\n"
     ^ "  spending validate(own: OwnInput, datum: D, redeemer: R) -> Bool {\n"
     ^ ifs
     ^ "\n    settle_lovelace(own, datum.beneficiary, 0);\n    return true;\n  }\n}")
    [ ("signed",
       ctx ~inputs:[ own_input 0 [] ] ~outputs:[] ~sigs:[ ben ]
         ~range:full_range ~redeemer:(uC 0 [])
         ~si:(scriptinfo_spending datumd) (),
       true) ];
  (* H4: expression-if with else *)
  run2 "expr-if"
    {|validator EI {
  datum record D @0 { beneficiary: Pkh }
  redeemer opaque R;
  spending validate(own: OwnInput, datum: D, redeemer: R) -> Bool {
    let u = if true { require(true); } else { require(true); };
    settle_lovelace(own, datum.beneficiary, 0);
    return true;
  }
}|}
    [ ("accept", mk datumd ~outs:[], true) ]



(* ---------- N4: block-scoped let/mut shadowing must not leak ---------- *)

let n4_if_let_src =
  {|validator V {
  datum record D @0 { beneficiary: Pkh }
  redeemer opaque R;
  spending validate(own: OwnInput, datum: D, redeemer: R) -> Bool {
    let price = 1000000;
    if false {
      settle_lovelace(own, datum.beneficiary, 0);
      return false;
    } else {
      let price = 0;
      require(price == 0);
    }
    settle_lovelace(own, datum.beneficiary, price);
    return true;
  }
}|}

let n4_match_let_src =
  {|validator V {
  datum record D @0 { beneficiary: Pkh }
  redeemer variant RR { Pay @0, Cancel @1 }
  spending validate(own: OwnInput, datum: D, redeemer: RR) -> Bool {
    let price = 1000000;
    match redeemer {
      Pay => { let price = 0; require(price == 0); }
      Cancel => { reject(own, "cancelled"); }
    }
    settle_lovelace(own, datum.beneficiary, price);
    return true;
  }
}|}

let n4_for_mut_src =
  {|validator V {
  datum record D @0 { beneficiary: Pkh }
  redeemer opaque R;
  spending validate(own: OwnInput, datum: D, redeemer: R) -> Bool {
    let mut total = 1000000;
    for i in 0..3 {
      let mut total = 0;
      total := total + 1;
    }
    settle_lovelace(own, datum.beneficiary, total);
    return true;
  }
}|}

let n4_if_mut_src =
  {|validator V {
  datum record D @0 { beneficiary: Pkh }
  redeemer opaque R;
  spending validate(own: OwnInput, datum: D, redeemer: R) -> Bool {
    let mut x = 1000000;
    if true {
      let mut x = 0;
      x := 1;
    }
    settle_lovelace(own, datum.beneficiary, x);
    return true;
  }
}|}

let n4_for_two_mut_src =
  {|validator V {
  datum record D @0 { beneficiary: Pkh }
  redeemer opaque R;
  spending validate(own: OwnInput, datum: D, redeemer: R) -> Bool {
    let mut a = 1000000;
    let mut b = 0;
    for i in 0..3 {
      a := a + 1;
      let mut b = 0;
      b := b + 1;
    }
    settle_lovelace(own, datum.beneficiary, a + b);
    return true;
  }
}|}

let test_n4_scoping _ =
  let ben = Bytes.make 28 'V' in
  let datumd = uC 0 [ uB ben ] in
  let mk ~outs ?(redeemer = uC 0 []) datum =
    ctx ~inputs:[ own_input 0 [] ] ~outputs:outs ~sigs:[] ~range:full_range
      ~redeemer ~si:(scriptinfo_spending datum) ()
  in
  let run2 label src cases =
    let arts = compile_src ~path:(label ^ ".lina") src in
    List.iter
      (fun (clabel, data, accept) ->
        check_case ~label:(label ^ " " ^ clabel) arts arts.uplc_text ~data ~accept)
      cases
  in
  (* outer price=1000000 preserved: full pay accepts, 0/1 rejects *)
  run2 "n4-if-let" n4_if_let_src
    [ ("full-1000000", mk datumd ~outs:[ pay ben 1000000 ], true);
      ("zero-paid", mk datumd ~outs:[], false);
      ("one-paid", mk datumd ~outs:[ pay ben 1 ], false) ];
  run2 "n4-match-let" n4_match_let_src
    [ ("full-1000000", mk datumd ~outs:[ pay ben 1000000 ], true);
      ("zero-paid", mk datumd ~outs:[], false);
      ("cancel-rejects",
       mk datumd ~redeemer:(uC 1 []) ~outs:[ pay ben 1000000 ], false) ];
  run2 "n4-for-mut" n4_for_mut_src
    [ ("full-1000000", mk datumd ~outs:[ pay ben 1000000 ], true);
      ("one-paid", mk datumd ~outs:[ pay ben 1 ], false);
      ("zero-paid", mk datumd ~outs:[], false) ];
  run2 "n4-if-mut" n4_if_mut_src
    [ ("full-1000000", mk datumd ~outs:[ pay ben 1000000 ], true);
      ("one-paid", mk datumd ~outs:[ pay ben 1 ], false) ];
  (* genuine outer a accumulates 1000000+3 while inner b shadow is
     ignored: total must be exactly 1000003 *)
  run2 "n4-for-2mut-shadow" n4_for_two_mut_src
    [ ("exact-1000003", mk datumd ~outs:[ pay ben 1000003 ], true);
      ("shadow-price-1000001", mk datumd ~outs:[ pay ben 1000001 ], false);
      ("zero-paid", mk datumd ~outs:[], false) ]

(* ---------- N7 (1)-(4): residual lowering mismatches ---------- *)

let test_n7_lowering _ =
  let ben = Bytes.make 28 'V' in
  let datumd = uC 0 [ uB ben ] in
  let mk ~outs ?(datum = datumd) ?(redeemer = uC 0 []) ?(mint = U.Map []) () =
    ctx ~inputs:[ own_input 0 [] ] ~outputs:outs ~sigs:[] ~range:full_range
      ~redeemer ~si:(scriptinfo_spending datum) ~mint ()
  in
  let run2 label src cases =
    let arts = compile_src ~path:(label ^ ".lina") src in
    List.iter
      (fun (clabel, data, accept) ->
        check_case ~label:(label ^ " " ^ clabel) arts arts.uplc_text ~data ~accept)
      cases
  in
  (* (1) Some("abc") as Option<Bytes> *)
  run2 "n7-opt-bytes"
    {|validator V {
  datum record D @0 { beneficiary: Pkh }
  redeemer opaque R;
  spending validate(own: OwnInput, datum: D, redeemer: R) -> Bool {
    let m: Option<Bytes> = Some("abc");
    match m {
      Some(v) => { require(v == "abc"); }
      None => { reject(own, "none"); }
    }
    settle_lovelace(own, datum.beneficiary, 0);
    return true;
  }
}|}
    [ ("accept", mk ~outs:[] (), true) ];
  (* (2) tuple fn returning (Bytes, Int) *)
  run2 "n7-tuple-bytes"
    {|validator V {
  datum record D @0 { beneficiary: Pkh }
  redeemer opaque R;
  fn pair_b() -> (Bytes, Int) { return ("abc", 1); }
  fn consume(t: (Bytes, Int)) -> Bool { return true; }
  spending validate(own: OwnInput, datum: D, redeemer: R) -> Bool {
    let p = pair_b();
    let ok = consume(p);
    require(ok);
    settle_lovelace(own, datum.beneficiary, 0);
    return true;
  }
}|}
    [ ("accept", mk ~outs:[] (), true) ];
  (* (3) reject inside for with let mut accumulator *)
  run2 "n7-for-reject"
    {|validator V {
  datum record D @0 { beneficiary: Pkh, code: Int }
  redeemer opaque R;
  fn f(x: Int) -> Bool {
    let mut n = 0;
    for i in 0..3 {
      n := n + 1;
      if x == 99 { reject("stop"); }
    }
    return n == 3;
  }
  spending validate(own: OwnInput, datum: D, redeemer: R) -> Bool {
    let ok = f(datum.code);
    require(ok);
    settle_lovelace(own, datum.beneficiary, 0);
    return true;
  }
}|}
    [ ("code-0-accept", mk ~datum:(uC 0 [ uB ben; uI 0 ]) ~outs:[] (), true);
      ("code-99-reject", mk ~datum:(uC 0 [ uB ben; uI 99 ]) ~outs:[] (), false) ];
  (* (3b) same with two accumulators (record accumulator witness) *)
  run2 "n7-for-reject-2mut"
    {|validator V {
  datum record D @0 { beneficiary: Pkh, code: Int }
  redeemer opaque R;
  fn f(x: Int) -> Bool {
    let mut a = 0;
    let mut b = 0;
    for i in 0..3 {
      a := a + 1;
      b := b + 10;
      if x == 99 { reject("stop"); }
    }
    return a + b == 33;
  }
  spending validate(own: OwnInput, datum: D, redeemer: R) -> Bool {
    let ok = f(datum.code);
    require(ok);
    settle_lovelace(own, datum.beneficiary, 0);
    return true;
  }
}|}
    [ ("code-0-accept", mk ~datum:(uC 0 [ uB ben; uI 0 ]) ~outs:[] (), true);
      ("code-99-reject", mk ~datum:(uC 0 [ uB ben; uI 99 ]) ~outs:[] (), false) ];
  (* (4) diverging EIf as a statement *)
  run2 "n7-diverging-eif"
    {|validator V {
  datum record D @0 { beneficiary: Pkh }
  redeemer opaque R;
  spending validate(own: OwnInput, datum: D, redeemer: R) -> Bool {
    (if true { reject(own, "a"); } else { reject(own, "b"); });
  }
}|}
    [ ("always-reject", mk ~outs:[] (), false) ];
  (* (5) for over tx.mint uses the flattened representation *)
  run2 "n7-txmint-for"
    {|validator V {
  datum record D @0 { beneficiary: Pkh }
  redeemer opaque R;
  spending validate(own: OwnInput, datum: D, redeemer: R) -> Bool {
    let mut n = 0;
    for x in tx.mint { n := n + 1; }
    require(n == 1);
    settle_lovelace(own, datum.beneficiary, 0);
    return true;
  }
}|}
    [ ("one-mint-entry",
       mk ~outs:[] ~mint:(U.Map [ (uB policy_b, U.Map [ (uB (Bytes.of_string "LINA"), uI 5) ]) ]) (), true);
      ("no-mint",
       mk ~outs:[] (), false) ]

(* ---------- N6 runtime positive: minting helper from minting ---------- *)

let test_n6_runtime _ =
  let src =
    {|validator V {
  redeemer opaque R;
  fn sneak() -> PolicyId { return own_policy(); }
  minting policy(auth: MintAuth, redeemer: R) -> Bool {
    let p = sneak();
    require(p == p);
    burn_only(auth);
    return true;
  }
}|}
  in
  let arts = compile_src ~path:"n6mint.lina" src in
  let lina = Bytes.of_string "LINA" in
  let mintmap q = U.Map [ (uB policy_b, U.Map [ (uB lina, uI q) ]) ] in
  let mk ~mint =
    ctx ~inputs:[ own_input 0 [] ] ~outputs:[] ~sigs:[] ~range:full_range
      ~redeemer:(uC 0 []) ~si:scriptinfo_minting ~mint ()
  in
  List.iter
    (fun (label, data, accept) ->
      check_case ~label:("n6-minting " ^ label) arts arts.uplc_text ~data ~accept)
    [ ("burn-accept", mk ~mint:(mintmap (-3)), true);
      ("burn-none", mk ~mint:(U.Map []), false) ]

(* ---------- N9 runtime: empty record literal/destructure ---------- *)

let test_n9_runtime _ =
  let ben = Bytes.make 28 'V' in
  let datumd = uC 0 [ uB ben ] in
  let arts =
    compile_src ~path:"n9empty.lina"
      {|validator V {
  record Empty @0 { }
  datum record D @0 { beneficiary: Pkh }
  redeemer opaque R;
  spending validate(own: OwnInput, datum: D, redeemer: R) -> Bool {
    let e = Empty {};
    let Empty {} = e;
    settle_lovelace(own, datum.beneficiary, 0);
    return true;
  }
}|}
  in
  check_case ~label:"n9-empty accept" arts arts.uplc_text
    ~data:(ctx ~inputs:[ own_input 0 [] ] ~outputs:[] ~sigs:[] ~range:full_range
             ~redeemer:(uC 0 []) ~si:(scriptinfo_spending datumd) ())
    ~accept:true

(* ---------- N10: 3-hop alias range emitted once ---------- *)

let rec count_int500 e =
  let here = match e with IR.EInt (z, _) -> if z = Z.of_int 500 then 1 else 0 | _ -> 0 in
  let subs =
    match e with
    | IR.ELet (_, _, a, b, _) -> [ a; b ]
    | IR.ECall (_, args, _) -> args
    | IR.EUnop (_, a, _) -> [ a ]
    | IR.EBinop (_, a, b, _) -> [ a; b ]
    | IR.ETernop (_, a, b, c, _) -> [ a; b; c ]
    | IR.EIf (a, b, c, _) -> [ a; b; c ]
    | IR.EDispatch (arms, _) -> List.map (fun a -> a.IR.dispatch_body) arms
    | IR.EMakeRecord (_, xs, _) -> xs
    | IR.EProject (a, _, _) -> [ a ]
    | IR.EMakeVariant (_, _, xs, _) -> xs
    | IR.EMatchVariant (a, arms, _) -> a :: List.map (fun x -> x.IR.arm_body) arms
    | IR.ETxInProj (_, a, _) -> [ a ]
    | IR.ETxOutProj (p, a, _) -> a :: IR.txout_payloads p
    | IR.EFold (spec, _) ->
        [ spec.IR.fold_acc_init; spec.IR.fold_body ]
        @ (match spec.IR.fold_pred with Some pr -> [ pr ] | None -> [])
        @ (match spec.IR.fold_coll with IR.UserList u -> [ u ] | _ -> [])
    | IR.EFindUnique (spec, _) ->
        [ spec.IR.find_pred; spec.IR.find_body ]
        @ (match spec.IR.find_coll with IR.UserList u -> [ u ] | _ -> [])
    | IR.EForRange (spec, _) ->
        [ spec.IR.for_lo; spec.IR.for_hi; spec.IR.for_acc_init; spec.IR.for_body ]
    | IR.EMapFold (spec, _) ->
        [ spec.IR.map_fold_map; spec.IR.map_fold_acc_init; spec.IR.map_fold_body ]
    | IR.EValueQty (a, b, c, _) -> [ a; b; c ]
    | IR.EValueLovelace (a, _) -> [ a ]
    | IR.ERequire (a, _) -> [ a ]
    | IR.EMintQty (a, b, _) -> [ a; b ]
    | IR.EListCons (a, b, _) -> [ a; b ]
    | IR.EListRev (a, _) -> [ a ]
    | IR.EListAt (a, b, _) -> [ a; b ]
    | IR.EListLen (a, _) -> [ a ]
    | IR.EListMem (a, b, _) -> [ a; b ]
    | IR.EMapAt (a, b, _) -> [ a; b ]
    | IR.EMapKeys (a, _) -> [ a ]
    | IR.EMapEntries (a, _) -> [ a ]
    | IR.EMapLookup (a, b, _) -> [ a; b ]
    | IR.ERedeemer _ | IR.EDatum _ | IR.EScriptInfoArg _ -> []
    | _ -> []
  in
  here + List.fold_left (fun acc x -> acc + count_int500 x) 0 subs

let n10_src =
  {|validator V {
  type B1 = Bps range 10..500;
  type B2 = B1;
  type B3 = B2;
  datum record D @0 { beneficiary: Pkh, w: B3 }
  redeemer opaque R;
  spending validate(own: OwnInput, datum: D, redeemer: R) -> Bool {
    settle_lovelace(own, datum.beneficiary, 0);
    return true;
  }
}|}

let test_n10_alias_once _ =
  (* IR-level: the 500 bound constant appears exactly once *)
  (match L.program_of_source ~path:"n10.lina" n10_src with
   | Error ds ->
       assert_failure ("n10: " ^ String.concat "; " (List.map D.to_string ds))
   | Ok prog ->
       let total =
         List.fold_left (fun acc f -> acc + count_int500 f.IR.fn_body)
           (count_int500 prog.IR.body) prog.IR.fns
       in
       assert_equal ~msg:"n10: range bound 500 emitted once" 1 total);
  let ben = Bytes.make 28 'V' in
  let arts = compile_src ~path:"n10.lina" n10_src in
  let mk w =
    ctx ~inputs:[ own_input 0 [] ] ~outputs:[] ~sigs:[] ~range:full_range
      ~redeemer:(uC 0 [])
      ~si:(scriptinfo_spending (uC 0 [ uB ben; uI w ])) ()
  in
  List.iter
    (fun (label, w, accept) ->
      check_case ~label:("n10 " ^ label) arts arts.uplc_text ~data:(mk w) ~accept)
    [ ("in-range-500", 500, true);
      ("in-range-10", 10, true);
      ("above-range-501", 501, false);
      ("below-range-9", 9, false) ]

(* ---------- CLI regression probes for rejected N-findings ---------- *)

let cli_check_src _label src =
  let path = Filename.temp_file "linada_n" ".lina" in
  (try
     let oc = open_out_bin path in
     output_string oc src;
     close_out oc
   with _ -> ());
  let (code, text) = run_cli [ "check"; path ] in
  ignore (try Sys.remove path with _ -> ());
  (code, text)

let test_n_cli _ =
  let spend1 body =
    "validator V { datum record D @0 { beneficiary: Pkh, pol: PolicyId } "
    ^ "redeemer opaque R; spending validate(own: OwnInput, datum: D, redeemer: R) -> Bool { "
    ^ body ^ " } }"
  in
  let cases =
    [ ("n1", "LINA-E-TYPE01",
       spend1 "let leaked: Data = Some(own); settle_lovelace(own, datum.beneficiary, 0); return true;");
      ("n2", "LINA-E-LIN06",
       spend1 "let s = Some(&own); settle_lovelace(own, datum.beneficiary, 0); return true;");
      ("n3", "LINA-E-TYPE01",
       spend1 "let u = if true { settle_lovelace(own, datum.beneficiary, 0); return false; } else { settle_lovelace(own, datum.beneficiary, 0); }; return true;");
      ("n5", "LINA-E-LIN06",
       "validator V { linear record Ticket @0 { id: Int } const FREE: Ticket = Ticket { id: 7 }; datum record D @0 { beneficiary: Pkh } redeemer opaque R; spending validate(own: OwnInput, datum: D, redeemer: R) -> Bool { settle_lovelace(own, datum.beneficiary, 0); return true; } }");
      ("n6", "LINA-E-PURP01",
       "fn sneak() -> PolicyId { return own_policy(); } validator V { datum record D @0 { beneficiary: Pkh } redeemer opaque R; spending validate(own: OwnInput, datum: D, redeemer: R) -> Bool { let p = sneak(); settle_lovelace(own, datum.beneficiary, 0); require(p == p); return true; } }");
      ("n7mint", "LINA-E-TYPE01",
       spend1 "let m = tx.mint; settle_lovelace(own, datum.beneficiary, 0); return true;") ]
  in
  List.iter
    (fun (label, code, src) ->
      let (rc, text) = cli_check_src label src in
      assert_bool (label ^ ": CLI check nonzero") (rc <> 0);
      assert_bool
        (Printf.sprintf "%s: CLI output contains %s (got %s)" label code text)
        (includes text code))
    cases;
  (* N9: CLI check path surfaces the parse diagnostic code *)
  let (rc, text) =
    cli_check_src "n9parse"
      (spend1 "let u = if true { require(true); }; settle_lovelace(own, datum.beneficiary, 0); return true;")
  in
  assert_bool "n9: CLI nonzero on parse error" (rc <> 0);
  assert_bool "n9: CLI parse code" (includes text "LINA-E-PARSE")

(* ---------- R2: EIf wire alignment + low notes ---------- *)

let r2_reject_src =
  {|validator V {
  datum record D @0 { beneficiary: Pkh }
  redeemer opaque R;
  spending validate(own: OwnInput, datum: D, redeemer: R) -> Bool {
    let u = if true { reject(own, "a"); } else { reject(own, "b"); };
    return true;
  }
}|}

let r2_nested_src =
  {|validator V {
  datum record D @0 { beneficiary: Pkh, flag: Bool }
  redeemer opaque R;
  spending validate(own: OwnInput, datum: D, redeemer: R) -> Bool {
    let u = if datum.flag { if true { reject(own, "a"); } else { settle_lovelace(own, datum.beneficiary, 0); } } else { settle_lovelace(own, datum.beneficiary, 0); };
    return true;
  }
}|}

let test_r2_eif _ =
  let ben = Bytes.make 28 'V' in
  let run2 label src cases =
    (* R2: both reproducers lower through program_of_source ... *)
    (match L.program_of_source ~path:(label ^ ".lina") src with
     | Ok _ -> ()
     | Error ds ->
         assert_failure
           (label ^ ": program_of_source failed: "
            ^ String.concat "; " (List.map D.to_string ds)));
    (* ... and execute with Eval_reference == pluc *)
    let arts = compile_src ~path:(label ^ ".lina") src in
    List.iter
      (fun (clabel, data, accept) ->
        check_case ~label:(label ^ " " ^ clabel) arts arts.uplc_text ~data
          ~accept)
      cases
  in
  let mk datum ~outs =
    ctx ~inputs:[ own_input 2_000_000 [] ] ~outputs:outs ~sigs:[] ~range:full_range
      ~redeemer:(uC 0 []) ~si:(scriptinfo_spending datum) ()
  in
  (* both branches reject: always rejects *)
  run2 "r2-reject-eif" r2_reject_src
    [ ("always-reject", mk (uC 0 [ uB ben ]) ~outs:[], false);
      ("reject-even-if-paid",
       mk (uC 0 [ uB ben ]) ~outs:[ pay ben 1000000 ], false) ];
  (* nested EIf: flag=true takes the rejecting inner branch;
     flag=false settles 0 and accepts *)
  (* Plutus Data Bool: False = Constr 0 [], True = Constr 1 [] *)
  let datumd flag = uC 0 [ uB ben; uC flag [] ] in
  run2 "r2-nested-eif" r2_nested_src
    [ ("flag-true-rejects",
       mk (datumd 1) ~outs:[ pay ben 1000000 ], false);
      ("flag-true-rejects-unpaid", mk (datumd 1) ~outs:[], false);
      ("flag-false-settles", mk (datumd 0) ~outs:[], true) ];
  (* low note: dead statement after a diverging EIf is skipped *)
  run2 "r2-dead-after-eif"
    {|validator V {
  datum record D @0 { beneficiary: Pkh }
  redeemer opaque R;
  spending validate(own: OwnInput, datum: D, redeemer: R) -> Bool {
    (if true { reject(own, "a"); } else { reject(own, "b"); });
    let z = undefined_var;
    return true;
  }
}|}
    [ ("always-reject", mk (uC 0 [ uB ben ]) ~outs:[], false) ];
  (* low note: unannotated tuple literal infers element wires *)
  run2 "r2-unannotated-tuple"
    {|validator V {
  datum record D @0 { beneficiary: Pkh }
  redeemer opaque R;
  fn consume(t: (Bytes, Int)) -> Bool { return true; }
  spending validate(own: OwnInput, datum: D, redeemer: R) -> Bool {
    let p = ("abc", 1);
    let ok = consume(p);
    require(ok);
    settle_lovelace(own, datum.beneficiary, 0);
    return true;
  }
}|}
    [ ("accept", mk (uC 0 [ uB ben ]) ~outs:[], true) ]

let rec proj_has_findunique p =
  match p with
  | IR.OutPaysPkh e | IR.OutPaysScript e -> ir_has_findunique e
  | IR.OutAsset { policy; token } ->
      ir_has_findunique policy || ir_has_findunique token
  | _ -> false

and ir_has_findunique e =
  let any xs = List.exists ir_has_findunique xs in
  match e with
  | IR.EFindUnique _ -> true
  | IR.ELet (_, _, a, b, _) -> ir_has_findunique a || ir_has_findunique b
  | IR.ECall (_, args, _) -> any args
  | IR.EUnop (_, a, _) -> ir_has_findunique a
  | IR.EBinop (_, a, b, _) -> ir_has_findunique a || ir_has_findunique b
  | IR.ETernop (_, a, b, c, _) ->
      ir_has_findunique a || ir_has_findunique b || ir_has_findunique c
  | IR.EIf (a, b, c, _) ->
      ir_has_findunique a || ir_has_findunique b || ir_has_findunique c
  | IR.EDispatch (arms, _) ->
      List.exists (fun a -> ir_has_findunique a.IR.dispatch_body) arms
  | IR.EMakeRecord (_, args, _) -> any args
  | IR.EProject (a, _, _) -> ir_has_findunique a
  | IR.EMakeVariant (_, _, args, _) -> any args
  | IR.EMatchVariant (a, arms, _) ->
      ir_has_findunique a
      || List.exists (fun a -> ir_has_findunique a.IR.arm_body) arms
  | IR.ETxInProj (IR.InTxOut p, a, _) ->
      proj_has_findunique p || ir_has_findunique a
  | IR.ETxInProj (_, a, _) -> ir_has_findunique a
  | IR.ETxOutProj (p, a, _) -> proj_has_findunique p || ir_has_findunique a
  | IR.ETxDatumLookup (a, _) | IR.ETxRedeemerLookup (a, _)
  | IR.EListRev (a, _) | IR.EListLen (a, _) | IR.EDataKind (a, _)
  | IR.EMapKeys (a, _) | IR.EMapEntries (a, _) | IR.EWithdrawOf (a, _)
  | IR.EValueLovelace (a, _) | IR.ERequire (a, _) | IR.EHalt (a, _) ->
      ir_has_findunique a
  | IR.EListCons (a, b, _) | IR.EListAt (a, b, _) | IR.EMapAt (a, b, _)
  | IR.EMintQty (a, b, _) | IR.EListMem (a, b, _) | IR.EMapLookup (a, b, _) ->
      ir_has_findunique a || ir_has_findunique b
  | IR.EValueQty (a, b, c, _) ->
      ir_has_findunique a || ir_has_findunique b || ir_has_findunique c
  | IR.EFold (s, _) ->
      (match s.IR.fold_coll with IR.UserList e -> ir_has_findunique e | _ -> false)
      || ir_has_findunique s.IR.fold_acc_init
      || (match s.IR.fold_pred with Some p -> ir_has_findunique p | None -> false)
      || ir_has_findunique s.IR.fold_body
  | IR.EForRange (s, _) ->
      ir_has_findunique s.IR.for_lo || ir_has_findunique s.IR.for_hi
      || ir_has_findunique s.IR.for_acc_init
      || (match s.IR.for_stop with Some p -> ir_has_findunique p | None -> false)
      || ir_has_findunique s.IR.for_body
  | IR.EMapFold (s, _) ->
      ir_has_findunique s.IR.map_fold_map
      || ir_has_findunique s.IR.map_fold_acc_init
      || ir_has_findunique s.IR.map_fold_body
  | IR.EMatchList (s, _) ->
      ir_has_findunique s.IR.ml_list || ir_has_findunique s.IR.ml_nil
      || ir_has_findunique s.IR.ml_cons
  | IR.EFoldTree (s, _) ->
      ir_has_findunique s.IR.ft_root
      || List.exists (fun a -> ir_has_findunique a.IR.ta_body) s.IR.ft_arms
  | IR.EFence (_, a, _) -> ir_has_findunique a
  | IR.EInt _ | IR.EBytes _ | IR.EBool _ | IR.EUnit _ | IR.EVar _
  | IR.EOwnTxOutRef _ | IR.EOwnScriptHash _ | IR.EDatum _ | IR.ERedeemer _
  | IR.EScriptContext _ | IR.EScriptInfo _ | IR.EScriptSubject _
  | IR.EScriptInfoArg _ | IR.ETxFee _ | IR.ETxId _ | IR.ETxCerts _
  | IR.ETxVotes _ | IR.ETxMintData _ | IR.ETxInputs _ | IR.ETxRefInputs _
  | IR.ETxOutputs _ | IR.ETxProposals _ | IR.ETxSignatories _ | IR.ETxRedeemers _ | IR.ETxDatums _
  | IR.ETxWithdrawals _ | IR.EListNil _ | IR.EValidTime _ | IR.EEndpoint _
  | IR.EReject _ -> false

let program_has_findunique prog =
  ir_has_findunique prog.IR.body
  || List.exists (fun f -> ir_has_findunique f.IR.fn_body) prog.IR.fns

let own_read_src =
  {|validator OwnRead {
  datum record D @0 { beneficiary: Pkh }
  redeemer opaque R;
  spending validate(own: OwnInput, datum: D, redeemer: R) -> Bool {
    require((&own).lovelace() > 0);
    settle_lovelace(own, datum.beneficiary, 0);
    return true;
  }
}|}

let test_own_erasure _ =
  let prog_of_file name =
    match L.program_of_source ~path:name (read_file (example_path name)) with
    | Ok p -> p
    | Error ds ->
        assert_failure
          (String.concat "; " (List.map D.to_string ds))
  in
  (* Capability-only discharge: OwnInput erases to unit, no find. *)
  assert_bool "vesting own erased (no EFindUnique)"
    (not (program_has_findunique (prog_of_file "vesting.lina")));
  assert_bool "escrow own erased (no EFindUnique)"
    (not (program_has_findunique (prog_of_file "escrow.lina")));
  (* Runtime-inspected own: find-unique retained. *)
  (match L.program_of_source ~path:"ownread.lina" own_read_src with
   | Ok p ->
       assert_bool "own.lovelace() keeps EFindUnique"
         (program_has_findunique p)
   | Error ds ->
       assert_failure (String.concat "; " (List.map D.to_string ds)));
  (match L.program_of_source ~path:"cont.lina" continue_src with
   | Ok p ->
       assert_bool "continue_state keeps EFindUnique"
         (program_has_findunique p)
   | Error ds ->
       assert_failure (String.concat "; " (List.map D.to_string ds)))

(* Wave 4B 1a: a short-circuit &&/|| RHS that rejects must not make
   the enclosing block "definitely exit" in lowering: the RHS runs
   only when the LHS selects it. Pre-fix, [expr_definitely_exits]
   treated [EBinop (_, a, b)] as exiting when either side exited, so
   the partial-return SIf join was skipped and the fallthrough path
   hit the unreachable-reject placeholder. *)
let test_wave4b_andor _ =
  let ben = Bytes.make 28 'V' in
  let datumd flag = uC 0 [ uB ben; uC flag [] ] in
  let mk flag =
    ctx ~inputs:[ own_input 2_000_000 [] ] ~outputs:[] ~sigs:[] ~range:full_range
      ~redeemer:(uC 0 []) ~si:(scriptinfo_spending (datumd flag)) ()
  in
  let or_src =
    {|validator V {
  datum record D @0 { beneficiary: Pkh, flag: Bool }
  redeemer opaque R;
  fn probe(flag: Bool) -> Bool {
    if flag {
      let b = flag || reject("no");
      require(b);
    } else {
      return false;
    }
    return true;
  }
  spending validate(own: OwnInput, datum: D, redeemer: R) -> Bool {
    let ok = probe(datum.flag);
    settle_lovelace(own, datum.beneficiary, 0);
    return ok;
  }
}|}
  in
  let arts = compile_src ~path:"w4b-or.lina" or_src in
  check_case ~label:"w4b Or short-circuit accept" arts arts.uplc_text
    ~data:(mk 1) ~accept:true;
  check_case ~label:"w4b Or false reject" arts arts.uplc_text
    ~data:(mk 0) ~accept:false;
  let and_src =
    {|validator V {
  datum record D @0 { beneficiary: Pkh, flag: Bool }
  redeemer opaque R;
  fn probe(flag: Bool) -> Bool {
    if flag {
      let b = !flag && reject("no");
      require(b == false);
    } else {
      return false;
    }
    return true;
  }
  spending validate(own: OwnInput, datum: D, redeemer: R) -> Bool {
    let ok = probe(datum.flag);
    settle_lovelace(own, datum.beneficiary, 0);
    return ok;
  }
}|}
  in
  let arts = compile_src ~path:"w4b-and.lina" and_src in
  check_case ~label:"w4b And short-circuit accept" arts arts.uplc_text
    ~data:(mk 1) ~accept:true;
  check_case ~label:"w4b And false reject" arts arts.uplc_text
    ~data:(mk 0) ~accept:false

(* Wave 4B 1b positive: distinct script-param and entry-param names
   compile and both values are read distinctly at runtime. *)
let test_wave4b_script_params _ =
  let ben = Bytes.make 28 'V' in
  let src =
    {|validator V {
  params { min_amount: Int }
  datum record D @0 { beneficiary: Pkh }
  redeemer opaque R;
  spending validate(own: OwnInput, datum: D, redeemer: R) -> Bool {
    require(tx.paid_to(datum.beneficiary) >= min_amount);
    settle_lovelace(own, datum.beneficiary, 0);
    return true;
  }
}|}
  in
  let sidecar =
    ("w4b.json", {|{"params":[{"name":"min_amount","data":"1864"}]}|})
  in
  let arts =
    compile_src ~params_sidecar:sidecar ~path:"w4b-params.lina" src
  in
  let mk amt =
    ctx ~inputs:[ own_input 2_000_000 [] ] ~outputs:[ pay ben amt ]
      ~sigs:[] ~range:full_range ~redeemer:(uC 0 [])
      ~si:(scriptinfo_spending (uC 0 [ uB ben ])) ()
  in
  check_case ~label:"w4b script-param distinct accept" arts arts.uplc_text
    ~data:(mk 100) ~accept:true;
  check_case ~label:"w4b script-param distinct reject" arts arts.uplc_text
    ~data:(mk 99) ~accept:false

let suite =
  "linada_lower" >::: [
    "compile all" >:: test_compile_all;
    "reference vectors Eval==pluc" >:: test_vectors;
    "mint sidecar round-trip" >:: test_mint_sidecar;
    "deep ingress" >:: test_deep_ingress;
    "container guards" >:: test_container_guards;
    "settlement primitives" >:: test_settlement_primitives;
    "continue_state" >:: test_continue_state;
    "shootout 32 vectors" >:: test_shootout;
    "source map v3" >:: test_source_map;
    "CLI smoke" >:: test_cli;
    "C5 for accumulators" >:: test_for_accumulators;
    "C6 params+alias guards" >:: test_alias_params_guards;
    "H2 runtime (Option/Tuple/tx/helpers)" >:: test_h2_runtime;
    "N4 scoping Eval==pluc" >:: test_n4_scoping;
    "N7 lowering Eval==pluc" >:: test_n7_lowering;
    "N6 minting runtime" >:: test_n6_runtime;
    "N9 empty record runtime" >:: test_n9_runtime;
    "N10 alias once + Eval==pluc" >:: test_n10_alias_once;
    "N CLI rejects" >:: test_n_cli;
    "R1/R2 EIf + low notes Eval==pluc" >:: test_r2_eif;
    "OwnInput erasure vs runtime-inspected" >:: test_own_erasure;
    "W4B &&/|| definite exits" >:: test_wave4b_andor;
    "W4B script params distinct" >:: test_wave4b_script_params;
  ]

let () = run_test_tt_main suite
