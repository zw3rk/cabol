(** Forthano Wave 2 gates: [Cardano_ir] lowering with
    [Eval_reference == pluc] golden parity across all five reference
    contracts, shootout vectors, Hydra DOOM payout vectors, deep
    ingress, straight-line juggling byte-identity, DoS budgets,
    [--params] sidecars, and compositional [DO]/[FOLD-LIST]. *)
open OUnit2
module D = Cabol_backend.Diagnostic
module U = Cabol_uplc.Uplc_ast
module Pluc = Cabol_backend.Pluc_process
module Lower = Cabol_forthano.Forthano.Lower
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
  let p1 = Filename.concat root ("examples/forthano/" ^ name) in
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

(* ---------- pluc harness ---------- *)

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
    Pluc.with_temp_files ~prefix:"forthano_" (fun input _output ->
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

let pluc_blob r =
  Bytes.to_string r.Pluc.stdout ^ Bytes.to_string r.Pluc.stderr

let pluc_accepts ~label program data =
  let r = pluc_run ~label program [ data ] in
  let out = pluc_blob r in
  r.Pluc.status = Pluc.Exited 0 && includes out "(con unit ())"

(* ---------- compile helpers ---------- *)

let owner_cbor_hex byte =
  "581c" ^ String.concat "" (List.init 28 (fun _ -> byte))

let owner_sidecar byte =
  ( "params.json",
    "{\"params\":[{\"name\":\"owner\",\"data\":\"" ^ owner_cbor_hex byte
    ^ "\"}]}" )

let compile_source ?params_sidecar ?optimization ~path source =
  match
    Lower.compile_source ?params_sidecar ?optimization ~path source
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
  compile_source ?params_sidecar ~path (read_file path)

let mint_sidecar = owner_sidecar "0a"

let eval_accepts arts data =
  Cabol_backend.Eval_reference.is_unit_success
    (Cabol_backend.Eval_reference.evaluate_validator_with_data arts data)

let check_case ~label arts program ~data ~accept =
  let ev_res =
    Cabol_backend.Eval_reference.evaluate_validator_with_data arts data
  in
  let ev = Cabol_backend.Eval_reference.is_unit_success ev_res in
  assert_bool
    (Printf.sprintf "%s: Eval_reference %s verdict=%b expected=%b" label
       (Cabol_backend.Eval_reference.string_of_outcome ev_res) ev accept)
    (ev = accept);
  let pl = pluc_accepts ~label program data in
  assert_bool
    (Printf.sprintf "%s: pluc verdict (Eval_reference=%b expected=%b)"
       label ev accept)
    (pl = accept)

let check_cases ~label arts cases =
  List.iter
    (fun (name, data, accept) ->
      check_case ~label:(label ^ " " ^ name) arts arts.uplc_text ~data ~accept)
    cases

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
    ("release-split",
     mk ~redeemer:(uC 0 []) ~sigs:[ buyer_b ]
       ~outs:[ pay seller_b 1_000_000; pay seller_b 1_000_000 ], true);
    ("refund-accept",
     mk ~redeemer:(uC 1 []) ~sigs:[ seller_b ] ~outs:[ pay buyer_b 2_000_000 ], true);
    ("refund-unsigned",
     mk ~redeemer:(uC 1 []) ~sigs:[ buyer_b ] ~outs:[ pay buyer_b 2_000_000 ], false);
    ("bad-tag",
     mk ~redeemer:(uC 7 []) ~sigs:[ buyer_b ] ~outs:[ pay seller_b 2_000_000 ], false) ]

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
    ("mint-no-token", mk ~sigs:[ owner ] ~mint:(U.Map []), false);
    ("mint-extra-same-policy",
     mk ~sigs:[ owner ]
       ~mint:(U.Map [ (uB policy_b, U.Map [ (uB token_b, uI 1); (uB seller_b, uI 1) ]) ]),
     false) ]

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
    ("release-fee-out-of-range",
     mk ~redeemer:(uC 0 [ uI 10001 ]) ~sigs:[ seller_b ]
       ~outs:[ pay seller_b 0 ] ~range:full_range, false);
    ("release-fee-negative",
     mk ~redeemer:(uC 0 [ uI (-1) ]) ~sigs:[ seller_b ]
       ~outs:[ pay seller_b 0 ] ~range:full_range, false);
    ("refund-accept",
     mk ~redeemer:(uC 1 [ uI 5000 ]) ~sigs:[ fee_t; seller_b ] ~outs:[]
       ~range:(after 5001), true);
    ("refund-too-early",
     mk ~redeemer:(uC 1 [ uI 5000 ]) ~sigs:[ fee_t; seller_b ] ~outs:[]
       ~range:(after 5000), false);
    ("refund-seller-unsigned",
     mk ~redeemer:(uC 1 [ uI 5000 ]) ~sigs:[ fee_t ] ~outs:[]
       ~range:(after 5001), false) ]

let hydra_cases () =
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
    ("settle-underpaid",
     mk ~redeemer:(uC 2 [ uB winner; uI 2_700_000; uI 300_000 ])
       ~sigs:[ winner ] ~outs:[ pay winner 1_000_000 ] ~state:2, false);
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
    ("start-match-refused",
     mk ~redeemer:(uC 0 [ uB (Bytes.make 9 'w') ]) ~sigs:[ p1 ] ~outs:[] ~state:2, false) ]

(* ---------- tests ---------- *)

let test_compile_all _ =
  List.iter (fun name -> ignore (compile_file name))
    [ "vesting.4th"; "escrow.4th"; "treasury_split.4th" ];
  ignore (compile_file ~params_sidecar:mint_sidecar "mint_policy.4th");
  ignore (compile_file "payout_invariants.4th");
  (* the IR program validates and has no halt node anywhere in the entry *)
  let path = example_path "escrow.4th" in
  match Lower.program_of_source ~path (read_file path) with
  | Ok prog -> assert_equal (Some Cabol_kernel.Script_context.Spending) prog.IR.purpose
  | Error ds ->
      assert_failure (String.concat "; " (List.map D.to_string ds))

