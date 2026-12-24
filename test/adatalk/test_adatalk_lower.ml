(** AdaTalk Wave-2 gates: [Eval_reference] == [pluc] differential on
    all five reference contracts, the 32 SPADA shootout vectors
    (vesting 9 + escrow 13 + minting 10), Hydra DOOM payout vectors,
    collection/cascade/early-return probes, deep ingress guards
    (records, variants, Option/List/Map, unread fields), [--params]
    sidecar round-trip through pluc, Source Map v3, fn_decl sharing,
    and CLI subprocess smoke tests. *)
open OUnit2
module D = Cabol_backend.Diagnostic
module U = Cabol_uplc.Uplc_ast
module Pluc = Cabol_backend.Pluc_process
module IR = Cabol_backend.Cardano_ir
module A = Cabol_adatalk.Adatalk
module Lower = Cabol_adatalk.Adatalk.Lower

let root =
  let rec up dir n =
    if n = 0 then Sys.getcwd ()
    else if Sys.file_exists (Filename.concat dir "dune-project") then dir
    else up (Filename.dirname dir) (n - 1)
  in
  up (Sys.getcwd ()) 8

let read_file path = In_channel.with_open_bin path In_channel.input_all

let example_path rel =
  let candidates =
    [ Filename.concat root rel;
      rel;
      Filename.concat "../../" rel ]
  in
  match List.find_opt Sys.file_exists candidates with
  | Some p -> p
  | None -> Filename.concat root rel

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
  let datum_f =
    match datum with None -> uC 0 [] | Some d -> uC 2 [ d ]
  in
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
    Pluc.with_temp_files ~prefix:"adatalk_" (fun input _output ->
        match Pluc.try_write_text input program with
        | Error message -> Error message
        | Ok () ->
            let argv =
              Array.of_list ([ "pluc" ] @ arg_flags @ [ input ])
            in
            (match
               Pluc.run_contained ~program:"pluc" ~argv
                 ~environment:(Unix.environment ())
                 ~cwd:(Sys.getcwd ()) ~stdin:Pluc.Dev_null_stdin
                 ~wall_seconds:30.0 ~term_grace_seconds:0.25
                 ~kill_grace_seconds:0.5
                 ~output_bytes:Pluc.max_output_bytes
             with
             | Error failure ->
                 Error (Pluc.contained_failure_message failure)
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

let mint_sidecar_text =
  "{\"params\":[{\"name\":\"owner\",\"data\":\"581c"
  ^ String.concat "" (List.init 28 (fun _ -> "0a"))
  ^ "\"},{\"name\":\"tokenName\",\"data\":\"43544b4e\"}]}"

let compile_src ?params ~path src =
  match Lower.compile_source ?params_sidecar:params ~path src with
  | Error ds ->
      assert_failure
        (Printf.sprintf "compile %s failed: %s" path
           (String.concat "; " (List.map D.to_string ds)))
  | Ok outcome -> (
      match outcome.Cabol_backend.Compile.artifacts with
      | Some a -> a
      | None -> assert_failure ("compile " ^ path ^ " produced no artifacts"))

let compile_file rel =
  let path = example_path rel in
  let src = read_file path in
  let params =
    if rel = "examples/adatalk/mint_policy.atalk" then
      Some ("mint_params.json", mint_sidecar_text)
    else None
  in
  compile_src ?params ~path src

let compile_source_probe src =
  compile_src ~path:"probe.atalk" src

let check_case ~label arts program ~data ~accept =
  let outcome =
    Cabol_backend.Eval_reference.evaluate_validator_with_data arts data
  in
  let ev = Cabol_backend.Eval_reference.is_unit_success outcome in
  (if ev <> accept then
     Printf.eprintf "MISMATCH %s outcome=%s\n%!" label
       (Cabol_backend.Eval_reference.string_of_outcome outcome));
  assert_bool (label ^ ": Eval_reference verdict") (ev = accept);
  let pl = pluc_accepts ~label program data in
  assert_bool
    (Printf.sprintf "%s: pluc verdict (Eval_reference=%b expected=%b)"
       label ev accept)
    (pl = accept)

let check_cases ~arts cases =
  List.iter
    (fun (label, data, accept) ->
      check_case ~label arts arts.Cabol_backend.Backend_artifacts.uplc_text
        ~data ~accept)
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
  [ ("vesting accept-signed-after", mk ~deadline:1000 ~sigs:[ ben ] ~lower:1001, true);
    ("vesting reject-deadline-equal", mk ~deadline:1000 ~sigs:[ ben ] ~lower:1000, false);
    ("vesting reject-unsigned", mk ~deadline:1000 ~sigs:[] ~lower:1001, false);
    ("vesting reject-wrong-signer", mk ~deadline:1000 ~sigs:[ seller_b ] ~lower:1001, false) ]

let escrow_cases () =
  let datum price = uC 0 [ uB buyer_b; uB seller_b; uI price ] in
  let mk ~redeemer ~sigs ~outs =
    ctx ~inputs:[ own_input 5 [] ] ~outputs:outs ~sigs ~range:full_range
      ~redeemer ~si:(scriptinfo_spending (datum 2_000_000)) ()
  in
  let pay pkh amt = txout (addr_pkh pkh) amt [] None in
  [ ("escrow release-accept",
     mk ~redeemer:(uC 0 []) ~sigs:[ buyer_b ] ~outs:[ pay seller_b 2_000_000 ], true);
    ("escrow release-split-outputs",
     mk ~redeemer:(uC 0 []) ~sigs:[ buyer_b ]
       ~outs:[ pay seller_b 1_000_000; pay seller_b 1_000_000 ], true);
    ("escrow release-underpaid",
     mk ~redeemer:(uC 0 []) ~sigs:[ buyer_b ] ~outs:[ pay seller_b 1_000_000 ], false);
    ("escrow release-unsigned",
     mk ~redeemer:(uC 0 []) ~sigs:[ seller_b ] ~outs:[ pay seller_b 2_000_000 ], false);
    ("escrow refund-accept",
     mk ~redeemer:(uC 1 []) ~sigs:[ seller_b ] ~outs:[ pay buyer_b 2_000_000 ], true);
    ("escrow refund-unsigned",
     mk ~redeemer:(uC 1 []) ~sigs:[ buyer_b ] ~outs:[ pay buyer_b 2_000_000 ], false);
    ("escrow malformed-tag-2",
     mk ~redeemer:(uC 2 []) ~sigs:[ seller_b ] ~outs:[ pay buyer_b 2_000_000 ], false) ]

let mint_cases () =
  let owner = Bytes.make 28 '\x0a' in
  let mintmap entries =
    U.Map
      (List.map
         (fun (pol, tok, q) -> (uB pol, U.Map [ (uB tok, uI q) ]))
         entries)
  in
  let mk ~sigs ~mint ?(redeemer = uC 0 []) () =
    ctx ~inputs:[ own_input 0 [] ] ~outputs:[] ~sigs ~range:full_range
      ~redeemer ~si:scriptinfo_minting ~mint ()
  in
  let foreign = Bytes.make 28 'F' in
  [ ("mint accept-qty1",
     mk ~sigs:[ owner ] ~mint:(mintmap [ (policy_b, token_b, 1) ]) (), true);
    ("mint accept-foreign-burn-filtered",
     mk ~sigs:[ owner ]
       ~mint:(mintmap [ (policy_b, token_b, 1); (foreign, token_b, -1000000) ]) (),
     true);
    ("mint reject-qty2",
     mk ~sigs:[ owner ] ~mint:(mintmap [ (policy_b, token_b, 2) ]) (), false);
    ("mint reject-unsigned",
     mk ~sigs:[] ~mint:(mintmap [ (policy_b, token_b, 1) ]) (), false);
    ("mint reject-evil-token",
     mk ~sigs:[ owner ]
       ~mint:(mintmap [ (policy_b, Bytes.of_string "EVL", 1) ]) (), false);
    ("mint reject-extra-token-same-policy",
     mk ~sigs:[ owner ]
       ~mint:(mintmap [ (policy_b, token_b, 1); (policy_b, Bytes.of_string "EVL", 1) ]) (),
     false);
    ("mint reject-burn-as-mint",
     mk ~sigs:[ owner ] ~mint:(mintmap [ (policy_b, token_b, -1) ]) (), false);
    ("mint reject-wrong-policy",
     mk ~sigs:[ owner ] ~mint:(mintmap [ (seller_b, token_b, 1) ]) (), false);
    ("burn accept-all-negative",
     mk ~sigs:[ owner ] ~redeemer:(uC 1 [])
       ~mint:(mintmap [ (policy_b, token_b, -5) ]) (), true);
    ("burn accept-foreign-positive-filtered",
     mk ~sigs:[ owner ] ~redeemer:(uC 1 [])
       ~mint:(mintmap [ (policy_b, token_b, -1); (foreign, token_b, 1000000) ]) (),
     true);
    ("burn reject-mixed-positive",
     mk ~sigs:[ owner ] ~redeemer:(uC 1 [])
       ~mint:(mintmap [ (policy_b, token_b, -1); (policy_b, Bytes.of_string "EVL", 3) ]) (),
     false);
    ("burn reject-unsigned",
     mk ~sigs:[] ~redeemer:(uC 1 [])
       ~mint:(mintmap [ (policy_b, token_b, -1) ]) (), false) ]

let treasury_cases () =
  let fee_t = Bytes.make 28 'F' in
  let datum pot = uC 0 [ uI pot; uB fee_t; uB seller_b ] in
  let mk ~redeemer ~sigs ~outs ~range =
    ctx ~inputs:[ own_input 0 [] ] ~outputs:outs ~sigs ~range
      ~redeemer ~si:(scriptinfo_spending (datum 1_000_000)) ()
  in
  let pay pkh amt = txout (addr_pkh pkh) amt [] None in
  let after t = interval (bound (finite t) true) (bound posinf true) in
  [ ("treasury release-accept",
     mk ~redeemer:(uC 0 [ uI 500 ]) ~sigs:[ seller_b ]
       ~outs:[ pay seller_b 950_000 ] ~range:full_range, true);
    ("treasury release-underpaid",
     mk ~redeemer:(uC 0 [ uI 500 ]) ~sigs:[ seller_b ]
       ~outs:[ pay seller_b 900_000 ] ~range:full_range, false);
    ("treasury release-unsigned",
     mk ~redeemer:(uC 0 [ uI 500 ]) ~sigs:[]
       ~outs:[ pay seller_b 950_000 ] ~range:full_range, false);
    ("treasury refund-accept",
     mk ~redeemer:(uC 1 [ uI 5000 ]) ~sigs:[ fee_t; seller_b ] ~outs:[]
       ~range:(after 5001), true);
    ("treasury refund-too-early",
     mk ~redeemer:(uC 1 [ uI 5000 ]) ~sigs:[ fee_t; seller_b ] ~outs:[]
       ~range:(after 5000), false);
    ("treasury refund-seller-unsigned",
     mk ~redeemer:(uC 1 [ uI 5000 ]) ~sigs:[ fee_t ] ~outs:[]
       ~range:(after 5001), false);
    ("treasury release-fee-out-of-range",
     mk ~redeemer:(uC 0 [ uI 10001 ]) ~sigs:[ seller_b ]
       ~outs:[ pay seller_b 0 ] ~range:full_range, false) ]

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
  [ ("payout settle-accept",
     mk ~redeemer:(uC 2 [ uB winner; uI 2_700_000; uI 300_000 ])
       ~sigs:[ winner ] ~outs:[ pay winner 2_700_000 ] ~state:2, true);
    ("payout settle-bad-sum",
     mk ~redeemer:(uC 2 [ uB winner; uI 2_700_000; uI 100_000 ])
       ~sigs:[ winner ] ~outs:[ pay winner 2_700_000 ] ~state:2, false);
    ("payout settle-unsigned",
     mk ~redeemer:(uC 2 [ uB winner; uI 2_700_000; uI 300_000 ])
       ~sigs:[ p1 ] ~outs:[ pay winner 2_700_000 ] ~state:2, false);
    ("payout abort-player1",
     mk ~redeemer:(uC 3 []) ~sigs:[ p1 ] ~outs:[] ~state:2, true);
    ("payout abort-player2",
     mk ~redeemer:(uC 3 []) ~sigs:[ p2 ] ~outs:[] ~state:2, true);
    ("payout abort-unsigned",
     mk ~redeemer:(uC 3 []) ~sigs:[ winner ] ~outs:[] ~state:2, false);
    ("payout not-active",
     mk ~redeemer:(uC 3 []) ~sigs:[ p1 ] ~outs:[] ~state:0, false);
    ("payout startmatch-refused",
     mk ~redeemer:(uC 0 [ uB (Bytes.make 9 'w') ]) ~sigs:[ p1 ] ~outs:[] ~state:2,
     false) ]

let test_compile_all _ =
  List.iter
    (fun rel -> ignore (compile_file rel))
    [ "examples/adatalk/vesting.atalk";
      "examples/adatalk/escrow.atalk";
      "examples/adatalk/mint_policy.atalk";
      "examples/adatalk/treasury_split.atalk";
      "examples/hydra_doom/payout_invariants.atalk" ]

let test_vectors _ =
  check_cases ~arts:(compile_file "examples/adatalk/vesting.atalk") (vesting_cases ());
  check_cases ~arts:(compile_file "examples/adatalk/escrow.atalk") (escrow_cases ());
  check_cases ~arts:(compile_file "examples/adatalk/mint_policy.atalk") (mint_cases ());
  check_cases ~arts:(compile_file "examples/adatalk/treasury_split.atalk") (treasury_cases ());
  check_cases ~arts:(compile_file "examples/hydra_doom/payout_invariants.atalk") (payout_cases ())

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
      uM
        (List.map
           (function
             | `List [ k; v ] -> (data_of_json k, data_of_json v)
             | _ -> assert_failure "bad map pair")
           pairs)
  | _ -> assert_failure "bad shootout data"

let test_shootout _ =
  let candidates =
    [ Filename.concat root "test/spada/shootout_vectors.json";
      "shootout_vectors.json";
      Filename.concat (Sys.getcwd ()) "shootout_vectors.json";
      Filename.concat root "../../test/spada/shootout_vectors.json" ]
  in
  let json_path =
    match List.find_opt Sys.file_exists candidates with
    | Some p -> p
    | None -> assert_failure "shootout_vectors.json not found"
  in
  let json = Yojson.Safe.from_file json_path in
  let module J = Yojson.Safe.Util in
  let count = ref 0 in
  List.iter
    (fun (key, rel) ->
      let arts = compile_file rel in
      let vectors = J.member key json |> J.to_list in
      List.iter
        (fun v ->
          incr count;
          let vname = J.member "name" v |> J.to_string in
          let accept = J.member "accept" v |> J.to_bool in
          let data = data_of_json (J.member "context" v) in
          check_case ~label:("shootout " ^ key ^ " " ^ vname) arts
            arts.Cabol_backend.Backend_artifacts.uplc_text ~data ~accept)
        vectors)
    [ ("vesting", "examples/adatalk/vesting.atalk");
      ("escrow", "examples/adatalk/escrow.atalk");
      ("minting", "examples/adatalk/mint_policy.atalk") ];
  assert_equal 32 !count ~msg:"32 shootout vectors (9+13+10)"

(* ---------- probes ---------- *)

let probe_header =
  "Validator subclass: #Probe\n    instanceVariableNames: ''\n    \
   classVariableNames: ''\n    poolDictionaries: ''\n    category: 'AdaTalk-Examples'!\n"

let probe_src ~datum_fields ~body =
  probe_header
  ^ "!Probe methodsFor: 'validation'!\nvalidate: datum redeeming: redeemer\n"
  ^ body
  ^ "\n! !\n!Probe methodsFor: 'datum'!\ndatumSpec\n    ^ (RecordSpec \
     named: #ProbeDatum tag: 0) " ^ datum_fields
  ^ " yourself\n! !\n"

let spending_ctx datum ~sigs ~outs ~range =
  ctx ~inputs:[ own_input 0 [] ] ~outputs:outs ~sigs ~range
    ~redeemer:(uC 0 []) ~si:(scriptinfo_spending datum) ()

let test_detect_ifnone _ =
  let target = Bytes.make 28 'T' and other = Bytes.make 28 'O' in
  let src =
    probe_src
      ~datum_fields:
        "field: #target type: #Pkh; field: #beneficiary type: #Pkh;"
      ~body:
        "| tx found |\n    tx := self txInfo.\n\
         found := tx signatories detect: [ :s | s = datum target ] \
         ifNone: [ datum beneficiary ].\n\
         ^ (found = datum target) = (tx signatories includes: datum target)"
  in
  let arts = compile_source_probe src in
  let datum ben = uC 0 [ uB target; uB ben ] in
  let mk ~sigs ~ben =
    spending_ctx (datum ben) ~sigs ~outs:[] ~range:full_range
  in
  check_cases ~arts
    [ ("detect duplicate-match non-crashing", mk ~sigs:[ target; target ] ~ben:other, true);
      ("detect absent fallback accept", mk ~sigs:[] ~ben:other, true);
      ("detect absent fallback=target reject", mk ~sigs:[] ~ben:target, false);
      ("detect other-signer fallback accept", mk ~sigs:[ other ] ~ben:other, true) ]

let test_select_order _ =
  let src =
    probe_src
      ~datum_fields:"field: #expected type: #Integer;"
      ~body:
        "| tx |\n    tx := self txInfo.\n\
         ^ (((tx outputs select: [ :o | o lovelace > 2 ]) collect: \
             [ :o | o lovelace ]) inject: 0 into: \
             [ :acc :x | (acc * 10) + x ]) = datum expected"
  in
  let arts = compile_source_probe src in
  let outs =
    [ txout (addr_pkh seller_b) 5 [] None;
      txout (addr_pkh seller_b) 1 [] None;
      txout (addr_pkh seller_b) 4 [] None ]
  in
  let mk expected =
    spending_ctx (uC 0 [ uI expected ]) ~sigs:[] ~outs ~range:full_range
  in
  check_cases ~arts
    [ ("select order 54", mk 54, true);
      ("select order not 45", mk 45, false) ]

let test_cascade_assertions _ =
  let ben = Bytes.make 28 'V' in
  let src =
    probe_src
      ~datum_fields:
        "field: #beneficiary type: #Pkh; field: #deadline type: #PosixTime;"
      ~body:
        "| tx |\n    tx := self txInfo.\n\
         tx checkSigner: datum beneficiary; checkStartsStrictlyAfter: \
         datum deadline.\n    ^ true"
  in
  let arts = compile_source_probe src in
  let datum = uC 0 [ uB ben; uI 1000 ] in
  let mk ~sigs ~lower =
    spending_ctx datum ~sigs ~outs:[]
      ~range:(interval (bound (finite lower) true) (bound posinf true))
  in
  check_cases ~arts
    [ ("cascade both pass", mk ~sigs:[ ben ] ~lower:1001, true);
      ("cascade second check fires", mk ~sigs:[ ben ] ~lower:1000, false);
      ("cascade first check fires", mk ~sigs:[] ~lower:1001, false) ]

let test_early_return _ =
  let ben = Bytes.make 28 'V' in
  let src =
    probe_src
      ~datum_fields:"field: #beneficiary type: #Pkh;"
      ~body:
        "| tx |\n    tx := self txInfo.\n\
         (tx signedBy: datum beneficiary) ifFalse: [ ^ false ].\n    ^ true"
  in
  let arts = compile_source_probe src in
  let datum = uC 0 [ uB ben ] in
  check_cases ~arts
    [ ("early-return signed",
       spending_ctx datum ~sigs:[ ben ] ~outs:[] ~range:full_range, true);
      ("early-return unsigned",
       spending_ctx datum ~sigs:[] ~outs:[] ~range:full_range, false) ]

let test_div_semantics _ =
  let mk_probe body =
    compile_source_probe
      (probe_src ~datum_fields:"field: #n type: #Integer;" ~body)
  in
  let mk_data n =
    spending_ctx (uC 0 [ uI n ]) ~sigs:[] ~outs:[] ~range:full_range
  in
  let arts1 =
    mk_probe "^ ((datum n quo: 2) = (0 - 3)) and: [ (datum n rem: 2) = (0 - 1) ]"
  in
  check_cases ~arts:arts1
    [ ("quo/rem -7", mk_data (-7), true);
      ("quo/rem 7 not -3", mk_data 7, false) ];
  let arts2 =
    mk_probe "^ ((datum n // 2) = (0 - 4)) and: [ (datum n \\\\ 2) = 1 ]"
  in
  check_cases ~arts:arts2
    [ ("div/mod floor -7", mk_data (-7), true);
      ("div/mod floor 7", mk_data 7, false) ]

let test_fn_decl_helper _ =
  let src =
    probe_header
    ^ "!Probe methodsFor: 'helpers'!\ndouble: n\n    ^ n * 2\n! !\n"
    ^ "!Probe methodsFor: 'validation'!\nvalidate: datum redeeming: \
       redeemer\n\
       ^ ((self double: datum price) = datum doubled) and: \
       [ (self double: datum price) > 0 ]\n! !\n"
    ^ "!Probe methodsFor: 'datum'!\ndatumSpec\n\
       ^ (RecordSpec named: #ProbeDatum tag: 0) field: #price type: \
       #Lovelace; field: #doubled type: #Lovelace; yourself\n! !\n"
  in
  (match A.program_of_source ~path:"probe.atalk" src with
  | Error ds ->
      assert_failure (String.concat "; " (List.map D.to_string ds))
  | Ok prog ->
      assert_bool "block-free helper lowered to fn_decl"
        (List.exists
           (fun f ->
             includes f.IR.fn_name "double")
           prog.IR.fns));
  let arts = compile_source_probe src in
  let mk price doubled =
    spending_ctx (uC 0 [ uI price; uI doubled ]) ~sigs:[] ~outs:[]
      ~range:full_range
  in
  check_cases ~arts
    [ ("fn helper accept", mk 21 42, true);
      ("fn helper reject", mk 21 41, false) ]

let test_deep_ingress_containers _ =
  let src =
    probe_src
      ~datum_fields:
        "field: #tags type: (ListSpec of: #Pkh); field: #maybe type: \
         (OptionSpec of: #Pkh); field: #scores type: (MapSpec key: #Pkh \
         value: #Bps);"
      ~body:"^ true"
  in
  let arts = compile_source_probe src in
  let good = Bytes.make 28 'G' in
  let short = Bytes.make 10 'S' in
  let mk ~tags ~maybe ~scores =
    spending_ctx (uC 0 [ tags; maybe; scores ]) ~sigs:[] ~outs:[]
      ~range:full_range
  in
  check_cases ~arts
    [ ("ingress containers valid",
       mk ~tags:(uL [ uB good ]) ~maybe:(just (uB good))
         ~scores:(uM [ (uB good, uI 500) ]), true);
      ("ingress list short pkh",
       mk ~tags:(uL [ uB short ]) ~maybe:nothing ~scores:(uM []), false);
      ("ingress option short pkh",
       mk ~tags:(uL []) ~maybe:(just (uB short)) ~scores:(uM []), false);
      ("ingress map bps out of range",
       mk ~tags:(uL []) ~maybe:nothing ~scores:(uM [ (uB good, uI 10001) ]),
       false);
      ("ingress map short key",
       mk ~tags:(uL []) ~maybe:nothing ~scores:(uM [ (uB short, uI 1) ]),
       false) ]

let test_deep_ingress_unread _ =
  (* treasury FeeTarget is unread on Release but still ingress-guarded *)
  let arts = compile_file "examples/adatalk/treasury_split.atalk" in
  let fee_short = Bytes.make 10 'F' in
  let datum = uC 0 [ uI 1_000_000; uB fee_short; uB seller_b ] in
  let pay = txout (addr_pkh seller_b) 950_000 [] None in
  let data =
    ctx ~inputs:[ own_input 0 [] ] ~outputs:[ pay ] ~sigs:[ seller_b ]
      ~range:full_range ~redeemer:(uC 0 [ uI 500 ])
      ~si:(scriptinfo_spending datum) ()
  in
  check_case ~label:"ingress unread short feeTarget" arts
    arts.Cabol_backend.Backend_artifacts.uplc_text ~data ~accept:false;
  (* lovelace above max rejected at ingress *)
  let datum2 = uC 0 [ uI 45_000_000_000_000_001; uB (Bytes.make 28 'F'); uB seller_b ] in
  let data2 =
    ctx ~inputs:[ own_input 0 [] ] ~outputs:[ pay ] ~sigs:[ seller_b ]
      ~range:full_range ~redeemer:(uC 0 [ uI 500 ])
      ~si:(scriptinfo_spending datum2) ()
  in
  check_case ~label:"ingress lovelace over max" arts
    arts.Cabol_backend.Backend_artifacts.uplc_text ~data:data2 ~accept:false

let test_source_map _ =
  let path = example_path "examples/adatalk/vesting.atalk" in
  let src = read_file path in
  let arts = compile_src ~path src in
  (match arts.Cabol_backend.Backend_artifacts.source_map_v3 with
  | None -> assert_failure "source map v3 must be emitted"
  | Some sm ->
      let json = Yojson.Safe.from_string sm in
      let module J = Yojson.Safe.Util in
      assert_equal 3 (J.member "version" json |> J.to_int);
      assert_bool "sources present"
        (match J.member "sources" json with
        | `List (_ :: _) -> true
        | _ -> false);
      assert_bool "mappings present"
        (match J.member "mappings" json with
        | `String s -> String.length s > 0
        | _ -> false))

(* ---------- CLI smoke ---------- *)

let cli_exe =
  let candidates =
    [ Filename.concat root "_build/default/src/adatalk/adatalk_main.exe";
      "../../src/adatalk/adatalk_main.exe";
      "adatalk_main.exe";
      Filename.concat (Sys.getcwd ()) "adatalk_main.exe" ]
  in
  match List.find_opt Sys.file_exists candidates with
  | Some p -> p
  | None -> assert_failure "adatalk_main.exe not found for CLI smoke"

let run_cli args =
  let outf = Filename.temp_file "adatalk_cli_out" ".txt" in
  let errf = Filename.temp_file "adatalk_cli_err" ".txt" in
  let cmd =
    Printf.sprintf "%s %s > %s 2> %s" cli_exe args outf errf
  in
  let code = Sys.command cmd in
  let out = try read_file outf with _ -> "" in
  let err = try read_file errf with _ -> "" in
  Sys.remove outf; Sys.remove errf;
  (code, out ^ err)

let test_cli _ =
  let (code, out) = run_cli "--version" in
  assert_equal 0 code;
  assert_bool "version text" (includes out "adatalk 0.1.0");
  let vesting = example_path "examples/adatalk/vesting.atalk" in
  let (code, _) = run_cli ("check " ^ vesting) in
  assert_equal 0 code ~msg:"cli check vesting";
  let (code, _) = run_cli ("compile -O9 " ^ vesting) in
  assert_bool "cli -O9 rejected non-zero" (code <> 0);
  let (code, _) = run_cli ("compile -Ofoo " ^ vesting) in
  assert_bool "cli -Ofoo rejected non-zero" (code <> 0);
  let (code, out) =
    run_cli ("compile --json --emit-flat " ^ vesting)
  in
  assert_equal 0 code;
  assert_bool "cli json flat_hex" (includes out "\"flat_hex\"");
  let mint = example_path "examples/adatalk/mint_policy.atalk" in
  let sidecar = Filename.temp_file "adatalk_params" ".json" in
  (try
     let oc = open_out sidecar in
     output_string oc mint_sidecar_text;
     close_out oc
   with _ -> ());
  let (code, _) = run_cli ("compile --params=" ^ sidecar ^ " " ^ mint) in
  assert_equal 0 code ~msg:"cli compile --params=FILE";
  let (code, _) = run_cli ("check --params " ^ sidecar ^ " " ^ mint) in
  assert_equal 0 code ~msg:"cli check --params FILE (binding)";
  (try Sys.remove sidecar with _ -> ());
  let (code, out) = run_cli ("ir " ^ vesting) in
  assert_equal 0 code;
  assert_bool "cli ir purpose" (includes out "purpose Spending")


let test_c1_hijack _ =
  (* datum signatories must NOT become TxSignatories (C1) *)
  let src =
    probe_src
      ~datum_fields:"field: #signatories type: (ListSpec of: #Pkh);"
      ~body:
        "| tx |\n    tx := self txInfo.\n\
         ^ datum signatories allSatisfy: [ :s | tx signedBy: s ]"
  in
  let arts = compile_source_probe src in
  let datum sigs = uC 0 [ uL (List.map (fun s -> uB s) sigs) ] in
  let mk ~dsigs ~tsigs =
    spending_ctx (datum dsigs) ~sigs:tsigs ~outs:[] ~range:full_range
  in
  check_cases ~arts
    [ ("C1 datum sig unsigned rejects", mk ~dsigs:[ seller_b ] ~tsigs:[], false);
      ("C1 datum sig signed accepts", mk ~dsigs:[ seller_b ] ~tsigs:[ seller_b ], true);
      ("C1 datum sig empty accepts", mk ~dsigs:[] ~tsigs:[], true) ];
  (* tx mintFlattened direct (C1 second half) *)
  let src2 =
    probe_src ~datum_fields:"field: #x type: #Integer;"
      ~body:
        "| tx m |\n    tx := self txInfo.\n    m := tx mintFlattened.\n\
         ^ m size >= 0"
  in
  let arts2 = compile_source_probe src2 in
  check_cases ~arts:arts2
    [ ("C1 mintFlattened size",
       spending_ctx (uC 0 [ uI 0 ]) ~sigs:[] ~outs:[] ~range:full_range, true) ]

let test_c2_lowering _ =
  let ben = Bytes.make 28 'V' in
  let fields =
    "field: #beneficiary type: #Pkh; field: #deadline type: #PosixTime;"
  in
  let datum = uC 0 [ uB ben; uI 1000 ] in
  let mk ~sigs ~lower =
    spending_ctx datum ~sigs ~outs:[]
      ~range:(interval (bound (finite lower) true) (bound posinf true))
  in
  (* one-sided returning ifTrue:ifFalse: must reject unsigned (C2) *)
  let src =
    probe_src ~datum_fields:fields
      ~body:
        "| tx |\n    tx := self txInfo.\n\
         (tx signedBy: datum beneficiary) \
         ifTrue: [ tx checkStartsStrictlyAfter: datum deadline ] \
         ifFalse: [ ^ false ].\n    ^ true"
  in
  let arts = compile_source_probe src in
  check_cases ~arts
    [ ("C2 one-sided signed+after", mk ~sigs:[ ben ] ~lower:1001, true);
      ("C2 one-sided unsigned rejects", mk ~sigs:[] ~lower:1001, false);
      ("C2 one-sided signed enabled", mk ~sigs:[ ben ] ~lower:1000, false) ];
  (* non-returning ifTrue: before rest (C2) *)
  let src2 =
    probe_src ~datum_fields:fields
      ~body:
        "| tx |\n    tx := self txInfo.\n\
         (tx signedBy: datum beneficiary) \
         ifTrue: [ tx checkStartsStrictlyAfter: datum deadline ].\n    ^ true"
  in
  let arts2 = compile_source_probe src2 in
  check_cases ~arts:arts2
    [ ("C2 nonreturn signed+after", mk ~sigs:[ ben ] ~lower:1001, true);
      ("C2 nonreturn signed early", mk ~sigs:[ ben ] ~lower:1000, false);
      ("C2 nonreturn unsigned falls through", mk ~sigs:[] ~lower:1001, true) ]

let test_c6_order _ =
  let flatten_src =
    probe_src
      ~datum_fields:
        "field: #groups type: (ListSpec of: (ListSpec of: #Integer)); \
         field: #expected type: #Integer;"
      ~body:
        "^ ((datum groups flattenCollect: [ :g | g ]) inject: 0 into: \
         [ :acc :x | (acc * 10) + x ]) = datum expected"
  in
  let farts = compile_source_probe flatten_src in
  let fdatum e =
    uC 0 [ uL [ uL [ uI 1; uI 2 ]; uL [ uI 3; uI 4 ] ]; uI e ]
  in
  let fmk e = spending_ctx (fdatum e) ~sigs:[] ~outs:[] ~range:full_range in
  check_cases ~arts:farts
    [ ("C6 flatten order 1234", fmk 1234, true);
      ("C6 flatten not scrambled", fmk 4312, false) ];
  let do_src =
    probe_src
      ~datum_fields:
        "field: #items type: (ListSpec of: #Integer); field: #expected \
         type: #Integer;"
      ~body:
        "^ ((datum items do: [ :x | x + 1 ]) inject: 0 into: \
         [ :acc :x | (acc * 10) + x ]) = datum expected"
  in
  let darts = compile_source_probe do_src in
  let ddatum e = uC 0 [ uL [ uI 1; uI 2 ]; uI e ] in
  let dmk e = spending_ctx (ddatum e) ~sigs:[] ~outs:[] ~range:full_range in
  check_cases ~arts:darts
    [ ("C6 do order 12", dmk 12, true);
      ("C6 do not reversed", dmk 21, false) ]

let test_h1_sign_pairs _ =
  let op_exprs =
    [ (fun a b -> a ^ " // " ^ b);
      (fun a b -> a ^ " \\\\ " ^ b);
      (fun a b -> a ^ " div: " ^ b);
      (fun a b -> a ^ " mod: " ^ b);
      (fun a b -> a ^ " quo: " ^ b);
      (fun a b -> a ^ " rem: " ^ b) ]
  in
  (* columns: //, \\, div:, mod:, quo:, rem: *)
  let table =
    [ ((-7, 2), [ -4; 1; -4; 1; -3; -1 ]);
      ((7, -2), [ -4; -1; -4; -1; -3; 1 ]);
      ((-7, -2), [ 3; -1; 3; -1; 3; -1 ]);
      ((0, -2), [ 0; 0; 0; 0; 0; 0 ]) ]
  in
  List.iteri
    (fun i op ->
      let src =
        probe_src
          ~datum_fields:
            "field: #a type: #Integer; field: #b type: #Integer; \
             field: #expected type: #Integer;"
          ~body:("^ ((" ^ op "datum a" "datum b" ^ ") = datum expected)")
      in
      let arts = compile_source_probe src in
      let cases =
        List.map
          (fun ((a, b), expecteds) ->
            let e = List.nth expecteds i in
            (Printf.sprintf "H1 op%d (%d,%d)=%d" i a b e,
             spending_ctx (uC 0 [ uI a; uI b; uI e ]) ~sigs:[] ~outs:[]
               ~range:full_range,
             true))
          table
        @ [ (Printf.sprintf "H1 op%d div-by-zero rejects" i,
             spending_ctx (uC 0 [ uI 7; uI 0; uI 0 ]) ~sigs:[] ~outs:[]
               ~range:full_range,
             false) ]
      in
      check_cases ~arts cases)
    op_exprs;
  (* negative literals *)
  let lit1 =
    compile_source_probe
      (probe_src ~datum_fields:"field: #x type: #Integer;"
         ~body:"^ (-7 // 2) = -4")
  in
  check_cases ~arts:lit1
    [ ("H1 literal -7 // 2",
       spending_ctx (uC 0 [ uI 0 ]) ~sigs:[] ~outs:[] ~range:full_range, true) ];
  let lit2 =
    compile_source_probe
      (probe_src ~datum_fields:"field: #x type: #Integer;"
         ~body:"^ (-7 \\\\ 2) = 1")
  in
  check_cases ~arts:lit2
    [ ("H1 literal -7 \\\\ 2",
       spending_ctx (uC 0 [ uI 0 ]) ~sigs:[] ~outs:[] ~range:full_range, true) ]

let test_h3_wire _ =
  let plain = spending_ctx (uC 0 [ uI 0 ]) ~sigs:[] ~outs:[] ~range:full_range in
  ignore plain;
  (* (a) signatories assigned then sized *)
  let a_src =
    probe_src ~datum_fields:"field: #n type: #Integer;"
      ~body:
        "| tx sigs |\n    tx := self txInfo.\n    sigs := tx signatories.\n\
         ^ sigs size = datum n"
  in
  let a_arts = compile_source_probe a_src in
  let amk n sigs =
    spending_ctx (uC 0 [ uI n ]) ~sigs ~outs:[] ~range:full_range
  in
  check_cases ~arts:a_arts
    [ ("H3a sigs size 1", amk 1 [ seller_b ], true);
      ("H3a sigs size 0", amk 1 [], false);
      ("H3a sigs size 0 ok", amk 0 [], true) ];
  (* (b) collect paymentPkh *)
  let b_src =
    probe_src ~datum_fields:"field: #n type: #Integer;"
      ~body:
        "| tx |\n    tx := self txInfo.\n\
         ^ ((tx outputs collect: [ :o | o paymentPkh ]) size) = datum n"
  in
  let b_arts = compile_source_probe b_src in
  let bout = txout (addr_pkh seller_b) 5 [] None in
  check_cases ~arts:b_arts
    [ ("H3b collect paymentPkh",
       spending_ctx (uC 0 [ uI 1 ]) ~sigs:[] ~outs:[ bout ]
         ~range:full_range, true) ];
  (* (c) PosixTime/Integer if join *)
  let c_src =
    probe_src ~datum_fields:"field: #deadline type: #PosixTime;"
      ~body:"^ (true ifTrue: [ datum deadline ] ifFalse: [ 0 ]) >= 0"
  in
  let c_arts = compile_source_probe c_src in
  check_cases ~arts:c_arts
    [ ("H3c posix if then",
       spending_ctx (uC 0 [ uI 1000 ]) ~sigs:[] ~outs:[] ~range:full_range,
       true) ];
  let c2_src =
    probe_src ~datum_fields:"field: #deadline type: #PosixTime;"
      ~body:"^ (false ifTrue: [ datum deadline ] ifFalse: [ 0 ]) = 0"
  in
  let c2_arts = compile_source_probe c2_src in
  check_cases ~arts:c2_arts
    [ ("H3c posix if else",
       spending_ctx (uC 0 [ uI 1000 ]) ~sigs:[] ~outs:[] ~range:full_range,
       true) ];
  (* (d) Pkh/Bytes if join *)
  let d_src =
    probe_src ~datum_fields:"field: #beneficiary type: #Pkh;"
      ~body:
        "^ (true ifTrue: [ datum beneficiary ] ifFalse: [ 'abc' ]) \
         size >= 0"
  in
  let d_arts = compile_source_probe d_src in
  check_cases ~arts:d_arts
    [ ("H3d pkh if then",
       spending_ctx (uC 0 [ uB seller_b ]) ~sigs:[] ~outs:[]
         ~range:full_range,
       true) ];
  let d2_src =
    probe_src ~datum_fields:"field: #beneficiary type: #Pkh;"
      ~body:
        "^ (false ifTrue: [ datum beneficiary ] ifFalse: [ 'abc' ]) \
         size = 3"
  in
  let d2_arts = compile_source_probe d2_src in
  check_cases ~arts:d2_arts
    [ ("H3d pkh if else",
       spending_ctx (uC 0 [ uB seller_b ]) ~sigs:[] ~outs:[]
         ~range:full_range,
       true) ];
  (* (e) helper called with PosixTime then Integer *)
  let e_src =
    probe_header
    ^ "!Probe methodsFor: 'helpers'!\nid: x\n    ^ x\n! !\n"
    ^ "!Probe methodsFor: 'validation'!\nvalidate: datum redeeming: \
       redeemer\n\
       ^ ((self id: datum deadline) >= 0) and: [ (self id: 1) >= 0 ]\n\
       ! !\n"
    ^ "!Probe methodsFor: 'datum'!\ndatumSpec\n\
       ^ (RecordSpec named: #ProbeDatum tag: 0) field: #deadline type: \
       #PosixTime; yourself\n! !\n"
  in
  let e_arts = compile_source_probe e_src in
  check_cases ~arts:e_arts
    [ ("H3e helper coerce",
       spending_ctx (uC 0 [ uI 1000 ]) ~sigs:[] ~outs:[] ~range:full_range,
       true) ];
  (* (f) Option of Map ifSome lazy default *)
  let f_src =
    probe_src
      ~datum_fields:
        "field: #maybe type: (OptionSpec of: (MapSpec key: #Pkh value: \
         #Bps));"
      ~body:"^ datum maybe ifSome: [ :m | m isEmpty ] ifNone: [ false ]"
  in
  let f_arts = compile_source_probe f_src in
  let fmk maybe =
    spending_ctx (uC 0 [ maybe ]) ~sigs:[] ~outs:[] ~range:full_range
  in
  check_cases ~arts:f_arts
    [ ("H3f maybe none", fmk nothing, false);
      ("H3f maybe empty map", fmk (just (uM [])), true);
      ("H3f maybe nonempty", fmk (just (uM [ (uB seller_b, uI 1) ])), false) ];
  (* (g) o value lovelace *)
  let g_src =
    probe_src ~datum_fields:"field: #expected type: #Integer;"
      ~body:
        "| tx |\n    tx := self txInfo.\n\
         ^ ((tx outputs detectUnique: [ :o | o lovelace > 0 ]) value \
            lovelace) = datum expected"
  in
  let g_arts = compile_source_probe g_src in
  let gout = txout (addr_pkh seller_b) 5000 [] None in
  let gmk e =
    spending_ctx (uC 0 [ uI e ]) ~sigs:[] ~outs:[ gout ] ~range:full_range
  in
  check_cases ~arts:g_arts
    [ ("H3g value lovelace", gmk 5000, true);
      ("H3g value lovelace wrong", gmk 4999, false) ]

let test_h6_hash_decode _ =
  let h_src =
    probe_src ~datum_fields:"field: #blob type: #Bytes;"
      ~body:
        "^ (((datum blob blake2b224) size = 28) and: \
         [ ((datum blob blake2b256) size = 32) and: \
         [ ((datum blob sha256) size = 32) and: \
         [ (datum blob sha3_256) size = 32 ] ] ])"
  in
  let h_arts = compile_source_probe h_src in
  check_cases ~arts:h_arts
    [ ("H6 hashes sizes",
       spending_ctx (uC 0 [ uB (Bytes.of_string "hello") ]) ~sigs:[]
         ~outs:[] ~range:full_range,
       true) ];
  let d_src =
    probe_header
    ^ "!Probe methodsFor: 'validation'!\nvalidate: datum redeeming: \
       redeemer\n\
       ^ ((datum blob decodeAs: #Inner) val) = datum expected\n! !\n"
    ^ "!Probe methodsFor: 'datum'!\ndatumSpec\n\
       ^ (RecordSpec named: #ProbeDatum tag: 0) field: #blob type: \
       #OpaqueData; field: #expected type: #Integer; yourself\n!\n\
       innerSpec\n\
       ^ (RecordSpec named: #Inner tag: 0) field: #val type: #Integer; \
       yourself\n! !\n"
  in
  let d_arts = compile_source_probe d_src in
  let dmk blob e =
    spending_ctx (uC 0 [ blob; uI e ]) ~sigs:[] ~outs:[] ~range:full_range
  in
  check_cases ~arts:d_arts
    [ ("H6 decodeAs ok", dmk (uC 0 [ uI 7 ]) 7, true);
      ("H6 decodeAs bytes rejects", dmk (uB (Bytes.of_string "junk")) 7, false);
      ("H6 decodeAs arity rejects", dmk (uC 0 [ uI 7; uI 8 ]) 7, false);
      ("H6 decodeAs field type rejects", dmk (uC 0 [ uB seller_b ]) 7, false);
      ("H6 decodeAs wrong value", dmk (uC 0 [ uI 7 ]) 8, false) ]

let test_h8_tuples _ =
  let src =
    probe_src
      ~datum_fields:
        "field: #scores type: (MapSpec key: #Pkh value: #Integer); \
         field: #expected type: #Integer;"
      ~body:
        "^ ((datum scores inject: 0 into: [ :acc :e | acc + e value ]) = \
         datum expected) and: [ ((datum scores entries collect: \
         [ :e | e key ]) size) = 2 ]"
  in
  let arts = compile_source_probe src in
  let k1 = Bytes.make 28 'K' and k2 = Bytes.make 28 'L' in
  let mk e =
    spending_ctx
      (uC 0 [ uM [ (uB k1, uI 5); (uB k2, uI 7) ]; uI e ])
      ~sigs:[] ~outs:[] ~range:full_range
  in
  check_cases ~arts
    [ ("H8 inject tuple value", mk 12, true);
      ("H8 inject wrong sum", mk 11, false) ]

let test_c3_bombs _ =
  (* nested // — operand binds once *)
  let div_body =
    "^ datum n"
    ^ String.concat "" (List.init 14 (fun _ -> " // 2"))
    ^ " >= 0"
  in
  let div_arts =
    compile_source_probe
      (probe_src ~datum_fields:"field: #n type: #Integer;" ~body:div_body)
  in
  check_cases ~arts:div_arts
    [ ("C3 nested // completes",
       spending_ctx (uC 0 [ uI 100000 ]) ~sigs:[] ~outs:[] ~range:full_range,
       true) ];
  (* abs chain *)
  let abs_body =
    "^ datum n" ^ String.concat "" (List.init 10 (fun _ -> " abs"))
    ^ " >= 0"
  in
  let abs_arts =
    compile_source_probe
      (probe_src ~datum_fields:"field: #n type: #Integer;" ~body:abs_body)
  in
  check_cases ~arts:abs_arts
    [ ("C3 abs chain completes",
       spending_ctx (uC 0 [ uI (-5) ]) ~sigs:[] ~outs:[] ~range:full_range,
       true) ];
  (* min: chain *)
  let min_expr =
    List.fold_left (fun acc _ -> "(" ^ acc ^ " min: 100)") "datum n"
      (List.init 12 (fun _ -> ()))
  in
  let min_arts =
    compile_source_probe
      (probe_src ~datum_fields:"field: #n type: #Integer;"
         ~body:("^ " ^ min_expr ^ " >= 0"))
  in
  check_cases ~arts:min_arts
    [ ("C3 min chain completes",
       spending_ctx (uC 0 [ uI 5000 ]) ~sigs:[] ~outs:[] ~range:full_range,
       true) ];
  (* flat cascade chain: receiver evaluated once *)
  let casc_body =
    "| r |\n    r := datum n + 1"
    ^ String.concat "" (List.init 12 (fun _ -> "; + 1"))
    ^ ".\n    ^ r >= 0"
  in
  let casc_arts =
    compile_source_probe
      (probe_src ~datum_fields:"field: #n type: #Integer;" ~body:casc_body)
  in
  check_cases ~arts:casc_arts
    [ ("C3 cascade chain completes",
       spending_ctx (uC 0 [ uI 1 ]) ~sigs:[] ~outs:[] ~range:full_range,
       true) ];
  (* deep block-bearing helper chain: strict call-by-value binds *)
  let nhelpers = 25 in
  let helpers =
    String.concat "!\n"
      (List.init (nhelpers + 1) (fun i ->
           if i = nhelpers then
             Printf.sprintf "h%d: x\n    ^ x >= 0\n" i
           else
             Printf.sprintf
               "h%d: x\n    ^ (x >= 0) and: [ self h%d: (x + x) ]\n"
               i (i + 1)))
  in
  let chain_src =
    probe_header
    ^ "!Probe methodsFor: 'helpers'!\n" ^ helpers ^ "! !\n"
    ^ "!Probe methodsFor: 'validation'!\nvalidate: datum redeeming: \
       redeemer\n    ^ self h0: datum n\n! !\n"
    ^ "!Probe methodsFor: 'datum'!\ndatumSpec\n\
       ^ (RecordSpec named: #ProbeDatum tag: 0) field: #n type: \
       #Integer; yourself\n! !\n"
  in
  let chain_arts = compile_source_probe chain_src in
  check_cases ~arts:chain_arts
    [ ("C3 helper chain 25 completes",
       spending_ctx (uC 0 [ uI 1 ]) ~sigs:[] ~outs:[] ~range:full_range,
       true) ]

let test_h7_eval_m6_l2 _ =
  (* H7: multi-purpose compiles and evaluates *)
  let h7_src =
    probe_header
    ^ "!Probe methodsFor: 'validation'!\nvalidate: datum redeeming: \
       redeemer\n    ^ (self ownScriptHash) size >= 0\n! !\n"
    ^ "!Probe methodsFor: 'minting'!\npolicy: redeemer\n\
       ^ (self ownPolicy) size >= 0\n! !\n"
    ^ "!Probe methodsFor: 'datum'!\ndatumSpec\n\
       ^ (RecordSpec named: #ProbeDatum tag: 0) field: #x type: \
       #Integer; yourself\n! !\n"
  in
  let h7_arts = compile_source_probe h7_src in
  check_cases ~arts:h7_arts
    [ ("H7 spending ownScriptHash",
       spending_ctx (uC 0 [ uI 0 ]) ~sigs:[] ~outs:[] ~range:full_range,
       true) ];
  (* M6: fused select:+size *)
  let m6_src =
    probe_src
      ~datum_fields:
        "field: #items type: (ListSpec of: #Integer); field: #expected \
         type: #Integer;"
      ~body:
        "^ ((datum items select: [ :x | x > 1 ]) size) = datum expected"
  in
  let m6_arts = compile_source_probe m6_src in
  let m6mk items e =
    spending_ctx (uC 0 [ uL (List.map (fun n -> uI n) items); uI e ])
      ~sigs:[] ~outs:[] ~range:full_range
  in
  check_cases ~arts:m6_arts
    [ ("M6 fused select size", m6mk [ 1; 2; 3 ] 2, true);
      ("M6 fused select size wrong", m6mk [ 1; 2; 3 ] 3, false) ];
  (* L2: yourself on a cascade *)
  let ben = Bytes.make 28 'V' in
  let l2_src =
    probe_src ~datum_fields:"field: #beneficiary type: #Pkh;"
      ~body:
        "| tx |\n    tx := self txInfo.\n\
         ^ (tx checkSigner: datum beneficiary; yourself) \
         signedBy: datum beneficiary"
  in
  let l2_arts = compile_source_probe l2_src in
  let l2mk sigs =
    spending_ctx (uC 0 [ uB ben ]) ~sigs ~outs:[] ~range:full_range
  in
  check_cases ~arts:l2_arts
    [ ("L2 cascade yourself signed", l2mk [ ben ], true);
      ("L2 cascade yourself unsigned", l2mk [], false) ]

let test_cli_more _ =
  let vesting = example_path "examples/adatalk/vesting.atalk" in
  (* parse subcommand *)
  let (code, out) = run_cli ("parse " ^ vesting) in
  assert_equal 0 code ~msg:"cli parse";
  assert_bool "cli parse output" (includes out "validate:datum");
  (* --debug-labels compile *)
  let (code, _) = run_cli ("compile --debug-labels " ^ vesting) in
  assert_equal 0 code ~msg:"cli --debug-labels";
  (* -o output file *)
  let outpluc = Filename.temp_file "adatalk_out" ".uplc" in
  let (code, out) = run_cli ("compile -o " ^ outpluc ^ " " ^ vesting) in
  assert_equal 0 code ~msg:"cli -o";
  assert_bool "cli -o file exists" (Sys.file_exists outpluc);
  assert_bool "cli -o stamp" (includes out "stamp=");
  (* --source-map with -o writes <out>.map *)
  let (code, _) =
    run_cli ("compile --source-map -o " ^ outpluc ^ " " ^ vesting)
  in
  assert_equal 0 code ~msg:"cli --source-map -o";
  assert_bool "cli source map file" (Sys.file_exists (outpluc ^ ".map"));
  (try Sys.remove outpluc with _ -> ());
  (try Sys.remove (outpluc ^ ".map") with _ -> ());
  (* --source-map without -o/--json is refused cleanly *)
  let (code, out) = run_cli ("compile --source-map " ^ vesting) in
  assert_bool "cli --source-map refusal" (code <> 0);
  assert_bool "cli --source-map message" (includes out "source-map requires");
  (* trailing flags and empty = need values *)
  let (code, out) = run_cli "compile --output" in
  assert_bool "cli trailing --output" (code <> 0 && includes out "needs a value");
  let (code, out) = run_cli ("compile --params= " ^ vesting) in
  assert_bool "cli empty --params=" (code <> 0 && includes out "needs a value");
  (* negative ir: checker errors exit non-zero with ok:false *)
  let badf = Filename.temp_file "adatalk_bad" ".atalk" in
  (try
     let oc = open_out badf in
     output_string oc
       ("Validator subclass: #T\n    instanceVariableNames: ''\n    \
         classVariableNames: ''\n         uses: #SignerChecking\n    \
         category: 'T'!\n\
         Trait SignerChecking protocol: #SignerChecking requires:      \
         { #signerOk. } !\n\
         !T methodsFor: 'validation'!\nvalidate: datum redeeming: \
         redeemer\n    ^ true\n! !\n");
     close_out oc
   with _ -> ());
  let (code, out) = run_cli ("ir --json " ^ badf) in
  assert_bool "cli negative ir exit" (code <> 0);
  assert_bool "cli negative ir ok:false" (includes out "\"ok\":false");
  (try Sys.remove badf with _ -> ());
  (* eval / run / cost against a tiny datum probe.
     Datum CBOR: Constr0[I 5] = d8798105, Constr0[I -1] = d8798120. *)
  let probe = Filename.temp_file "adatalk_probe" ".atalk" in
  (try
     let oc = open_out probe in
     output_string oc
       (probe_src ~datum_fields:"field: #n type: #Integer;"
          ~body:"^ datum n >= 0");
     close_out oc
   with _ -> ());
  let (code, _) = run_cli ("eval " ^ probe ^ " --datum d8798105") in
  assert_equal 0 code ~msg:"cli eval accept";
  let (code, _) =
    run_cli ("eval --pluc " ^ probe ^ " --datum d8798105")
  in
  assert_equal 0 code ~msg:"cli eval --pluc accept";
  let (code, _) = run_cli ("run " ^ probe ^ " --datum d8798120") in
  assert_bool "cli run reject" (code <> 0);
  let (code, out) = run_cli ("cost " ^ probe ^ " --datum d8798105") in
  assert_equal 0 code ~msg:"cli cost";
  assert_bool "cli cost cpu" (includes out "cpu=");
  (try Sys.remove probe with _ -> ())

(* ---------- Round-2 re-review regressions (N1..N8) ---------- *)

let hex_of_bytes b =
  let buf = Buffer.create (Bytes.length b * 2) in
  Bytes.iter
    (fun c -> Buffer.add_string buf (Printf.sprintf "%02x" (Char.code c)))
    b;
  Buffer.contents buf

(* IR-level metrics: (EFold count, DecodeData count) over a program. *)
let rec ir_metrics e =
  let add2 (f1, d1) (f2, d2) = (f1 + f2, d1 + d2) in
  let sum_ms ms = List.fold_left (fun acc m -> add2 acc m) (0, 0) ms in
  match e with
  | IR.EFold (s, _) ->
      add2 (1, 0)
        (sum_ms
           [ ir_metrics s.IR.fold_acc_init;
             ir_metrics s.IR.fold_body;
             (match s.IR.fold_coll with
             | IR.UserList x -> ir_metrics x
             | _ -> (0, 0));
             (match s.IR.fold_pred with
             | None -> (0, 0)
             | Some x -> ir_metrics x) ])
  | IR.EUnop (op, a, _) ->
      let (f, d) = ir_metrics a in
      let d = d + (match op with IR.DecodeData _ -> 1 | _ -> 0) in
      (f, d)
  | IR.ELet (_, _, a, b, _) -> add2 (ir_metrics a) (ir_metrics b)
  | IR.ECall (_, args, _) -> sum_ms (List.map ir_metrics args)
  | IR.EBinop (_, a, b, _) -> add2 (ir_metrics a) (ir_metrics b)
  | IR.ETernop (_, a, b, c, _) ->
      sum_ms [ ir_metrics a; ir_metrics b; ir_metrics c ]
  | IR.EIf (a, b, c, _) -> sum_ms [ ir_metrics a; ir_metrics b; ir_metrics c ]
  | IR.EDispatch (arms, _) ->
      sum_ms (List.map (fun a -> ir_metrics a.IR.dispatch_body) arms)
  | IR.EMakeRecord (_, xs, _) -> sum_ms (List.map ir_metrics xs)
  | IR.EProject (a, _, _) -> ir_metrics a
  | IR.EMakeVariant (_, _, xs, _) -> sum_ms (List.map ir_metrics xs)
  | IR.EMatchVariant (a, arms, _) ->
      add2 (ir_metrics a)
        (sum_ms (List.map (fun a -> ir_metrics a.IR.arm_body) arms))
  | IR.ETxInProj (p, a, _) ->
      add2 (ir_metrics a)
        (match p with
        | IR.InTxOut (IR.OutPaysPkh x | IR.OutPaysScript x) -> ir_metrics x
        | IR.InTxOut (IR.OutAsset { policy; token }) ->
            add2 (ir_metrics policy) (ir_metrics token)
        | _ -> (0, 0))
  | IR.EListCons (a, b, _) -> add2 (ir_metrics a) (ir_metrics b)
  | IR.EListRev (a, _) -> ir_metrics a
  | IR.EListAt (a, b, _) -> add2 (ir_metrics a) (ir_metrics b)
  | IR.EMatchList (s, _) ->
      sum_ms
        [ ir_metrics s.IR.ml_list; ir_metrics s.IR.ml_nil;
          ir_metrics s.IR.ml_cons ]
  | IR.EFoldTree (s, _) ->
      add2 (ir_metrics s.IR.ft_root)
        (sum_ms (List.map (fun a -> ir_metrics a.IR.ta_body) s.IR.ft_arms))
  | IR.EMapKeys (a, _) | IR.EMapEntries (a, _) -> ir_metrics a
  | IR.EWithdrawOf (a, _) -> ir_metrics a
  | IR.EMintQty (a, b, _) -> add2 (ir_metrics a) (ir_metrics b)
  | IR.EListLen (a, _) -> ir_metrics a
  | IR.EDataKind (a, _) -> ir_metrics a
  | IR.EFence (_, a, _) -> ir_metrics a
  | IR.ETxOutProj (p, a, _) ->
      add2 (ir_metrics a)
        (match p with
        | IR.OutPaysPkh x | IR.OutPaysScript x -> ir_metrics x
        | IR.OutAsset { policy; token } ->
            add2 (ir_metrics policy) (ir_metrics token)
        | _ -> (0, 0))
  | IR.EFindUnique (s, _) ->
      sum_ms
        [ ir_metrics s.IR.find_pred;
          ir_metrics s.IR.find_body;
          (match s.IR.find_coll with
          | IR.UserList x -> ir_metrics x
          | _ -> (0, 0)) ]
  | IR.EMapLookup (a, b, _) -> add2 (ir_metrics a) (ir_metrics b)
  | IR.EForRange (s, _) ->
      sum_ms
        [ ir_metrics s.IR.for_lo; ir_metrics s.IR.for_hi;
          ir_metrics s.IR.for_acc_init; ir_metrics s.IR.for_body ]
  | IR.EMapFold (s, _) ->
      sum_ms
        [ ir_metrics s.IR.map_fold_map; ir_metrics s.IR.map_fold_acc_init;
          ir_metrics s.IR.map_fold_body ]
  | IR.EValueQty (a, b, c, _) ->
      sum_ms [ ir_metrics a; ir_metrics b; ir_metrics c ]
  | IR.EValueLovelace (a, _) -> ir_metrics a
  | IR.ERequire (a, _) -> ir_metrics a
  | _ -> (0, 0)

let program_metrics prog =
  let (f0, d0) = ir_metrics prog.IR.body in
  List.fold_left
    (fun (f, d) fn ->
      let (f2, d2) = ir_metrics fn.IR.fn_body in
      (f + f2, d + d2))
    (f0, d0) prog.IR.fns

let program_of_src src =
  match A.program_of_source ~path:"probe.atalk" src with
  | Ok p -> p
  | Error ds ->
      assert_failure
        (String.concat "; " (List.map D.to_string ds))

let fold_count_of_src src =
  fst (program_metrics (program_of_src src))

(* N1: method parameters shadow instance variables in lowering. *)
let test_n1_param_shadow _ =
  let pkh1 = Bytes.make 28 '1' and pkh2 = Bytes.make 28 '2' in
  let sidecar =
    "{\"params\":[{\"name\":\"owner\",\"data\":\"581c" ^ hex_of_bytes pkh1
    ^ "\"}]}"
  in
  let mk_src validate_body helpers =
    "Validator subclass: #Probe\n    instanceVariableNames: 'owner'\n    \
     classVariableNames: ''\n    poolDictionaries: ''\n    \
     category: 'AdaTalk-Examples'!\n"
    ^ "!Probe methodsFor: 'validation'!\nvalidate: datum redeeming: redeemer\n"
    ^ validate_body ^ "\n! !\n"
    ^ helpers
    ^ "!Probe methodsFor: 'datum'!\ndatumSpec\n\
       ^ (RecordSpec named: #ProbeDatum tag: 0) field: #beneficiary type: \
       #Pkh; yourself\n! !\n"
    ^ "!Probe methodsFor: 'params'!\nparamsSpec\n\
       ^ (ParamSpec named: #ProbeParams) param: #owner type: #Pkh; \
       yourself\n! !\n"
  in
  (* helper-parameter shadowing (get_or_build_fn path) *)
  let src =
    mk_src "    ^ self check: datum beneficiary\n"
      "!Probe methodsFor: 'helpers'!\ncheck: owner\n\
       ^ (self txInfo) signedBy: owner\n! !\n"
  in
  let arts =
    compile_src ~params:("n1_params.json", sidecar) ~path:"probe.atalk" src
  in
  let datum = uC 0 [ uB pkh2 ] in
  let mk sigs =
    spending_ctx datum ~sigs ~outs:[] ~range:full_range
  in
  check_cases ~arts
    [ ("N1 helper param rejects ivar signer", mk [ pkh1 ], false);
      ("N1 helper param accepts arg signer", mk [ pkh2 ], true) ];
  (* entry-parameter shadowing (entry_body_ir path): the datum
     parameter itself is named [owner]. *)
  let src2 =
    "Validator subclass: #Probe\n    instanceVariableNames: 'owner'\n    \
     classVariableNames: ''\n    poolDictionaries: ''\n    \
     category: 'AdaTalk-Examples'!\n"
    ^ "!Probe methodsFor: 'validation'!\nvalidate: owner redeeming: redeemer\n\
       ^ (self txInfo) signedBy: owner beneficiary\n! !\n"
    ^ "!Probe methodsFor: 'datum'!\ndatumSpec\n\
       ^ (RecordSpec named: #ProbeDatum tag: 0) field: #beneficiary type: \
       #Pkh; yourself\n! !\n"
    ^ "!Probe methodsFor: 'params'!\nparamsSpec\n\
       ^ (ParamSpec named: #ProbeParams) param: #owner type: #Pkh; \
       yourself\n! !\n"
  in
  let arts2 =
    compile_src ~params:("n1_params.json", sidecar) ~path:"probe.atalk" src2
  in
  check_cases ~arts:arts2
    [ ("N1 entry param rejects ivar signer", mk [ pkh1 ], false);
      ("N1 entry param accepts datum signer", mk [ pkh2 ], true) ]

(* N2: sound type-directed fusion — positive cases fuse, May_fail /
   user-helper predicates never fuse and keep identical verdicts. *)
let test_n2_fusion _ =
  let fields =
    "field: #items type: (ListSpec of: #Integer); field: #expected \
     type: #Integer;"
  in
  let pairs =
    [ ( "size",
        "^ ((datum items select: [ :x | x > 1 ]) size) = datum expected",
        "| kept |\n    kept := datum items select: [ :x | x > 1 ].\n\
         ^ kept size = datum expected" );
      ( "inject:into:",
        "^ (((datum items select: [ :x | x > 1 ]) inject: 0 into: \
          [ :acc :x | acc + x ]) = datum expected)",
        "| kept |\n    kept := datum items select: [ :x | x > 1 ].\n\
         ^ (kept inject: 0 into: [ :acc :x | acc + x ]) = datum expected" );
      ( "allSatisfy:",
        "^ (datum items select: [ :x | x > 1 ]) allSatisfy: \
         [ :x | x < 10 ]",
        "| kept |\n    kept := datum items select: [ :x | x > 1 ].\n\
         ^ kept allSatisfy: [ :x | x < 10 ]" );
      ( "anySatisfy:",
        "^ (datum items select: [ :x | x > 1 ]) anySatisfy: \
         [ :x | x = 2 ]",
        "| kept |\n    kept := datum items select: [ :x | x > 1 ].\n\
         ^ kept anySatisfy: [ :x | x = 2 ]" ) ]
  in
  List.iter
    (fun (label, fused_body, unfused_body) ->
      let fused_src = probe_src ~datum_fields:fields ~body:fused_body in
      let unfused_src =
        probe_src ~datum_fields:fields ~body:unfused_body
      in
      let fc = fold_count_of_src fused_src in
      let uc = fold_count_of_src unfused_src in
      assert_bool
        (Printf.sprintf "N2 %s fuses: fused folds %d < unfused %d"
           label fc uc)
        (fc < uc))
    pairs;
  (* fused inject evaluates correctly on Eval_reference == pluc *)
  let inj_arts =
    compile_source_probe
      (probe_src ~datum_fields:fields
         ~body:
           "^ (((datum items select: [ :x | x > 1 ]) inject: 0 into: \
            [ :acc :x | acc + x ]) = datum expected)")
  in
  let inj_mk items e =
    spending_ctx
      (uC 0 [ uL (List.map (fun n -> uI n) items); uI e ])
      ~sigs:[] ~outs:[] ~range:full_range
  in
  check_cases ~arts:inj_arts
    [ ("N2 fused inject ok", inj_mk [ 1; 2; 3 ] 5, true);
      ("N2 fused inject wrong", inj_mk [ 1; 2; 3 ] 6, false) ];
  (* mint_policy.atalk fuses vs an unfused-temp twin *)
  let mint_src =
    read_file (example_path "examples/adatalk/mint_policy.atalk")
  in
  let mint_unfused_src =
    "Validator subclass: #MintPolicy\n    instanceVariableNames: \
     'owner tokenName'\n    classVariableNames: ''\n    \
     poolDictionaries: ''\n    category: 'AdaTalk-Examples'!\n\n\
     !MintPolicy methodsFor: 'minting'!\npolicy: redeemer\n    \
     | tx kept keptTok |\n    tx := self txInfo.\n    kept := tx \
     mintFlattened select: [ :e | e policy = self ownPolicy ].\n    \
     keptTok := tx mintFlattened select: [ :e | (e policy = self \
     ownPolicy) and: [ e token = tokenName ] ].\n    ^ redeemer caseOf: {\n\
     [ #Mint ] -> [\n            ((tx checkSigner: owner)\n                \
     and: [ kept size = 1 ])\n                and: [ (keptTok inject: 0 \
     into: [ :acc :e | acc + e qty ]) = 1 ] ].\n        [ #Burn ] -> [\n\
     ((tx checkSigner: owner)\n                and: [ kept size > 0 ])\n\
     and: [ kept allSatisfy: [ :e | e qty < 0 ] ] ] }\n! !\n\n\
     !MintPolicy methodsFor: 'datum'\n!\nredeemerSpec\n\
       ^ (VariantSpec named: #MintAction)\n        arm: #Mint tag: 0;\n\
     arm: #Burn tag: 1;\n        yourself\n!\nparamsSpec\n    \
     ^ (ParamSpec named: #MintPolicy)\n        param: #owner type: #Pkh;\n\
     param: #tokenName type: #AssetName;\n        yourself\n! !\n"
  in
  let mint_fc = fold_count_of_src mint_src in
  let mint_uc = fold_count_of_src mint_unfused_src in
  assert_bool
    (Printf.sprintf
       "N2 mint_policy fuses selects: fused folds %d < unfused %d"
       mint_fc mint_uc)
    (mint_fc < mint_uc);
  (* ---- negative fusion: user helper [fee] ---- *)
  let fee_src unfused =
    let body =
      if unfused then
        "| tx kept |\n    tx := self txInfo.\n\
         kept := tx outputs select: [ :o | (o lovelace > 150) or: \
         [ self fee ] ].\n\
         ^ kept anySatisfy: [ :o | o lovelace >= 100 ]"
      else
        "| tx |\n    tx := self txInfo.\n\
         ^ (tx outputs select: [ :o | (o lovelace > 150) or: [ self fee ] ]) \
         anySatisfy: [ :o | o lovelace >= 100 ]"
    in
    probe_header
    ^ "!Probe methodsFor: 'helpers'!\nfee\n\
       ^ (self txInfo) checkSigner: self datum beneficiary\n! !\n"
    ^ "!Probe methodsFor: 'validation'!\nvalidate: datum redeeming: \
       redeemer\n    " ^ body ^ "\n! !\n"
    ^ "!Probe methodsFor: 'datum'!\ndatumSpec\n\
       ^ (RecordSpec named: #ProbeDatum tag: 0) field: #beneficiary type: \
       #Pkh; yourself\n! !\n"
  in
  let ben = Bytes.make 28 'V' in
  let fee_datum = uC 0 [ uB ben ] in
  let fee_outs =
    [ txout (addr_pkh seller_b) 200 [] None;
      txout (addr_pkh seller_b) 50 [] None ]
  in
  let assert_no_fusion ~label fused unfused =
    let fc = fold_count_of_src fused in
    let uc = fold_count_of_src unfused in
    assert_equal ~msg:(label ^ ": fold counts equal (no fusion)") uc fc
  in
  assert_no_fusion ~label:"N2 fee helper" (fee_src false) (fee_src true);
  List.iter
    (fun unfused ->
      let arts = compile_source_probe (fee_src unfused) in
      let tag = if unfused then "unfused" else "fused-form" in
      check_cases ~arts
        [ ("N2 fee " ^ tag ^ " unsigned rejects",
           spending_ctx fee_datum ~sigs:[] ~outs:fee_outs
             ~range:full_range,
           false);
          ("N2 fee " ^ tag ^ " signed accepts",
           spending_ctx fee_datum ~sigs:[ ben ] ~outs:fee_outs
             ~range:full_range,
           true) ])
    [ false; true ];
  (* ---- negative fusion: May_fail primitives ---- *)
  let mayfail_case ~label ~fields ~pred ~datum ~outs =
    let fused_body =
      "| tx |\n    tx := self txInfo.\n    ^ (((tx outputs select: [ :o | "
      ^ pred ^ " ]) size) > 0)"
    in
    let unfused_body =
      "| tx kept |\n    tx := self txInfo.\n\
       kept := tx outputs select: [ :o | " ^ pred ^ " ].\n\
       ^ (kept size) > 0"
    in
    let fused_src = probe_src ~datum_fields:fields ~body:fused_body in
    let unfused_src =
      probe_src ~datum_fields:fields ~body:unfused_body
    in
    assert_no_fusion ~label fused_src unfused_src;
    List.iter
      (fun (src, tag) ->
        let arts = compile_source_probe src in
        check_cases ~arts
          [ (label ^ " " ^ tag ^ " rejects identically",
             spending_ctx datum ~sigs:[] ~outs ~range:full_range,
             false) ])
      [ (fused_src, "fused-form"); (unfused_src, "unfused") ]
  in
  mayfail_case ~label:"N2 inlineDatum"
    ~fields:"field: #blob type: #OpaqueData;"
    ~pred:"o inlineDatum = datum blob"
    ~datum:(uC 0 [ uC 0 [ uI 7 ] ])
    ~outs:
      [ txout (addr_pkh seller_b) 200 [] (Some (uC 0 [ uI 7 ]));
        txout (addr_pkh seller_b) 200 [] None ];
  mayfail_case ~label:"N2 scriptHash"
    ~fields:"field: #sh type: #ScriptHash;"
    ~pred:"o scriptHash = datum sh"
    ~datum:(uC 0 [ uB script_h ])
    ~outs:
      [ txout (addr_script script_h) 200 [] None;
        txout (addr_pkh seller_b) 200 [] None ];
  mayfail_case ~label:"N2 paymentPkh"
    ~fields:"field: #beneficiary type: #Pkh;"
    ~pred:"o paymentPkh = datum beneficiary"
    ~datum:(uC 0 [ uB seller_b ])
    ~outs:
      [ txout (addr_pkh seller_b) 200 [] None;
        txout (addr_script script_h) 200 [] None ]

(* N4: PosixTime wire coercions in //, abs, min:/max:, inject:into:
   (fused + unfused) and detect:ifNone:. *)
let test_n4_wire _ =
  let fields =
    "field: #deadline type: #PosixTime; field: #times type: \
     (ListSpec of: #Integer); field: #ptimes type: \
     (ListSpec of: #PosixTime);"
  in
  let probe body datum accept label =
    let arts = compile_source_probe (probe_src ~datum_fields:fields ~body) in
    check_cases ~arts [ (label, datum, accept) ]
  in
  let mk deadline times ptimes =
    spending_ctx
      (uC 0
         [ uI deadline;
           uL (List.map (fun n -> uI n) times);
           uL (List.map (fun n -> uI n) ptimes) ])
      ~sigs:[] ~outs:[] ~range:full_range
  in
  probe "^ (datum deadline // 2) = 500" (mk 1000 [] []) true
    "N4 deadline // 2";
  probe "^ (datum deadline // 2) = 500" (mk 999 [] []) false
    "N4 deadline // 2 wrong";
  probe "^ (100 // datum deadline) = 0" (mk 1000 [] []) true
    "N4 100 // deadline";
  probe "^ (100 // datum deadline) = 0" (mk 50 [] []) false
    "N4 100 // deadline wrong";
  probe "^ (datum deadline div: 2) = 500" (mk 1000 [] []) true
    "N4 deadline div: 2";
  probe "^ (datum deadline abs) = 1000" (mk 1000 [] []) true
    "N4 deadline abs";
  probe "^ (datum deadline abs) = 1000" (mk 999 [] []) false
    "N4 deadline abs wrong";
  probe "^ (datum deadline min: 100) = 100" (mk 1000 [] []) true
    "N4 deadline min: 100";
  probe "^ (datum deadline min: 100) = 100" (mk 50 [] []) false
    "N4 deadline min: wrong";
  probe "^ (datum deadline max: 100) = 1000" (mk 1000 [] []) true
    "N4 deadline max: 100";
  probe "^ (datum deadline max: 100) = 1000" (mk 50 [] []) false
    "N4 deadline max: wrong";
  probe
    "^ ((datum times inject: datum deadline into: [ :acc :x | 0 ]) = 0)"
    (mk 1000 [ 1; 2 ] []) true "N4 unfused inject posix init";
  probe
    "^ ((datum times inject: datum deadline into: [ :acc :x | 0 ]) = 0)"
    (mk 1000 [] []) false "N4 unfused inject empty keeps deadline";
  probe
    "^ (((datum times select: [ :x | x > 0 ]) inject: datum deadline \
      into: [ :acc :x | 0 ]) = 0)"
    (mk 1000 [ 1; 2 ] []) true "N4 fused inject posix init";
  probe
    "^ (((datum times select: [ :x | x > 0 ]) inject: datum deadline \
      into: [ :acc :x | 0 ]) = 0)"
    (mk 1000 [ 0 - 1 ] []) false "N4 fused inject empty keeps deadline";
  probe
    "^ ((datum ptimes detect: [ :t | t > 0 ] ifNone: [ 0 ]) = 1000)"
    (mk 1000 [] [ 1000; 2000 ]) true "N4 detect posix some";
  probe
    "^ ((datum ptimes detect: [ :t | t > 0 ] ifNone: [ 0 ]) = 1000)"
    (mk 1000 [] []) false "N4 detect posix none";
  (* N8 eval: tuple equality + cascaded binary minus statement *)
  let tup_fields =
    "field: #scores type: (MapSpec key: #Pkh value: #Integer);"
  in
  let tup_arts =
    compile_source_probe
      (probe_src ~datum_fields:tup_fields
         ~body:
           "^ (((datum scores entries collect: [ :e | e = e ]) size) >= 1) \
            and: [ ((datum scores entries collect: \
            [ :e | e key = e key ]) size) >= 1 ]")
  in
  check_cases ~arts:tup_arts
    [ ( "N8 tuple equality holds",
        spending_ctx (uC 0 [ uM [ (uB seller_b, uI 5) ] ]) ~sigs:[]
          ~outs:[] ~range:full_range,
        true );
      ( "N8 tuple equality empty map",
        spending_ctx (uC 0 [ uM [] ]) ~sigs:[] ~outs:[] ~range:full_range,
        false ) ];
  let casc_arts =
    compile_source_probe
      (probe_src ~datum_fields:"field: #n type: #Integer;"
         ~body:"| x |\n    x := 1.\n    x + 1; -2.\n    ^ x = datum n")
  in
  check_cases ~arts:casc_arts
    [ ( "N8 cascade minus statement",
        spending_ctx (uC 0 [ uI 1 ]) ~sigs:[] ~outs:[] ~range:full_range,
        true );
      ( "N8 cascade minus wrong expected",
        spending_ctx (uC 0 [ uI 2 ]) ~sigs:[] ~outs:[] ~range:full_range,
        false ) ]

(* N5: multi-purpose helpers inherit the caller's purpose. *)
let test_n5_multipurpose _ =
  let src =
    probe_header
    ^ "!Probe methodsFor: 'helpers'!\ncheckOwn\n\
       ^ self ownScriptHash size = 28\n! !\n"
    ^ "!Probe methodsFor: 'helpers'!\ncheckDatum | d |\n\
       d := self datum.\n    ^ d x >= 0\n! !\n"
    ^ "!Probe methodsFor: 'helpers'!\ncheckPol\n\
       ^ self ownPolicy size = 28\n! !\n"
    ^ "!Probe methodsFor: 'validation'!\nvalidate: datum redeeming: \
       redeemer\n    ^ (self checkOwn) and: [ self checkDatum ]\n! !\n"
    ^ "!Probe methodsFor: 'minting'!\npolicy: redeemer\n\
       ^ self checkPol\n! !\n"
    ^ "!Probe methodsFor: 'datum'!\ndatumSpec\n\
       ^ (RecordSpec named: #ProbeDatum tag: 0) field: #x type: \
       #Integer; yourself\n! !\n"
  in
  let arts = compile_source_probe src in
  let mint_ctx =
    ctx ~inputs:[] ~outputs:[] ~sigs:[] ~range:full_range
      ~redeemer:(uC 0 []) ~si:scriptinfo_minting ()
  in
  check_cases ~arts
    [ ( "N5 spending helpers accept",
        spending_ctx (uC 0 [ uI 5 ]) ~sigs:[] ~outs:[] ~range:full_range,
        true );
      ( "N5 spending checkDatum rejects negative",
        spending_ctx (uC 0 [ uI (-1) ]) ~sigs:[] ~outs:[]
          ~range:full_range,
        false );
      ("N5 minting checkPol accepts", mint_ctx, true) ]

(* N6: decodeAs: binds DecodeData once (single IR decode). *)
let test_n6_decode_once _ =
  let src =
    probe_header
    ^ "!Probe methodsFor: 'validation'!\nvalidate: datum redeeming: \
       redeemer\n    ^ ((datum blob decodeAs: #Inner2) a) >= 0\n! !\n"
    ^ "!Probe methodsFor: 'datum'!\ndatumSpec\n\
       ^ (RecordSpec named: #ProbeDatum tag: 0) field: #blob type: \
       #OpaqueData; yourself\n!\ninnerSpec\n\
       ^ (RecordSpec named: #Inner2 tag: 0) field: #a type: #Bps; \
       field: #b type: #Lovelace; field: #c type: #Pkh; yourself\n! !\n"
  in
  let (_folds, decodes) = program_metrics (program_of_src src) in
  assert_equal ~msg:"N6 DecodeData appears exactly once" 1 decodes;
  let arts = compile_source_probe src in
  let mk blob =
    spending_ctx (uC 0 [ blob ]) ~sigs:[] ~outs:[] ~range:full_range
  in
  check_cases ~arts
    [ ( "N6 decodeAs valid record",
        mk (uC 0 [ uI 500; uI 100; uB seller_b ]),
        true );
      ( "N6 decodeAs bad field type rejects",
        mk (uC 0 [ uB seller_b; uI 100; uB seller_b ]),
        false ) ]


(* R1: params shadowing an ivar must not corrupt [self] ivars, on the
   non-inlined (fn_decl), inlined (block helper), and record entry
   param paths. Contract [owner] is PKH1; the shadowing caller values
   are PKH2 (datum beneficiary) / the datum record itself. *)
let test_r1_ivar_isolation _ =
  let pkh1 = Bytes.make 28 '1' and pkh2 = Bytes.make 28 '2' in
  let sidecar =
    "{\"params\":[{\"name\":\"owner\",\"data\":\"581c" ^ hex_of_bytes pkh1
    ^ "\"}]}"
  in
  let hdr =
    "Validator subclass: #Probe\n    instanceVariableNames: 'owner'\n    \
     classVariableNames: ''\n    poolDictionaries: ''\n    \
     category: 'AdaTalk-Examples'!\n"
  in
  let tail =
    "!Probe methodsFor: 'datum'!\ndatumSpec\n\
     ^ (RecordSpec named: #ProbeDatum tag: 0) field: #beneficiary type: \
     #Pkh; yourself\n! !\n\
     !Probe methodsFor: 'params'!\nparamsSpec\n\
     ^ (ParamSpec named: #ProbeParams) param: #owner type: #Pkh; \
     yourself\n! !\n"
  in
  let mk_src validate helpers =
    hdr ^ "!Probe methodsFor: 'validation'!\n" ^ validate ^ "\n! !\n"
    ^ helpers ^ tail
  in
  let datum = uC 0 [ uB pkh2 ] in
  let run label src =
    let arts =
      compile_src ~params:("r1_params.json", sidecar) ~path:"probe.atalk" src
    in
    check_cases ~arts
      [ ( label ^ " accepts contract owner",
          spending_ctx datum ~sigs:[ pkh1 ] ~outs:[] ~range:full_range,
          true );
        ( label ^ " rejects caller/shadow value",
          spending_ctx datum ~sigs:[ pkh2 ] ~outs:[] ~range:full_range,
          false );
        ( label ^ " rejects unsigned",
          spending_ctx datum ~sigs:[] ~outs:[] ~range:full_range,
          false ) ]
  in
  (* 1. non-inlined: [outer: owner] shadows the ivar across a fn_decl call *)
  run "R1 non-inlined"
    (mk_src
       "validate: datum redeeming: redeemer\n    ^ self outer: datum beneficiary"
       "!Probe methodsFor: 'helpers'!\nouter: owner\n    ^ self checkOwner\n! \
        !\n!Probe methodsFor: 'helpers'!\ncheckOwner\n\
        ^ (self txInfo) signedBy: owner\n! !\n");
  (* 2. inlined block helper across a shadowing param *)
  run "R1 inlined block"
    (mk_src
       "validate: datum redeeming: redeemer\n    ^ self outer: datum beneficiary"
       "!Probe methodsFor: 'helpers'!\nouter: owner\n    ^ self checkOwner\n! \
        !\n!Probe methodsFor: 'helpers'!\ncheckOwner\n\
        ^ true and: [ (self txInfo) signedBy: owner ]\n! !\n");
  (* 3. record entry param named [owner] (= the datum) shadows the ivar *)
  run "R1 entry param non-inlined"
    (mk_src
       "validate: owner redeeming: redeemer\n    ^ self checkOwner"
       "!Probe methodsFor: 'helpers'!\ncheckOwner\n\
        ^ (self txInfo) signedBy: owner\n! !\n");
  run "R1 entry param inlined"
    (mk_src
       "validate: owner redeeming: redeemer\n    ^ self checkOwner"
       "!Probe methodsFor: 'helpers'!\ncheckOwner\n\
        ^ true and: [ (self txInfo) signedBy: owner ]\n! !\n")

(* R2: multi-purpose helpers using continuing-datum sends, a [super]
   override of a purpose-gated method, and a cascaded purpose-gated
   send must inline (no CIR-E-PURPOSE / CIR-E-TYPE under EDispatch). *)
let test_r2_multipurpose_helpers _ =
  let datum_tail =
    "!Probe methodsFor: 'datum'!\ndatumSpec\n\
     ^ (RecordSpec named: #ProbeDatum tag: 0) field: #x type: #Integer; \
     yourself\n! !\n"
  in
  let mint_ctx =
    ctx ~inputs:[] ~outputs:[] ~sigs:[] ~range:full_range
      ~redeemer:(uC 0 []) ~si:scriptinfo_minting ()
  in
  (* 1. continuing-datum selectors on any receiver are purpose-gated *)
  List.iter
    (fun sel ->
      let src =
        probe_header
        ^ "!Probe methodsFor: 'helpers'!\ncheckCont: d\n\
           ^ (self txInfo) " ^ sel ^ " d\n! !\n"
        ^ "!Probe methodsFor: 'validation'!\nvalidate: datum redeeming: \
           redeemer\n    ^ self checkCont: datum\n! !\n"
        ^ "!Probe methodsFor: 'minting'!\npolicy: redeemer\n    ^ true\n! !\n"
        ^ datum_tail
      in
      let arts = compile_source_probe src in
      let datum = uC 0 [ uI 5 ] in
      let cont_out = txout (addr_script script_h) 1_000_000 [] (Some datum) in
      let wrong_out =
        txout (addr_script script_h) 1_000_000 [] (Some (uC 0 [ uI 6 ]))
      in
      let no_out = txout (addr_script script_h) 1_000_000 [] None in
      check_cases ~arts
        [ ( "R2 continuing " ^ sel ^ " accepts continuing output",
            spending_ctx datum ~sigs:[] ~outs:[ cont_out ]
              ~range:full_range,
            true );
          ( "R2 continuing " ^ sel ^ " rejects wrong datum",
            spending_ctx datum ~sigs:[] ~outs:[ wrong_out ]
              ~range:full_range,
            false );
          ( "R2 continuing " ^ sel ^ " rejects missing continuing output",
            spending_ctx datum ~sigs:[] ~outs:[ no_out ] ~range:full_range,
            false ) ])
    [ "checkContinuingDatum:"; "continuesWith:"; "checkContinuing:" ];
  (* 2. [super] override of a purpose-gated method resolves from the
     superclass, not the overriding class *)
  let super_src =
    "Validator subclass: #Base\n    instanceVariableNames: ''\n    \
     classVariableNames: ''\n    poolDictionaries: ''\n    \
     category: 'AdaTalk-Examples'!\n\
     Base subclass: #Probe\n    instanceVariableNames: ''\n    \
     classVariableNames: ''\n    poolDictionaries: ''\n    \
     category: 'AdaTalk-Examples'!\n\
     !Base methodsFor: 'helpers'!\ncheckOwn\n\
     ^ self ownScriptHash size = 28\n! !\n\
     !Probe methodsFor: 'helpers'!\ncheckOwn\n    ^ super checkOwn\n! !\n\
     !Probe methodsFor: 'validation'!\nvalidate: datum redeeming: \
     redeemer\n    ^ self checkOwn\n! !\n\
     !Probe methodsFor: 'minting'!\npolicy: redeemer\n    ^ true\n! !\n"
    ^ datum_tail
  in
  let super_arts = compile_source_probe super_src in
  check_cases ~arts:super_arts
    [ ( "R2 super checkOwn spending accepts",
        spending_ctx (uC 0 [ uI 5 ]) ~sigs:[] ~outs:[] ~range:full_range,
        true );
      ("R2 super checkOwn minting accepts", mint_ctx, true) ];
  (* 3. cascaded purpose-gated send: every cascade message counts, and
     cascading on [self] binds the real TRecord wire type *)
  let casc_src =
    probe_header
    ^ "!Probe methodsFor: 'helpers'!\nnoop\n    ^ true\n! !\n"
    ^ "!Probe methodsFor: 'helpers'!\ncheckOwn\n\
       ^ (self noop; ownScriptHash) size = 28\n! !\n"
    ^ "!Probe methodsFor: 'validation'!\nvalidate: datum redeeming: \
       redeemer\n    ^ self checkOwn\n! !\n"
    ^ "!Probe methodsFor: 'minting'!\npolicy: redeemer\n    ^ true\n! !\n"
    ^ datum_tail
  in
  let casc_arts = compile_source_probe casc_src in
  check_cases ~arts:casc_arts
    [ ( "R2 cascade ownScriptHash spending accepts",
        spending_ctx (uC 0 [ uI 5 ]) ~sigs:[] ~outs:[] ~range:full_range,
        true );
      ("R2 cascade ownScriptHash minting accepts", mint_ctx, true) ]


(* ---------- Modern Option A vs legacy chunk identity ---------- *)

let flat_of arts =
  match
    Cabol_backend.Cli_eval.flat_bytes_gated
      ~target:Cabol_backend.Backend_config.Cardano_uplc_v3 arts
  with
  | Some b -> Bytes.to_string b
  | None -> assert_failure "cannot encode flat bytes"

let assert_same_flat label modern legacy =
  let ma = compile_src ~path:"modern.atalk" modern in
  let la = compile_src ~path:"legacy.atalk" legacy in
  assert_equal ~msg:(label ^ " uplc_text identical")
    la.Cabol_backend.Backend_artifacts.uplc_text
    ma.Cabol_backend.Backend_artifacts.uplc_text;
  assert_equal ~msg:(label ^ " flat bytes identical")
    (flat_of la) (flat_of ma)

let legacy_escrow = {legacy|"Escrow: shootout ABI exact. Datum Constr 0 [Buyer Pkh, Seller Pkh, Price Lovelace];
Release Constr 0 [], Refund Constr 1 []. Release: buyer signed, pays seller >= price
(summed across outputs). Refund: seller signed, pays buyer >= price. No deadline."
Validator subclass: #Escrow
    instanceVariableNames: ''
    classVariableNames: ''
    poolDictionaries: ''
    category: 'AdaTalk-Examples'!

!Escrow methodsFor: 'validation'!
validate: datum redeeming: redeemer
    | tx |
    tx := self txInfo.
    ^ redeemer caseOf: {
        [ #Release ] -> [
            tx checkSigner: datum buyer;
               checkPaidTo: datum seller atLeast: datum price ].
        [ #Refund ] -> [
            tx checkSigner: datum seller;
               checkPaidTo: datum buyer atLeast: datum price ] }
! !

!Escrow methodsFor: 'datum'
!
datumSpec
    ^ (RecordSpec named: #EscrowDatum tag: 0)
        field: #buyer type: #Pkh;
        field: #seller type: #Pkh;
        field: #price type: #Lovelace;
        yourself
!
redeemerSpec
    ^ (VariantSpec named: #EscrowAction)
        arm: #Release tag: 0;
        arm: #Refund tag: 1;
        yourself
! !|legacy}

let modern_escrow =
  {|"Escrow: shootout ABI exact. Datum Constr 0 [Buyer Pkh, Seller Pkh, Price Lovelace];
Release Constr 0 [], Refund Constr 1 []. Release: buyer signed, pays seller >= price
(summed across outputs). Refund: seller signed, pays buyer >= price. No deadline."
Validator subclass: Escrow [
    datum EscrowDatum tag: 0 [
        buyer : Pkh.
        seller : Pkh.
        price : Lovelace.
    ]
    redeemer EscrowAction [
        Release tag: 0.
        Refund tag: 1.
    ]
    validate: datum redeeming: redeemer [
        | tx |
        tx := self txInfo.
        ^ redeemer caseOf: {
            #Release -> [
                tx checkSigner: datum buyer;
                   checkPaidTo: datum seller atLeast: datum price ].
            #Refund -> [
                tx checkSigner: datum seller;
                   checkPaidTo: datum buyer atLeast: datum price ] }
    ]
]
|}

let legacy_vesting = {legacy|"Vesting: beneficiary signed and validity starts strictly after deadline.
Datum ABI (SPADA shootout parity): Constr 0 [Beneficiary Pkh, Deadline PosixTime].
Any redeemer (opaque). @test vesting accept/reject vectors in test/adatalk."
Validator subclass: #Vesting
    instanceVariableNames: ''
    classVariableNames: ''
    poolDictionaries: ''
    category: 'AdaTalk-Examples'!

!Vesting methodsFor: 'validation'!
validate: datum redeeming: redeemer
    "Answer true iff signed by beneficiary and range starts strictly after deadline."
    | tx |
    tx := self txInfo.
    ^ (tx signatories includes: datum beneficiary)
        and: [ tx validityRange startsStrictlyAfter: datum deadline ]
! !

!Vesting methodsFor: 'datum'
!
datumSpec
    ^ (RecordSpec named: #VestingDatum tag: 0)
        field: #beneficiary type: #Pkh;
        field: #deadline type: #PosixTime;
        yourself
!
redeemerSpec
    ^ OpaqueSpec named: #VestingRedeemer; yourself
! !|legacy}

let modern_vesting =
  {|"Vesting: beneficiary signed and validity starts strictly after deadline.
Datum ABI (SPADA shootout parity): Constr 0 [Beneficiary Pkh, Deadline PosixTime].
Any redeemer (opaque). @test vesting accept/reject vectors in test/adatalk."
Validator subclass: Vesting [
    datum VestingDatum tag: 0 [
        beneficiary : Pkh.
        deadline : PosixTime.
    ]
    redeemer VestingRedeemer opaque.
    validate: datum redeeming: redeemer [
        "Answer true iff signed by beneficiary and range starts strictly after deadline."
        | tx |
        tx := self txInfo.
        ^ (tx signatories includes: datum beneficiary)
            and: [ tx validityRange startsStrictlyAfter: datum deadline ]
    ]
]
|}

let legacy_probe =
  {|Validator subclass: #Probe
    instanceVariableNames: 'owner tokenName'
    classVariableNames: ''
    poolDictionaries: ''
    category: 'T'!
!Probe methodsFor: 'minting'!
policy: redeemer
    | tx |
    tx := self txInfo.
    ^ redeemer caseOf: {
        [ #Mint ] -> [ :feeBps :note |
            ((tx checkSigner: owner) and: [ feeBps > 0 ]) and: [ note = tokenName ] ].
        [ #Burn ] -> [ :qty |
            (tx checkSigner: owner) and: [ qty < 0 ] ] }
! !
!Probe methodsFor: 'datum'!
datumSpec
    ^ (RecordSpec named: #ProbeDatum tag: 0)
        field: #pot type: #Lovelace;
        yourself
!
redeemerSpec
    ^ (VariantSpec named: #ProbeAction)
        arm: #Mint tag: 0 field: #feeBps type: #Bps;
        field: #note type: #Bytes;
        arm: #Burn tag: 1 field: #qty type: #Integer;
        yourself
!
paramsSpec
    ^ (ParamSpec named: #Probe)
        param: #owner type: #Pkh;
        param: #tokenName type: #AssetName;
        yourself
! !
|}

let modern_probe =
  {|Validator subclass: Probe [
    params [
        owner : Pkh.
        tokenName : AssetName.
    ]
    datum ProbeDatum tag: 0 [
        pot : Lovelace.
    ]
    redeemer ProbeAction [
        Mint tag: 0 fields: (feeBps : Bps, note : Bytes).
        Burn tag: 1 field: (qty : Integer).
    ]
    policy: redeemer [
        | tx |
        tx := self txInfo.
        ^ redeemer caseOf: {
            #Mint -> [ :feeBps :note |
                ((tx checkSigner: owner) and: [ feeBps > 0 ]) and: [ note = tokenName ] ].
            #Burn -> [ :qty |
                (tx checkSigner: owner) and: [ qty < 0 ] ] }
    ]
]
|}

let test_modern_legacy_identity _ =
  assert_same_flat "escrow" modern_escrow legacy_escrow;
  assert_same_flat "vesting (opaque redeemer)" modern_vesting legacy_vesting;
  assert_same_flat "probe (params + multi-field arms)" modern_probe legacy_probe

let test_example_flat_sizes _ =
  (* Sizes re-pinned after [-O2/-O3] [ERequire] tail-pushdown and the
     single-pass [mint_policy] fold (555 -> 446). *)
  let expected =
    [ ("examples/adatalk/vesting.atalk", 261);
      ("examples/adatalk/escrow.atalk", 399);
      ("examples/adatalk/mint_policy.atalk", 435);
      ("examples/adatalk/treasury_split.atalk", 598) ]
  in
  List.iter
    (fun (rel, size) ->
      let path = example_path rel in
      let arts = compile_src ~path (read_file path) in
      assert_equal ~msg:(rel ^ " flat size") size
        (String.length (flat_of arts)))
    expected

(* Wave 4B 5: fold search arguments are evaluated exactly once
   before the fold. A faulting decode argument must fault even on
   an empty collection (pre-fix it was evaluated 0x there and Nx
   per element otherwise, inside the fold body). *)
let test_wave4b_fold_args_once _ =
  let ben = Bytes.make 28 'V' in
  let short = Bytes.of_string "\001\002" in
  let mk_src expr fields =
    probe_header
    ^ "!Probe methodsFor: 'validation'!\nvalidate: datum redeeming: redeemer\n    | tx |\n    tx := self txInfo.\n    ^ (("
    ^ expr
    ^ ") ifTrue: [ false ] ifFalse: [ true ])\n! !\n!Probe methodsFor: 'datum'!\ndatumSpec\n    ^ (RecordSpec named: #ProbeDatum tag: 0) "
    ^ fields
    ^ " yourself\n!\ninnerSpec\n    ^ (RecordSpec named: #Inner tag: 0) field: #who type: #Pkh; yourself\n! !\n"
  in
  let arg = "((datum blob decodeAs: #Inner) who)" in
  let fields2 = "field: #blob type: #OpaqueData; field: #exp type: #Pkh;" in
  let mk2 blob sigs =
    spending_ctx (uC 0 [ blob; uB ben ]) ~sigs ~outs:[] ~range:full_range
  in
  let good = uC 0 [ uB ben ] in
  let arts =
    compile_source_probe
      (mk_src ("tx signatories includes: " ^ arg) fields2)
  in
  check_cases ~arts
    [ ("w4b includes arg faults on empty signatories",
       mk2 (uB short) [], false);
      ("w4b includes valid arg empty signatories", mk2 good [], true);
      ("w4b includes found signer", mk2 good [ ben ], false) ];
  let arts =
    compile_source_probe (mk_src ("tx signedBy: " ^ arg) fields2)
  in
  check_cases ~arts
    [ ("w4b signedBy arg faults on empty signatories",
       mk2 (uB short) [], false);
      ("w4b signedBy valid arg empty signatories", mk2 good [], true);
      ("w4b signedBy present signer", mk2 good [ ben ], false) ];
  (* Dictionary includesKey: over an empty datum map. *)
  let fields3 =
    "field: #blob type: #OpaqueData; field: #scores type: (MapSpec key: #Pkh value: #Integer);"
  in
  let arts =
    compile_source_probe
      (mk_src ("datum scores includesKey: " ^ arg) fields3)
  in
  let mk3 blob scores =
    spending_ctx (uC 0 [ blob; scores ]) ~sigs:[] ~outs:[]
      ~range:full_range
  in
  check_cases ~arts
    [ ("w4b includesKey arg faults on empty map",
       mk3 (uB short) (U.Map []), false);
      ("w4b includesKey valid arg empty map", mk3 good (U.Map []), true);
      ("w4b includesKey found key",
       mk3 good (U.Map [ (uB ben, uI 1) ]), false) ]

let () =
  run_test_tt_main
    ("adatalk_lower" >:::
     [ "compile all five" >:: test_compile_all;
       "vectors Eval_reference==pluc" >:: test_vectors;
       "shootout 32 vectors" >:: test_shootout;
       "detect:ifNone: non-crashing" >:: test_detect_ifnone;
       "select: order preservation" >:: test_select_order;
       "cascade assertions" >:: test_cascade_assertions;
       "structured ^ early return" >:: test_early_return;
       "div/quo/rem/mod semantics" >:: test_div_semantics;
       "fn_decl helper sharing" >:: test_fn_decl_helper;
       "deep ingress containers" >:: test_deep_ingress_containers;
       "deep ingress unread + ranges" >:: test_deep_ingress_unread;
       "source map v3" >:: test_source_map;
       "CLI smoke" >:: test_cli;
       "C1 signatories hijack" >:: test_c1_hijack;
       "C2 structured return lowering" >:: test_c2_lowering;
       "C6 flattenCollect/do order" >:: test_c6_order;
       "H1 sign pairs all ops" >:: test_h1_sign_pairs;
       "H3 wire alignment reproducers" >:: test_h3_wire;
       "H6 hashes + decodeAs" >:: test_h6_hash_decode;
       "H8 tuple selectors" >:: test_h8_tuples;
       "C3 DoS bombs complete" >:: test_c3_bombs;
       "H7/M6/L2 eval" >:: test_h7_eval_m6_l2;
       "CLI more (parse/eval/cost/map/neg-ir)" >:: test_cli_more;
       "N1 param shadowing" >:: test_n1_param_shadow;
       "N2 sound fusion + IR fold counts" >:: test_n2_fusion;
       "N4 posix wire coercions" >:: test_n4_wire;
       "N5 multi-purpose helpers" >:: test_n5_multipurpose;
       "N6 decodeAs single decode" >:: test_n6_decode_once;
       "R1 ivar isolation under shadowing" >:: test_r1_ivar_isolation;
       "R2 multi-purpose helper gating" >:: test_r2_multipurpose_helpers;
       "modern vs legacy flat identity" >:: test_modern_legacy_identity;
       "example flat sizes (no regression)" >:: test_example_flat_sizes;
       "W4B fold args evaluated once" >:: test_wave4b_fold_args_once ])
