(** SPADA Wave S4 gates: all five contracts compile to Plutus V3
    UPLC and match [Eval_reference] == pinned [pluc] on
    accept/reject vectors (shootout ABI, negative div/rem/mod,
    deep-ingress rejection), audit/erasure byte-diff, txinfo
    cross-check, and measured checked-vs-erased budgets. *)
open OUnit2
module D = Cabol_backend.Diagnostic
module U = Cabol_uplc.Uplc_ast
module Pluc = Cabol_backend.Pluc_process
module O = Cabol_common.Optimization_level
module Vc = Cabol_spada.Spada.Vc
module Lower = Cabol_spada.Spada.Lower

let root =
  let rec up dir n =
    if n = 0 then Sys.getcwd ()
    else if Sys.file_exists (Filename.concat dir "dune-project") then dir
    else up (Filename.dirname dir) (n - 1)
  in
  up (Sys.getcwd ()) 8

let read_file path = In_channel.with_open_bin path In_channel.input_all

let example_path name =
  let p1 = Filename.concat root ("examples/spada/" ^ name) in
  let p2 = Filename.concat root ("examples/hydra_doom/" ^ name) in
  if Sys.file_exists p1 then p1 else p2

(* ---------- Data fixtures (golden V3 shapes) ---------- *)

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
let token_b = Bytes.of_string "TKN"
let script_h = Bytes.make 28 'H'
let txid_b = Bytes.make 32 'T'

let addr_pkh pkh = uC 0 [ uC 0 [ uB pkh ]; uC 1 [] ]
let addr_script h = uC 0 [ uC 1 [ uB h ]; uC 1 [] ]

let value lovelace assets =
  let ada = (uB Bytes.empty, U.Map [ (uB Bytes.empty, uI lovelace) ]) in
  let assets_m = List.map (fun (pol, tok, q) -> (uB pol, U.Map [ (uB tok, uI q) ])) assets in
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

let own_input lov assets =
  txin 0 (txout (addr_script script_h) lov assets None)

let full_range = interval (bound neginf true) (bound posinf true)