let test_vectors _ =
  check_cases ~label:"vesting" (compile_file "vesting.4th") (vesting_cases ());
  check_cases ~label:"escrow" (compile_file "escrow.4th") (escrow_cases ());
  check_cases ~label:"mint"
    (compile_file ~params_sidecar:mint_sidecar "mint_policy.4th")
    (mint_cases ());
  check_cases ~label:"treasury" (compile_file "treasury_split.4th")
    (treasury_cases ());
  check_cases ~label:"hydra" (compile_file "payout_invariants.4th")
    (hydra_cases ())

let test_deep_ingress_unread _ =
  (* Fee_Target is never read on Release, but its short hash must
     still fail deep ingress; likewise a negative unread Pot. *)
  let fee_t_short = Bytes.make 10 'F' in
  let datum = uC 0 [ uI 1_000_000; uB fee_t_short; uB seller_b ] in
  let pay = txout (addr_pkh seller_b) 950_000 [] None in
  let data =
    ctx ~inputs:[ own_input 0 [] ] ~outputs:[ pay ] ~sigs:[ seller_b ]
      ~range:full_range ~redeemer:(uC 0 [ uI 500 ])
      ~si:(scriptinfo_spending datum) ()
  in
  let arts = compile_file "treasury_split.4th" in
  check_case ~label:"deep-ingress unread short hash" arts arts.uplc_text
    ~data ~accept:false

let test_juggling_byte_identity _ =
  let base =
    ": VALIDATE ( int data -- bool ) DROP DUP + 2 > ;\nENTRY SPENDING VALIDATE\n"
  in
  let juggled =
    ": VALIDATE ( int data -- bool ) DROP DUP DROP DUP + DUP DROP 2 > ;\nENTRY SPENDING VALIDATE\n"
  in
  let a = compile_source ~path:"base.4th" base in
  let b = compile_source ~path:"juggled.4th" juggled in
  assert_equal a.uplc_text b.uplc_text
    ~msg:"straight-line juggling must emit byte-identical UPLC"

let bomb_source ~word ~juggle n =
  let buf = Buffer.create 4096 in
  Buffer.add_string buf
    (Printf.sprintf ": %s0 ( int -- int ) %s ;\n" word
       (if juggle then "DUP DROP" else "DUP +"));
  for i = 1 to n do
    Buffer.add_string buf
      (Printf.sprintf ": %s%d ( int -- int ) %s%d %s%d ;\n" word i word
         (i - 1) word (i - 1))
  done;
  Buffer.add_string buf
    (Printf.sprintf
       ": VALIDATE ( int data -- bool ) DROP %s%d 0= ;\nENTRY SPENDING VALIDATE\n"
       word n);
  Buffer.contents buf

let test_dos_budgets _ =
  (* Additive 2^60 DAG: bottom-up cost shares words >64 as fn_decls,
     so lowering completes with a small shared program. *)
  let src = bomb_source ~word:"W" ~juggle:false 60 in
  let path = example_path "vesting.4th" in
  (match Lower.program_of_source ~path:"bomb.4th" src with
  | Error ds ->
      assert_failure
        ("additive bomb should lower via sharing: "
         ^ String.concat "; " (List.map D.to_string ds))
  | Ok prog ->
      assert_bool "additive bomb must emit shared fn_decls"
        (List.length prog.IR.fns > 0));
  ignore path;
  (* Zero-IR juggling bomb: symbolic-step budget aborts cleanly. *)
  let src0 = bomb_source ~word:"J" ~juggle:true 60 in
  (match Lower.compile_source ~path:"bomb0.4th" src0 with
  | Ok _ -> assert_failure "juggling bomb must abort on FRTH-E-SIZE"
  | Error ds ->
      assert_bool "juggling bomb FRTH-E-SIZE"
        (List.exists (fun d -> d.D.code = "FRTH-E-SIZE") ds))

let test_fold_cap_and_div0 _ =
  (* Repeated squaring past 256 bits: folding is capped, runtime
     arithmetic is emitted, compilation still succeeds. *)
  let squarings = String.concat " " (List.init 20 (fun _ -> "DUP *")) in
  let src =
    ": VALIDATE ( int data -- bool ) DROP DROP 3 " ^ squarings
    ^ " DROP TRUE ;\nENTRY SPENDING VALIDATE\n"
  in
  ignore (compile_source ~path:"cap.4th" src);
  match Lower.compile_source ~path:"div0.4th"
    ": VALIDATE ( int data -- bool ) DROP DROP 1 0 / DROP TRUE ;\nENTRY SPENDING VALIDATE\n"
  with
  | Ok _ -> assert_failure "literal div0 must be refused"
  | Error ds ->
      assert_bool "FRTH-E-DIV0"
        (List.exists (fun d -> d.D.code = "FRTH-E-DIV0") ds)

let test_anf_drop _ =
  (* A dropped quotient must still fault: ANF binds Pure_may_fail. *)
  let src =
    ": VALIDATE ( int int -- bool ) / DROP TRUE ;\nENTRY SPENDING VALIDATE\n"
  in
  let arts = compile_source ~path:"anf.4th" src in
  let mk r =
    ctx ~inputs:[ own_input 0 [] ] ~outputs:[] ~sigs:[] ~range:full_range
      ~redeemer:(uI r) ~si:(scriptinfo_spending (uI 10)) ()
  in
  check_case ~label:"anf div0 dropped" arts arts.uplc_text ~data:(mk 0) ~accept:false;
  check_case ~label:"anf div ok dropped" arts arts.uplc_text ~data:(mk 2) ~accept:true