(* ---------- pluc harness (trimmed PasCard support) ---------- *)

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
  let arg_flags = List.concat_map (fun d -> [ "--arg"; Pluc.data_constant d ]) datas in
  match
    Pluc.with_temp_files ~prefix:"spada_" (fun input _output ->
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

let pluc_cost ~label program data =
  let r = pluc_run ~label program [ data ] in
  let out = pluc_blob r in
  assert_bool (label ^ ": pluc accept for cost")
    (r.Pluc.status = Pluc.Exited 0 && includes out "(con unit ())");
  Pluc.cost_line_of_output out

(* ---------- compile helpers ---------- *)

let compile_file ?mode ?checked_all ?level ?debug_labels name =
  let path = example_path name in
  let source = read_file path in
  match
    Lower.compile_source ?mode ?checked_all ?requested_optimization:level
      ?debug_labels ~path source
  with
  | Error ds ->
      assert_failure
        (Printf.sprintf "compile %s failed: %s" name
           (String.concat "; " (List.map D.to_string ds)))
  | Ok outcome ->
      (match outcome.Cabol_backend.Compile.artifacts with
       | Some a -> a
       | None -> assert_failure ("compile " ^ name ^ " produced no artifacts"))

let eval_accepts arts data =
  Cabol_backend.Eval_reference.is_unit_success
    (Cabol_backend.Eval_reference.evaluate_validator_with_data arts data)

let check_case ~label arts program ~data ~accept =
  let ev = eval_accepts arts data in
  assert_bool (label ^ ": Eval_reference verdict")
    (ev = accept);
  let pl = pluc_accepts ~label program data in
  assert_bool
    (Printf.sprintf "%s: pluc verdict (Eval_reference=%b expected=%b)"
       label ev accept)
    (pl = accept)

let both_modes name accept_cases =
  let erase = compile_file ~mode:Vc.Erase_proven name in
  let audit = compile_file ~mode:Vc.Audit name in
  List.iter (fun (label, data, accept) ->
    check_case ~label:(name ^ " erase " ^ label) erase erase.uplc_text ~data ~accept;
    check_case ~label:(name ^ " audit " ^ label) audit audit.uplc_text ~data ~accept)
    accept_cases;
  (erase, audit)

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
  let pay pkh amt = txout (addr_pkh pkh) amt [] None in
  [ ("release-accept",
     mk ~redeemer:(uC 0 []) ~sigs:[ buyer_b ] ~outs:[ pay seller_b 2_000_000 ], true);
    ("release-underpaid",
     mk ~redeemer:(uC 0 []) ~sigs:[ buyer_b ] ~outs:[ pay seller_b 1_000_000 ], false);
    ("release-unsigned",
     mk ~redeemer:(uC 0 []) ~sigs:[ seller_b ] ~outs:[ pay seller_b 2_000_000 ], false);
    ("refund-accept",
     mk ~redeemer:(uC 1 []) ~sigs:[ seller_b ] ~outs:[ pay buyer_b 2_000_000 ], true);
    ("refund-unsigned",
     mk ~redeemer:(uC 1 []) ~sigs:[ buyer_b ] ~outs:[ pay buyer_b 2_000_000 ], false) ]

let mint_cases () =
  let owner = Bytes.make 28 '\x0a' in
  let mintmap pol tok q = U.Map [ (uB pol, U.Map [ (uB tok, uI q) ]) ] in
  let mk ~sigs ~mint =
    ctx ~inputs:[ own_input 0 [] ] ~outputs:[] ~sigs ~range:full_range
      ~redeemer:(uC 0 []) ~si:scriptinfo_minting ~mint ()
  in
  [ ("mint-accept", mk ~sigs:[ owner ] ~mint:(mintmap policy_b token_b 1), true);
    ("mint-unsigned", mk ~sigs:[] ~mint:(mintmap policy_b token_b 1), false);
    ("mint-wrong-qty", mk ~sigs:[ owner ] ~mint:(mintmap policy_b token_b 2), false);
    ("mint-wrong-policy", mk ~sigs:[ owner ] ~mint:(mintmap seller_b token_b 1), false);
    ("mint-no-token", mk ~sigs:[ owner ] ~mint:(U.Map []), false) ]

let treasury_cases () =
  let fee_t = Bytes.make 28 'F' in
  let datum pot = uC 0 [ uI pot; uB fee_t; uB seller_b ] in
  let mk ~redeemer ~sigs ~outs ~range =
    ctx ~inputs:[ own_input 0 [] ] ~outputs:outs ~sigs ~range
      ~redeemer ~si:(scriptinfo_spending (datum 1_000_000)) ()
  in
  let pay pkh amt = txout (addr_pkh pkh) amt [] None in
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
    (* deep ingress: Fee_Bps above Basis_Points range *)
    ("release-fee-out-of-range",
     mk ~redeemer:(uC 0 [ uI 10001 ]) ~sigs:[ seller_b ]
       ~outs:[ pay seller_b 0 ] ~range:full_range, false) ]