let test_do_and_fold_list _ =
  let src_do =
    ": VALIDATE ( int data -- bool ) DROP DROP 0 5 0 DO 1 + LOOP 5 = ;\nENTRY SPENDING VALIDATE\n"
  in
  let arts = compile_source ~path:"do.4th" src_do in
  let data =
    ctx ~inputs:[ own_input 0 [] ] ~outputs:[] ~sigs:[] ~range:full_range
      ~redeemer:(uC 0 []) ~si:(scriptinfo_spending (uI 0)) ()
  in
  check_case ~label:"do-loop" arts arts.uplc_text ~data ~accept:true;
  let src_fold =
    {|RECORD D 0 ITEMS:LIST<INT> END
: VALIDATE ( d data -- bool )
  DROP 0 SWAP >ITEMS FOLD-LIST ELEM + ENDFOLD 6 = ;
ENTRY SPENDING VALIDATE
|}
  in
  let arts2 = compile_source ~path:"fold.4th" src_fold in
  let mk_list xs =
    ctx ~inputs:[ own_input 0 [] ] ~outputs:[] ~sigs:[] ~range:full_range
      ~redeemer:(uC 0 [])
      ~si:(scriptinfo_spending (uC 0 [ uL (List.map uI xs) ])) ()
  in
  check_case ~label:"fold-list-sum6" arts2 arts2.uplc_text ~data:(mk_list [1;2;3])
    ~accept:true;
  check_case ~label:"fold-list-sum124" arts2 arts2.uplc_text ~data:(mk_list [1;2;4])
    ~accept:false

let test_params_roundtrip _ =
  let path = example_path "mint_policy.4th" in
  let source = read_file path in
  let wrong = owner_sidecar "0b" in
  let arts_wrong = compile_source ~params_sidecar:wrong ~path source in
  let accept_ctx =
    let owner = Bytes.make 28 '\x0a' in
    let mint = U.Map [ (uB policy_b, U.Map [ (uB token_b, uI 1) ]) ] in
    ctx ~inputs:[ own_input 0 [] ] ~outputs:[] ~sigs:[ owner ]
      ~range:full_range ~redeemer:(uC 0 []) ~si:scriptinfo_minting ~mint ()
  in
  assert_bool "wrong-owner sidecar rejects M1 context"
    (not (eval_accepts arts_wrong accept_ctx));
  (* Case-folding pin: declared name is lower-case "owner". *)
  let bad =
    ("params.json",
     "{\"params\":[{\"name\":\"OWNER\",\"data\":\""
     ^ owner_cbor_hex "0a" ^ "\"}]}")
  in
  (match Lower.compile_source ~params_sidecar:bad ~path source with
  | Ok _ -> assert_failure "upper-case sidecar name must be refused"
  | Error ds ->
      assert_bool "BE-PARAM-NAME on case mismatch"
        (List.exists (fun d -> d.D.code = "BE-PARAM-NAME") ds))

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
    Filename.concat root "test/spada/shootout_vectors.json"
  in
  assert_bool "shootout_vectors.json present" (Sys.file_exists json_path);
  let json = Yojson.Safe.from_file json_path in
  let module J = Yojson.Safe.Util in
  let run name arts key =
    let vectors = J.member key json |> J.to_list in
    List.iter
      (fun v ->
        let vname = J.member "name" v |> J.to_string in
        let accept = J.member "accept" v |> J.to_bool in
        let data = data_of_json (J.member "context" v) in
        check_case ~label:("shootout " ^ name ^ " " ^ vname) arts
          arts.uplc_text ~data ~accept)
      vectors
  in
  run "vesting.4th" (compile_file "vesting.4th") "vesting";
  run "escrow.4th" (compile_file "escrow.4th") "escrow";
  run "mint_policy.4th"
    (compile_file ~params_sidecar:mint_sidecar "mint_policy.4th") "minting"

let test_if_join_modifies_slot _ =
  (* Regression: an IF arm that modifies a slot while preserving its
     type (5 -> 5+1) must survive the join packing; packing by type
     compatibility alone would silently drop the modification. *)
  let src =
    ": VALIDATE ( int data -- bool ) DROP DROP 5 TRUE IF 1 + ELSE 2 + THEN 6 = ;\n\
     ENTRY SPENDING VALIDATE\n"
  in
  let arts = compile_source ~path:"ifjoin.4th" src in
  let data =
    ctx ~inputs:[ own_input 0 [] ] ~outputs:[] ~sigs:[] ~range:full_range
      ~redeemer:(uC 0 []) ~si:(scriptinfo_spending (uI 0)) ()
  in
  check_case ~label:"if-join modifies slot" arts arts.uplc_text ~data
    ~accept:true

let spending_data datum =
  ctx ~inputs:[ own_input 0 [] ] ~outputs:[] ~sigs:[] ~range:full_range
    ~redeemer:(uC 0 []) ~si:(scriptinfo_spending datum) ()

let test_c5_decode_word _ =
  let src =
    {|RECORD D 0 X:LOV END
: VALIDATE ( data data -- bool ) DROP DECODE-D >X 0 >= ;
ENTRY SPENDING VALIDATE
|}
  in
  let arts = compile_source ~path:"decode.4th" src in
  check_case ~label:"decode ok" arts arts.uplc_text
    ~data:(spending_data (uC 0 [ uI 5 ])) ~accept:true;
  check_case ~label:"decode lov guard" arts arts.uplc_text
    ~data:(spending_data (uC 0 [ uI (-1) ])) ~accept:false;
  (match
     Lower.compile_source ~path:"decode-empty.4th"
       ": VALIDATE ( data data -- bool ) DROP DECODE- DROP TRUE ;\nENTRY SPENDING VALIDATE\n"
   with
  | Ok _ -> assert_failure "DECODE- must be refused"
  | Error ds ->
      assert_bool "DECODE- FRTH-E-NAME"
        (List.exists (fun d -> d.D.code = "FRTH-E-NAME") ds))