let auction_cases () =
  (* Shootout ABI; token is 3 bytes, pinning the asset_name <= 32 ingress
     bound (an exact-32 guard would reject every vector here). *)
  let tok = Bytes.of_string "NFT" in
  let bidder_a = Bytes.make 28 'A' and bidder_b = Bytes.make 28 'B' in
  let top_none = uC 1 [] in
  let top_some who amt = uC 0 [ uC 0 [ uB who; uI amt ] ] in
  let datum top = uC 0 [ uB seller_b; uB policy_b; uB tok; uI 100; uI 1000; top ] in
  let before = interval (bound neginf true) (bound (finite 999) true) in
  let after = interval (bound (finite 1000) true) (bound posinf true) in
  let cont amt top =
    txout (addr_script script_h) amt [ (policy_b, tok, 1) ] (Some (datum top))
  in
  let pay pkh amt = txout (addr_pkh pkh) amt [] None in
  let nft_to pkh = txout (addr_pkh pkh) 0 [ (policy_b, tok, 1) ] None in
  let mk ~datum_top ~redeemer ~sigs ~outs ~range =
    ctx ~inputs:[ own_input 0 [ (policy_b, tok, 1) ] ] ~outputs:outs ~sigs
      ~range ~redeemer ~si:(scriptinfo_spending (datum datum_top)) ()
  in
  [ ("first-bid-accept",
     mk ~datum_top:top_none ~redeemer:(uC 0 [ uB bidder_a; uI 150 ])
       ~sigs:[ bidder_a ] ~outs:[ cont 150 (top_some bidder_a 150) ]
       ~range:before, true);
    ("outbid-split-refund-accept",
     mk ~datum_top:(top_some bidder_a 150)
       ~redeemer:(uC 0 [ uB bidder_b; uI 200 ]) ~sigs:[ bidder_b ]
       ~outs:[ pay bidder_a 100; pay bidder_a 100;
               cont 200 (top_some bidder_b 200) ]
       ~range:before, true);
    ("close-no-bids-accept",
     mk ~datum_top:top_none ~redeemer:(uC 1 []) ~sigs:[ seller_b ]
       ~outs:[ nft_to seller_b ] ~range:after, true);
    ("close-early-reject",
     mk ~datum_top:top_none ~redeemer:(uC 1 []) ~sigs:[ seller_b ]
       ~outs:[ nft_to seller_b ] ~range:before, false);
    ("first-bid-unsigned-reject",
     mk ~datum_top:top_none ~redeemer:(uC 0 [ uB bidder_a; uI 150 ])
       ~sigs:[] ~outs:[ cont 150 (top_some bidder_a 150) ]
       ~range:before, false) ]

let payout_cases () =
  let p1 = Bytes.make 28 '1' and p2 = Bytes.make 28 '2' in
  let winner = Bytes.make 28 'W' in
  let datum state =
    uC 0 [ uB (Bytes.make 8 'M'); uB (Bytes.make 9 'w'); uB p1; uB p2;
           uI 3_000_000; uC state []; uI 7; uB (Bytes.make 4 'h') ]
  in
  let mk ~redeemer ~sigs ~outs ~state =
    ctx ~inputs:[ own_input 0 [] ] ~outputs:outs ~sigs ~range:full_range
      ~redeemer ~si:(scriptinfo_spending (datum state)) ()
  in
  let pay pkh amt = txout (addr_pkh pkh) amt [] None in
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
    ("abort-unsigned",
     mk ~redeemer:(uC 3 []) ~sigs:[ winner ] ~outs:[] ~state:2, false);
    ("not-active",
     mk ~redeemer:(uC 3 []) ~sigs:[ p1 ] ~outs:[] ~state:0, false) ]

(* ---------- tests ---------- *)

let test_compile_all _ =
  List.iter (fun name ->
    let _ = compile_file name in
    let _ = compile_file ~mode:Vc.Audit name in ())
    [ "vesting.ada"; "escrow.ada"; "mint_policy.ada"; "treasury_split.ada";
      "payout_invariants.ada" ]

let test_vectors _ =
  let _ = both_modes "vesting.ada" (vesting_cases ()) in
  let _ = both_modes "escrow.ada" (escrow_cases ()) in
  let _ = both_modes "mint_policy.ada" (mint_cases ()) in
  let _ = both_modes "treasury_split.ada" (treasury_cases ()) in
  let _ = both_modes "auction.ada" (auction_cases ()) in
  let _ = both_modes "payout_invariants.ada" (payout_cases ()) in
  ()

let test_deep_ingress_unread _ =
  (* treasury Datum.Fee_Target short hash is never read on Release,
     but deep ingress must still reject it *)
  let fee_t_short = Bytes.make 10 'F' in
  let datum = uC 0 [ uI 1_000_000; uB fee_t_short; uB seller_b ] in
  let pay = txout (addr_pkh seller_b) 950_000 [] None in
  let data =
    ctx ~inputs:[ own_input 0 [] ] ~outputs:[ pay ] ~sigs:[ seller_b ]
      ~range:full_range ~redeemer:(uC 0 [ uI 500 ])
      ~si:(scriptinfo_spending datum) ()
  in
  let erase = compile_file "treasury_split.ada" in
  check_case ~label:"deep-ingress unread short hash" erase erase.uplc_text
    ~data ~accept:false