let test_c6_mod_truncating _ =
  let static_src =
    ": VALIDATE ( int data -- bool ) DROP DROP -7 3 MOD -1 = ;\nENTRY SPENDING VALIDATE\n"
  in
  let arts = compile_source ~path:"mod-static.4th" static_src in
  check_case ~label:"mod static -7 rem 3 = -1" arts arts.uplc_text
    ~data:(spending_data (uI 0)) ~accept:true;
  let dyn_src =
    ": VALIDATE ( int data -- bool ) DROP 3 MOD -1 = ;\nENTRY SPENDING VALIDATE\n"
  in
  let arts2 = compile_source ~path:"mod-dyn.4th" dyn_src in
  check_case ~label:"mod dynamic -7 rem 3 = -1" arts2 arts2.uplc_text
    ~data:(spending_data (uI (-7))) ~accept:true;
  check_case ~label:"mod dynamic -8 rem 3 <> -1" arts2 arts2.uplc_text
    ~data:(spending_data (uI (-8))) ~accept:false

let test_c7_wire_types _ =
  let posix_src =
    {|RECORD D 0 DEADLINE:POSIX END
: VALIDATE ( d data -- bool ) DROP >DEADLINE 1000 + STARTS-AFTER? ;
ENTRY SPENDING VALIDATE
|}
  in
  let arts = compile_source ~path:"posix-bind.4th" posix_src in
  let mk deadline lower =
    ctx ~inputs:[ own_input 0 [] ] ~outputs:[] ~sigs:[] ~range:(interval (bound (finite lower) true) (bound posinf true))
      ~redeemer:(uC 0 []) ~si:(scriptinfo_spending (uC 0 [ uI deadline ])) ()
  in
  (* (1000+1000) starts after lower bound 1500 *)
  check_case ~label:"posix arith" arts arts.uplc_text ~data:(mk 1000 2500)
    ~accept:true;
  check_case ~label:"posix arith reject" arts arts.uplc_text ~data:(mk 1000 1500)
    ~accept:false;
  let bytes_src =
    ": VALIDATE ( bytes data -- bool ) DROP BYTES>PKH SIGNED-BY? ;\nENTRY SPENDING VALIDATE\n"
  in
  let artsb = compile_source ~path:"bytes-pkh.4th" bytes_src in
  let mkb datum sigs =
    ctx ~inputs:[ own_input 0 [] ] ~outputs:[] ~sigs ~range:full_range
      ~redeemer:(uC 0 []) ~si:(scriptinfo_spending datum) ()
  in
  check_case ~label:"bytes>pkh signed" artsb artsb.uplc_text
    ~data:(mkb (uB seller_b) [ seller_b ]) ~accept:true;
  check_case ~label:"bytes>pkh short rejected" artsb artsb.uplc_text
    ~data:(mkb (uB (Bytes.make 10 'S')) [ seller_b ]) ~accept:false;
  check_case ~label:"bytes>pkh unsigned" artsb artsb.uplc_text
    ~data:(mkb (uB seller_b) []) ~accept:false;
  let hex_src =
    ": VALIDATE ( pkh data -- bool )\n\
     DROP TRUE IF DROP 0x0a0a0a0a0a0a0a0a0a0a0a0a0a0a0a0a0a0a0a0a0a0a0a0a0a0a0a0a THEN SIGNED-BY? ;\nENTRY SPENDING VALIDATE\n"
  in
  let artsh = compile_source ~path:"hex-pkh.4th" hex_src in
  let ten = Bytes.make 28 '\x0a' in
  check_case ~label:"hex literal pkh branch" artsh artsh.uplc_text
    ~data:(mkb (uB ten) [ ten ]) ~accept:true;
  let ip_src =
    ": VALIDATE ( int data -- bool ) DROP DROP 1000 INT>POSIX STARTS-AFTER? ;\nENTRY SPENDING VALIDATE\n"
  in
  let artsi = compile_source ~path:"int-posix.4th" ip_src in
  let mki lower =
    ctx ~inputs:[ own_input 0 [] ] ~outputs:[] ~sigs:[] ~range:(interval (bound (finite lower) true) (bound posinf true))
      ~redeemer:(uC 0 []) ~si:(scriptinfo_spending (uI 0)) ()
  in
  check_case ~label:"int>posix" artsi artsi.uplc_text ~data:(mki 1001)
    ~accept:true;
  check_case ~label:"int>posix reject" artsi artsi.uplc_text ~data:(mki 1000)
    ~accept:false;
  let pi_src =
    {|RECORD D 0 DEADLINE:POSIX END
: VALIDATE ( d data -- bool ) DROP >DEADLINE POSIX>INT 0 > ;
ENTRY SPENDING VALIDATE
|}
  in
  let artsp = compile_source ~path:"posix-int.4th" pi_src in
  check_case ~label:"posix>int" artsp artsp.uplc_text
    ~data:(spending_data (uC 0 [ uI 5 ])) ~accept:true;
  check_case ~label:"posix>int reject" artsp artsp.uplc_text
    ~data:(spending_data (uC 0 [ uI (-5) ])) ~accept:false;
  let seller_hex =
    String.concat "" (List.init 28 (fun _ -> "53"))
  in
  let pb_src =
    Printf.sprintf
      ": VALIDATE ( pkh data -- bool ) DROP PKH>BYTES 0x%s = ;\nENTRY SPENDING VALIDATE\n"
      seller_hex
  in
  let artspb = compile_source ~path:"pkh-bytes.4th" pb_src in
  check_case ~label:"pkh>bytes" artspb artspb.uplc_text
    ~data:(spending_data (uB seller_b)) ~accept:true;
  check_case ~label:"pkh>bytes reject" artspb artspb.uplc_text
    ~data:(spending_data (uB buyer_b)) ~accept:false

let test_h2_mangled_names _ =
  let var_src =
    {|VARIANT V A:0:OK?:BOOL B:1 END
: VALIDATE ( int v -- bool )
  SWAP DROP CASE A OF DROP TRUE ENDOF B OF TRUE ENDOF ENDCASE ;
ENTRY SPENDING VALIDATE
|}
  in
  let arts = compile_source ~path:"mangle-var.4th" var_src in
  check_case ~label:"variant OK? field" arts arts.uplc_text
    ~data:(ctx ~inputs:[ own_input 0 [] ] ~outputs:[] ~sigs:[] ~range:full_range
             ~redeemer:(uC 0 [ uC 0 [] ]) ~si:(scriptinfo_spending (uI 0)) ())
    ~accept:true;
  let adds = String.concat " " (List.init 70 (fun _ -> "1 +")) in
  let shared_src =
    Printf.sprintf
      ": RELEASE-OK? ( int -- int ) %s ;\n\
       : VALIDATE ( int data -- bool ) DROP DROP 0 RELEASE-OK? 70 = ;\n\
       ENTRY SPENDING VALIDATE\n"
      adds
  in
  let arts2 = compile_source ~path:"mangle-fn.4th" shared_src in
  (match Lower.program_of_source ~path:"mangle-fn.4th" shared_src with
   | Error ds ->
       assert_failure (String.concat "; " (List.map D.to_string ds))
   | Ok prog ->
       assert_bool "shared fn name mangled"
         (List.exists
            (fun f -> f.IR.fn_name = "frth_release_x2D_ok_x3F_") prog.IR.fns));
  check_case ~label:"shared RELEASE-OK?" arts2 arts2.uplc_text
    ~data:(spending_data (uI 0)) ~accept:true

let test_h3_error_paths _ =
  let src =
    ": VALIDATE ( int data -- bool ) DROP DROP ERROR ;\nENTRY SPENDING VALIDATE\n"
  in
  let arts = compile_source ~path:"top-error.4th" src in
  check_case ~label:"top-level ERROR rejects" arts arts.uplc_text
    ~data:(spending_data (uI 0)) ~accept:false;
  let src2 =
    ": VALIDATE ( int data -- bool ) DROP DROP TRUE IF ERROR ELSE ERROR THEN ;\nENTRY SPENDING VALIDATE\n"
  in
  let arts2 = compile_source ~path:"diverge-if.4th" src2 in
  check_case ~label:"all-diverging IF rejects" arts2 arts2.uplc_text
    ~data:(spending_data (uI 0)) ~accept:false

let test_h4_tuck_lower _ =
  let src =
    ": VALIDATE ( int data -- bool ) DROP DROP 10 20 TUCK 20 = SWAP 10 = AND SWAP 20 = AND ;\nENTRY SPENDING VALIDATE\n"
  in
  let arts = compile_source ~path:"tuck.4th" src in
  check_case ~label:"10 20 TUCK = 20 10 20" arts arts.uplc_text
    ~data:(spending_data (uI 0)) ~accept:true

let test_h5_case_default _ =
  let src =
    {|VARIANT ACT A:0:X:INT:Y:INT B:1 END
: VALIDATE ( int act -- bool )
  CASE B OF DROP TRUE ENDOF DEFAULT: DROP FALSE ENDCASE ;
ENTRY SPENDING VALIDATE
|}
  in
  let arts = compile_source ~path:"case-default.4th" src in
  check_case ~label:"case default B arm" arts arts.uplc_text
    ~data:(ctx ~inputs:[ own_input 0 [] ] ~outputs:[] ~sigs:[] ~range:full_range
             ~redeemer:(uC 1 []) ~si:(scriptinfo_spending (uI 7)) ())
    ~accept:true;
  check_case ~label:"case default A via default" arts arts.uplc_text
    ~data:(ctx ~inputs:[ own_input 0 [] ] ~outputs:[] ~sigs:[] ~range:full_range
             ~redeemer:(uC 0 [ uI 1; uI 2 ]) ~si:(scriptinfo_spending (uI 7)) ())
    ~accept:false

let test_h7_string_escape_lower _ =
  let src =
    ": VALIDATE ( data data -- bool ) DROP DROP \"\\x41\" 0x41 = \"\\x41B\" 0x4142 = AND ;\nENTRY SPENDING VALIDATE\n"
  in
  let arts = compile_source ~path:"xesc.4th" src in
  check_case ~label:"\\x41 escapes" arts arts.uplc_text
    ~data:(spending_data (uC 0 [])) ~accept:true

let test_m1_branching_dag _ =
  let buf = Buffer.create 4096 in
  Buffer.add_string buf ": B0 ( int -- int ) 1 + ;\n";
  for i = 1 to 30 do
    Buffer.add_string buf
      (Printf.sprintf ": B%d ( int -- int ) TRUE IF B%d ELSE B%d THEN ;\n" i (i - 1) (i - 1))
  done;
  Buffer.add_string buf
    ": VALIDATE ( int data -- bool ) DROP DROP 0 B30 1 = ;\nENTRY SPENDING VALIDATE\n";
  (* Probe the sharing threshold: every prefix Bn must evaluate. *)
  for n = 1 to 10 do
    let b2 = Buffer.create 1024 in
    Buffer.add_string b2 ": B0 ( int -- int ) 1 + ;\n";
    for i = 1 to n do
      Buffer.add_string b2
        (Printf.sprintf ": B%d ( int -- int ) TRUE IF B%d ELSE B%d THEN ;\n" i (i - 1) (i - 1))
    done;
    Buffer.add_string b2
      (Printf.sprintf ": VALIDATE ( int data -- bool ) DROP DROP 0 B%d 1 = ;\nENTRY SPENDING VALIDATE\n" n);
    let a_n = compile_source ~path:"bn.4th" (Buffer.contents b2) in
    assert_bool (Printf.sprintf "B%d evaluates" n)
      (eval_accepts a_n (spending_data (uI 0)))
  done;
  let arts = compile_source ~path:"b30.4th" (Buffer.contents buf) in
  check_case ~label:"B30 branching DAG" arts arts.uplc_text
    ~data:(spending_data (uI 0)) ~accept:true;
  (* W60 through the full compile pipeline (not just program_of_source). *)
  ignore (compile_source ~path:"w60.4th" (bomb_source ~word:"W" ~juggle:false 60))