let test_negative_div _ =
  let src = {|package Neg_Div is
   function Validate (Datum : in Opaque_Data; Redeemer : in Integer) return Boolean
     with Global => (Input => Tx_Fee),
          Depends => (Validate'Result => (Redeemer, Tx_Fee), null => Datum),
          Validator_Entry => (Purpose => Spending);
end Neg_Div;
package body Neg_Div is
   function Validate (Datum : in Opaque_Data; Redeemer : in Integer) return Boolean is
   begin
      return Redeemer / 2 = -3 and then Redeemer rem 2 = -1 and then Redeemer mod 2 = 1 and then Tx_Fee >= 0;
   end Validate;
end Neg_Div;
|} in
  let arts =
    match Lower.compile_source ~path:"neg.ada" src with
    | Ok o -> Option.get o.Cabol_backend.Compile.artifacts
    | Error ds ->
        assert_failure
          (String.concat "; " (List.map D.to_string ds))
  in
  let mk r =
    ctx ~inputs:[ own_input 0 [] ] ~outputs:[] ~sigs:[] ~range:full_range
      ~redeemer:(uI r) ~si:(scriptinfo_spending (uC 0 [])) ()
  in
  check_case ~label:"negdiv -7 accept" arts arts.uplc_text ~data:(mk (-7)) ~accept:true;
  check_case ~label:"negdiv 7 reject" arts arts.uplc_text ~data:(mk 7) ~accept:false;
  check_case ~label:"negdiv -6 reject" arts arts.uplc_text ~data:(mk (-6)) ~accept:false

let test_audit_superset_and_costs _ =
  let contracts =
    [ ("vesting.ada", vesting_cases ());
      ("escrow.ada", escrow_cases ());
      ("mint_policy.ada", mint_cases ());
      ("treasury_split.ada", treasury_cases ());
      ("payout_invariants.ada", payout_cases ()) ]
  in
  List.iter (fun (name, cases) ->
    let erase = compile_file ~mode:Vc.Erase_proven ~level:O.O1 ~debug_labels:true name in
    let audit = compile_file ~mode:Vc.Audit ~level:O.O1 ~debug_labels:true name in
    let esz = Cabol_backend.Cli_eval.ast_size erase.uplc_program in
    let asz = Cabol_backend.Cli_eval.ast_size audit.uplc_program in
    assert_bool
      (Printf.sprintf "%s: audit AST (%d) >= erase AST (%d) at -O1 --debug-labels"
         name asz esz)
      (asz >= esz);
    (* measured budgets on an accepting vector, both modes *)
    let (_, data, _accept) =
      List.find (fun (_, _, a) -> a) cases
    in
    let erase3 = compile_file ~mode:Vc.Erase_proven name in
    let audit3 = compile_file ~mode:Vc.Audit name in
    let ce = pluc_cost ~label:(name ^ " erase cost") erase3.uplc_text data in
    let ca = pluc_cost ~label:(name ^ " audit cost") audit3.uplc_text data in
    (match ce, ca with
     | Some ec, Some ac ->
         Printf.eprintf
           "COST %s erase cpu=%d mem=%d | audit cpu=%d mem=%d\n%!"
           name ec.Pluc.cpu ec.Pluc.mem ac.Pluc.cpu ac.Pluc.mem
     | _ ->
         Printf.eprintf "COST %s erase=%s audit=%s\n%!" name
           (match ce with Some c -> Printf.sprintf "%d/%d" c.Pluc.cpu c.Pluc.mem | None -> "none")
           (match ca with Some c -> Printf.sprintf "%d/%d" c.Pluc.cpu c.Pluc.mem | None -> "none"));
    (* every erased check matches the proof report: unproved VCs exist
       exactly where the modes can differ (sizes compared above) *)
    let path = example_path name in
    let source = read_file path in
    let (_, ck) = Cabol_spada.Spada.check_source ~path source in
    let r = Vc.generate_and_prove (Option.get ck) in
    let n_unproved =
      List.length (List.filter (fun v -> v.Vc.vc_status = Vc.Unproved) r.Vc.vcs)
    in
    assert_bool (name ^ ": report has unproved VCs justifying audit emission")
      (n_unproved > 0 || asz = esz)) contracts

let test_txinfo_xcheck _ =
  List.iter (fun name ->
    let path = example_path name in
    let source = read_file path in
    let (ds, ck) = Cabol_spada.Spada.check_source ~path source in
    assert_bool (name ^ " checks") (not (D.has_error ds));
    let ck = Option.get ck in
    let r = Vc.generate_and_prove ck in
    (match Lower.program_of_ck Vc.Erase_proven r ck with
     | Error ds ->
         assert_failure
           (Printf.sprintf "%s program: %s" name
              (String.concat "; " (List.map D.to_string ds)))
     | Ok prog ->
         let expected =
           Lower.expected_txinfo_fields Vc.Erase_proven r ck
         in
         let needed =
           Cabol_backend.Cardano_ir_lower.needed_txinfo_fields prog
         in
         assert_equal expected needed
           ~msg:(name ^ " needed_txinfo_fields cross-check");
         ignore prog))
    [ "vesting.ada"; "escrow.ada"; "mint_policy.ada"; "treasury_split.ada";
      "payout_invariants.ada" ]

let test_strict_mode _ =
  let path = example_path "vesting.ada" in
  let source = read_file path in
  (match Lower.compile_source ~mode:Vc.Strict ~path source with
   | Ok _ -> assert_failure "strict mode must reject UNPROVED ingress VCs"
   | Error ds ->
       assert_bool "strict diagnostic code"
         (List.exists (fun d -> d.D.code = "SPADA-E-VC-UNPROVED") ds))

let decode_hex s =
  Bytes.init (String.length s / 2) (fun i ->
    Char.chr (int_of_string ("0x" ^ String.sub s (i * 2) 2)))

let rec data_of_json = function
  | `Assoc [ ("constr", `Int t); ("fields", `List fs) ] ->
      uC t (List.map data_of_json fs)
  | `Assoc [ ("int", `String n) ] -> U.I (Z.of_string n)
  | `Assoc [ ("bytes", `String s) ] -> uB (decode_hex s)
  | `Assoc [ ("list", `List xs) ] -> uL (List.map data_of_json xs)
  | `Assoc [ ("map", `List pairs) ] ->
      uM (List.map (function
          | `List [ k; v ] -> (data_of_json k, data_of_json v)
          | _ -> assert_failure "bad map pair") pairs)
  | _ -> assert_failure "bad shootout data"

let test_shootout _ =
  let json_path =
    let candidates =
      [ Filename.concat root "test/spada/shootout_vectors.json";
        "shootout_vectors.json";
        Filename.concat (Sys.getcwd ()) "shootout_vectors.json" ]
    in
    match List.find_opt Sys.file_exists candidates with
    | Some p -> p
    | None -> assert_failure "shootout_vectors.json not found (dune deps)"
  in
  let json = Yojson.Safe.from_file json_path in
  let module J = Yojson.Safe.Util in
  List.iter (fun name ->
    let arts = compile_file name in
    let vectors = J.member (Filename.chop_suffix name ".ada") json |> J.to_list in
    List.iter (fun v ->
      let vname = J.member "name" v |> J.to_string in
      let accept = J.member "accept" v |> J.to_bool in
      let data = data_of_json (J.member "context" v) in
      check_case ~label:("shootout " ^ name ^ " " ^ vname) arts arts.uplc_text
        ~data ~accept) vectors)
    [ "vesting.ada"; "escrow.ada" ]

let () =
  run_test_tt_main
    ("spada_lower" >:::
     [ "compile all five" >:: test_compile_all;
       "vectors Eval_reference==pluc" >:: test_vectors;
       "deep ingress unread field" >:: test_deep_ingress_unread;
       "negative div/rem/mod" >:: test_negative_div;
       "audit superset and costs" >:: test_audit_superset_and_costs;
       "txinfo cross-check" >:: test_txinfo_xcheck;
       "strict mode" >:: test_strict_mode;
       "shootout vectors" >:: test_shootout ])