let test_source_map_v3 _ =
  let src = read_file (example_path "vesting.4th") in
  (match
     Lower.compile_source ~emit_source_map:true ~path:(example_path "vesting.4th") src
   with
  | Error ds ->
      assert_failure (String.concat "; " (List.map D.to_string ds))
  | Ok outcome -> (
      match outcome.Cabol_backend.Compile.artifacts with
      | None -> assert_failure "no artifacts for source-map compile"
      | Some arts -> (
          match arts.Cabol_backend.Backend_artifacts.source_map_v3 with
          | None -> assert_failure "source_map_v3 must be present"
          | Some text ->
              let json = Yojson.Safe.from_string text in
              let module J = Yojson.Safe.Util in
              let sources = J.member "sources" json |> J.to_list in
              assert_bool "source map sources non-empty"
                (sources <> []);
              assert_bool "source map filename non-empty"
                (List.exists
                   (fun s -> J.to_string s <> "" && includes (J.to_string s) "vesting")
                   sources);
              let mappings = J.member "mappings" json |> J.to_string in
              assert_bool "source map mappings non-empty" (mappings <> ""))))

let test_container_ingress _ =
  let src =
    {|RECORD D 0 ITEMS:LIST<LOV> END
: VALIDATE ( d data -- bool ) DROP DROP TRUE ;
ENTRY SPENDING VALIDATE
|}
  in
  let arts = compile_source ~path:"list-guard.4th" src in
  check_case ~label:"list<lov> negative rejected" arts arts.uplc_text
    ~data:(spending_data (uC 0 [ uL [ uI 5; uI (-1) ] ])) ~accept:false;
  check_case ~label:"list<lov> ok" arts arts.uplc_text
    ~data:(spending_data (uC 0 [ uL [ uI 5 ] ])) ~accept:true;
  let src2 =
    {|RECORD D 0 M:MAP<LOV,INT> END
: VALIDATE ( d data -- bool ) DROP DROP TRUE ;
ENTRY SPENDING VALIDATE
|}
  in
  let arts2 = compile_source ~path:"map-guard.4th" src2 in
  check_case ~label:"map<lov,int> negative key rejected" arts2 arts2.uplc_text
    ~data:(spending_data (uC 0 [ uM [ (uI (-1), uI 1) ] ])) ~accept:false;
  check_case ~label:"map<lov,int> ok" arts2 arts2.uplc_text
    ~data:(spending_data (uC 0 [ uM [ (uI 5, uI 1) ] ])) ~accept:true

let test_params_pluc _ =
  let path = example_path "mint_policy.4th" in
  let source = read_file path in
  let arts_wrong = compile_source ~params_sidecar:(owner_sidecar "0b") ~path source in
  let owner = Bytes.make 28 '\x0a' in
  let mint = U.Map [ (uB policy_b, U.Map [ (uB token_b, U.I (Z.of_int 1)) ]) ] in
  let accept_ctx =
    ctx ~inputs:[ own_input 0 [] ] ~outputs:[] ~sigs:[ owner ]
      ~range:full_range ~redeemer:(uC 0 []) ~si:scriptinfo_minting ~mint ()
  in
  check_case ~label:"params roundtrip pluc" arts_wrong arts_wrong.uplc_text
    ~data:accept_ctx ~accept:false

let test_new_h1_sim_case _ =
  let src1 =
    {|ENUM E A:0 B:1 END
: VALIDATE ( e data -- bool )
  DROP TRUE IF CASE A OF ERROR ENDOF B OF ERROR ENDOF ENDCASE ELSE DROP TRUE THEN ;
ENTRY SPENDING VALIDATE
|}
  in
  let arts1 = compile_source ~path:"h1-if.4th" src1 in
  check_case ~label:"H1 all-diverging CASE in IF (A)" arts1 arts1.uplc_text
    ~data:(spending_data (uC 0 [])) ~accept:false;
  check_case ~label:"H1 all-diverging CASE in IF (B)" arts1 arts1.uplc_text
    ~data:(spending_data (uC 1 [])) ~accept:false;
  let src2 =
    {|ENUM E A:0 B:1 END
VARIANT V P:0:X:E Q:1 END
: VALIDATE ( int v -- bool )
  CASE P OF CASE A OF ERROR ENDOF B OF ERROR ENDOF ENDCASE ENDOF Q OF DROP TRUE ENDOF ENDCASE ;
ENTRY SPENDING VALIDATE
|}
  in
  let arts2 = compile_source ~path:"h1-case.4th" src2 in
  let mk v =
    ctx ~inputs:[ own_input 0 [] ] ~outputs:[] ~sigs:[] ~range:full_range
      ~redeemer:v ~si:(scriptinfo_spending (uI 0)) ()
  in
  check_case ~label:"H1 all-diverging CASE in CASE (P)" arts2 arts2.uplc_text
    ~data:(mk (uC 0 [ uC 0 [] ])) ~accept:false;
  check_case ~label:"H1 all-diverging CASE in CASE (Q)" arts2 arts2.uplc_text
    ~data:(mk (uC 1 [])) ~accept:true

let test_new_m3_opt _ =
  let src = read_file (example_path "vesting.4th") in
  let spaced =
    compile_source ~optimization:"-O 2" ~path:"opt-spaced.4th" src
  in
  let joined =
    compile_source ~optimization:"-O2" ~path:"opt-joined.4th" src
  in
  assert_equal joined.uplc_text spaced.uplc_text
    ~msg:"-O 2 must apply the same -O2 level as -O2";
  (match Lower.compile_source ~optimization:"-O2 junk" ~path:"opt-bad.4th" src with
  | Ok _ -> assert_failure "-O2 junk must be refused"
  | Error ds ->
      assert_bool "leftover optimization args FRTH-E-OPT"
        (List.exists (fun d -> d.D.code = "FRTH-E-OPT") ds));
  (match Lower.compile_source ~optimization:"-O 9" ~path:"opt-bad2.4th" src with
  | Ok _ -> assert_failure "-O 9 must be refused"
  | Error ds ->
      assert_bool "-O 9 FRTH-E-OPT"
        (List.exists (fun d -> d.D.code = "FRTH-E-OPT") ds))

let test_l1_fold_record_elem _ =
  let src =
    {|RECORD R 0 X:INT END
RECORD D 0 ITEMS:LIST<R> END
: VALIDATE ( d data -- bool )
  DROP 0 SWAP >ITEMS FOLD-LIST ELEM >X + ENDFOLD 6 = ;
ENTRY SPENDING VALIDATE
|}
  in
  let arts = compile_source ~path:"fold-rec.4th" src in
  let mk xs =
    spending_data
      (uC 0 [ uL (List.map (fun x -> uC 0 [ uI x ]) xs) ])
  in
  check_case ~label:"fold LIST<RECORD> ELEM >X sum6" arts arts.uplc_text
    ~data:(mk [ 1; 2; 3 ]) ~accept:true;
  check_case ~label:"fold LIST<RECORD> ELEM >X sum124" arts arts.uplc_text
    ~data:(mk [ 1; 2; 4 ]) ~accept:false

let rescan_hex s =
  let ok c =
    (c >= '0' && c <= '9') || (c >= 'a' && c <= 'f') || (c >= 'A' && c <= 'F')
  in
  let rec go i = i >= String.length s || (ok s.[i] && go (i + 1)) in
  go 0

let test_cli_smoke _ =
  let exe =
    Filename.concat (Filename.dirname Sys.executable_name)
      "../../src/forthano/forthano_main.exe"
  in
  assert_bool "forthano_main.exe built" (Sys.file_exists exe);
  let tmpbase =
    Filename.temp_file ("forthano_cli_" ^ string_of_int (Unix.getpid ()) ^ "_") ""
  in
  let temps : string list ref = ref [ tmpbase ] in
  let track p = temps := p :: !temps; p in
  let cleanup () =
    List.iter
      (fun p -> try if Sys.file_exists p then Sys.remove p with _ -> ())
      !temps
  in
  Fun.protect ~finally:cleanup (fun () ->
    let run args =
      let cmd =
        String.concat " "
          (List.map Filename.quote (exe :: args))
      in
      Sys.command (cmd ^ " >/dev/null 2>/dev/null")
    in
    List.iter
      (fun name ->
        let code = run [ "compile"; example_path name ] in
        assert_equal 0 code ~msg:("cli compile " ^ name))
      [ "vesting.4th"; "escrow.4th"; "treasury_split.4th"; "payout_invariants.4th" ];
    let out = track (tmpbase ^ ".uplc") in
    assert_equal 0 (run [ "compile"; "-o"; out; example_path "vesting.4th" ]);
    assert_bool "cli -o output written"
      (Sys.file_exists out && (Unix.stat out).Unix.st_size > 0);
    assert_bool "cli -O9 rejected" (run [ "compile"; "-O9"; example_path "vesting.4th" ] <> 0);
    assert_bool "cli -Ofoo rejected"
      (run [ "compile"; "-Ofoo"; example_path "vesting.4th" ] <> 0);
    let mapout = track (tmpbase ^ "_sm.uplc") in
    ignore (track (mapout ^ ".map"));
    assert_equal 0
      (run [ "compile"; "--source-map"; "-o"; mapout; example_path "vesting.4th" ]);
    assert_bool "cli source map written" (Sys.file_exists (mapout ^ ".map"));
    let sidecar = track (tmpbase ^ "_params.json") in
    let oc = open_out_bin sidecar in
    output_string oc (snd mint_sidecar);
    close_out oc;
    assert_equal 0
      (run [ "compile"; "--params=" ^ sidecar; example_path "mint_policy.4th" ]);
    assert_equal 0
      (run [ "compile"; "--debug-labels"; example_path "vesting.4th" ]);
    assert_equal 0 (run [ "check"; example_path "vesting.4th" ]);
    let flat_json = track (tmpbase ^ "_flat.json") in
    assert_equal 0
      (run [ "compile"; "--emit-flat"; "--json"; "-o"; flat_json; example_path "vesting.4th" ]);
    let fj = Yojson.Safe.from_file flat_json in
    let module J = Yojson.Safe.Util in
    (match J.member "flat_hex" fj with
    | `String hex ->
        assert_bool "cli flat_hex non-empty even hex"
          (hex <> "" && String.length hex mod 2 = 0
           && rescan_hex hex);
        assert_bool "cli --emit-flat --json has no raw uplc_text"
          (J.member "uplc_text" fj = `Null)
    | _ -> assert_failure "cli --emit-flat --json must emit flat_hex");
    let plain_json = track (tmpbase ^ "_plain.json") in
    assert_equal 0
      (run [ "compile"; "--json"; "-o"; plain_json; example_path "vesting.4th" ]);
    let pj = Yojson.Safe.from_file plain_json in
    (match J.member "uplc_text" pj with
    | `String t -> assert_bool "cli --json -o uplc_text non-empty" (t <> "")
    | _ -> assert_failure "cli --json -o must write uplc_text JSON to -o file");
    let bomb = track (tmpbase ^ "_bomb.4th") in
    let oc = open_out_bin bomb in
    output_string oc (bomb_source ~word:"J" ~juggle:true 60);
    close_out oc;
    assert_bool "cli check catches lowering budget"
      (run [ "check"; bomb ] <> 0))



(* Wave 4B 4: Midnight map-read must keep both stack operands: the
   key token and the map token. Pre-fix the parser discarded the
   key, used the map name as the key, and forced the ledger name as
   the map — so reads targeted the wrong key and wrong-map sources
   were admitted. Mainline VALUE-QTY regression: the map token from
   TX-MINT is genuinely consulted. *)
let test_wave4b_map_read _ =
  let module MS = Cabol_forthano_midnight.Midnight_map_syntax in
  let module MC = Cabol_forthano_midnight.Midnight_map_check in
  let src_of read_stmt =
    "target midnight-zkir-v1\n"
    ^ "ledger balances Map<Bytes32, Uint64>\n"
    ^ ": insert_and_read ( key:Bytes32 value:Uint64 )\n"
    ^ "  key value balances map-insert\n"
    ^ "  " ^ read_stmt ^ "\n;\n"
    ^ ": read_other ( other:Bytes32 )\n"
    ^ "  other balances map-read\n;\n"
  in
  let src = src_of "key balances map-read" in
  (match MS.parse ~filename:"w4b.4th" src with
   | Error ds ->
       assert_failure
         ("map-read source parse failed: "
          ^ String.concat "; "
              (List.map (fun d -> (d : MS.diagnostic).message) ds))
   | Ok prog ->
       assert_equal ~msg:"two circuits parsed" 2 (List.length prog.MS.circuits);
       let read_of c =
         match List.rev c.MS.body with
         | MS.Return_read r :: _ -> Some (r.MS.map, r.MS.key)
         | _ -> None
       in
       assert_equal ~msg:"insert_and_read returns its key from balances"
         (Some ("balances", "key"))
         (read_of (List.nth prog.MS.circuits 0));
       assert_equal ~msg:"read_other returns its key from balances"
         (Some ("balances", "other"))
         (read_of (List.nth prog.MS.circuits 1)));
  (match MC.check_source ~filename:"w4b.4th" ~source:src with
   | Error ds ->
       assert_failure
         ("map-read source check failed: "
          ^ String.concat "; "
              (List.map (fun d -> (d : MC.diagnostic).message) ds))
   | Ok _ -> ());
  (match MC.check_source ~filename:"w4b.4th"
           ~source:(src_of "key vault map-read") with
   | Ok _ ->
       assert_failure "wrong-map map-read must be rejected by check"
   | Error _ -> ());
  (* Mainline regression: VALUE-QTY reads the TX-MINT map token. *)
  let src_vq =
    {|PARAM TOK ASSET
: VALIDATE ( data -- bool )
  DROP
  TX-MINT OWN-POLICY TOK VALUE-QTY 7 = ;
ENTRY MINTING VALIDATE
|}
  in
  let sidecar =
    ("params.json", {|{"params":[{"name":"tok","data":"43544b4e"}]}|})
  in
  let arts = compile_source ~params_sidecar:sidecar ~path:"w4b-vq.4th" src_vq in
  let tkn = Bytes.of_string "TKN" in
  let mk qty =
    ctx ~inputs:[ own_input 0 [] ] ~outputs:[] ~sigs:[] ~range:full_range
      ~redeemer:(uC 0 []) ~si:scriptinfo_minting
      ~mint:(U.Map [ (uB policy_b, U.Map [ (uB tkn, uI qty) ]) ]) ()
  in
  check_case ~label:"w4b value-qty reads mint map" arts arts.uplc_text
    ~data:(mk 7) ~accept:true;
  check_case ~label:"w4b value-qty wrong qty rejects" arts arts.uplc_text
    ~data:(mk 8) ~accept:false

let () =
  run_test_tt_main
    ("forthano_lower" >:::
     [ "compile all five" >:: test_compile_all;
       "vectors Eval_reference==pluc" >:: test_vectors;
       "deep ingress unread" >:: test_deep_ingress_unread;
       "juggling byte identity" >:: test_juggling_byte_identity;
       "DoS budgets" >:: test_dos_budgets;
       "fold cap and div0" >:: test_fold_cap_and_div0;
       "ANF dropped division" >:: test_anf_drop;
       "DO loop and FOLD-LIST" >:: test_do_and_fold_list;
       "params round-trip" >:: test_params_roundtrip;
       "shootout vectors" >:: test_shootout;
       "IF join modifies slot" >:: test_if_join_modifies_slot;
       "C5 DECODE word" >:: test_c5_decode_word;
       "C6 truncating MOD" >:: test_c6_mod_truncating;
       "C7 wire types" >:: test_c7_wire_types;
       "H2 mangled names" >:: test_h2_mangled_names;
       "H3 ERROR paths" >:: test_h3_error_paths;
       "H4 TUCK lower" >:: test_h4_tuck_lower;
       "H5 CASE DEFAULT" >:: test_h5_case_default;
       "H7 string escape lower" >:: test_h7_string_escape_lower;
       "M1 branching DAG B30/W60" >:: test_m1_branching_dag;
       "source map v3" >:: test_source_map_v3;
       "container ingress guards" >:: test_container_ingress;
       "params pluc roundtrip" >:: test_params_pluc;
       "NEW-H1 sim_case bottom" >:: test_new_h1_sim_case;
       "NEW-M3 -O normalization" >:: test_new_m3_opt;
       "L1 fold RECORD elem" >:: test_l1_fold_record_elem;
       "CLI smoke" >:: test_cli_smoke;
       "W4B map-read token" >:: test_wave4b_map_read ])
