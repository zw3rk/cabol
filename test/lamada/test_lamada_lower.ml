(** LamAda Wave 2 gates: all five reference contracts replay their
    vectors with [Eval_reference == pinned pluc], shootout vectors
    (vesting/escrow/minting from test/spada/shootout_vectors.json),
    deep-ingress rejection (unread fields + bps drain + lovelace
    range), SUB-PARAM-1 sidecar round-trip, negative div/rem/mod grid,
    hygiene-fused macro equivalence, range/list tail loops, and
    slice-bytes argument permutation. *)
open OUnit2
module D = Cabol_backend.Diagnostic
module U = Cabol_uplc.Uplc_ast
module Pluc = Cabol_backend.Pluc_process

let root =
  let rec up dir n =
    if n = 0 then Sys.getcwd ()
    else if Sys.file_exists (Filename.concat dir "dune-project") then dir
    else up (Filename.dirname dir) (n - 1)
  in
  up (Sys.getcwd ()) 8

let read_file path = In_channel.with_open_bin path In_channel.input_all

let example_path name =
  let p1 = Filename.concat root ("examples/lamada/" ^ name) in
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
let token_b = Bytes.of_string "TKN"
let script_h = Bytes.make 28 'H'
let txid_b = Bytes.make 32 'T'
let owner_b = Bytes.make 28 '\x0a'

let addr_pkh pkh = uC 0 [ uC 0 [ uB pkh ]; uC 1 [] ]
let addr_script h = uC 0 [ uC 1 [ uB h ]; uC 1 [] ]

let value lovelace assets =
  let ada = (uB Bytes.empty, U.Map [ (uB Bytes.empty, U.I (Z.of_int lovelace)) ]) in
  let assets_m =
    List.map (fun (pol, tok, q) -> (uB pol, U.Map [ (uB tok, U.I (Z.of_int q)) ])) assets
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
    Pluc.with_temp_files ~prefix:"lamada_" (fun input _output ->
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

let mint_sidecar_text =
  let hex =
    let buf = Buffer.create 64 in
    Buffer.add_string buf "581c";
    for _ = 1 to 28 do Buffer.add_string buf "0a" done;
    Buffer.contents buf
  in
  Printf.sprintf "{\"params\":[{\"name\":\"owner\",\"data\":\"%s\"}]}" hex

let compile_file ?params name =
  let path = example_path name in
  let source = read_file path in
  let params_sidecar =
    match params with
    | Some () -> Some (Filename.concat root "mint_sidecar.json", mint_sidecar_text)
    | None -> None
  in
  match
    Cabol_lamada.Lamada.compile_source ?params_sidecar ~path source
  with
  | Error ds ->
      assert_failure
        (Printf.sprintf "compile %s failed: %s" name
           (String.concat "; " (List.map D.to_string ds)))
  | Ok outcome -> (
      match outcome.Cabol_backend.Compile.artifacts with
      | Some a -> a
      | None -> assert_failure ("compile " ^ name ^ " produced no artifacts"))

let compile_src ?params ~path source =
  let params_sidecar =
    match params with
    | Some () -> Some (Filename.concat root "mint_sidecar.json", mint_sidecar_text)
    | None -> None
  in
  match
    Cabol_lamada.Lamada.compile_source ?params_sidecar ~path source
  with
  | Error ds ->
      assert_failure
        (String.concat "; " (List.map D.to_string ds))
  | Ok outcome -> (
      match outcome.Cabol_backend.Compile.artifacts with
      | Some a -> a
      | None -> assert_failure "no artifacts")

let eval_accepts arts data =
  Cabol_backend.Eval_reference.is_unit_success
    (Cabol_backend.Eval_reference.evaluate_validator_with_data arts data)

let check_case ~label arts program ~data ~accept =
  let ev = eval_accepts arts data in
  assert_bool (label ^ ": Eval_reference verdict") (ev = accept);
  let pl = pluc_accepts ~label program data in
  assert_bool
    (Printf.sprintf "%s: pluc verdict (Eval_reference=%b expected=%b)"
       label ev accept)
    (pl = accept)

let vesting_cases () =
  let ben = Bytes.make 28 'V' in
  let datum deadline = uC 0 [ uB ben; uI deadline ] in
  let mk ~deadline ~sigs ~lower =
    ctx ~inputs:[ own_input 0 [] ] ~outputs:[] ~sigs
      ~range:(interval (bound (finite lower) true) (bound posinf true))
      ~redeemer:(uC 0 []) ~si:(scriptinfo_spending (datum deadline)) ()
  in
  [
    ("accept-signed-after", mk ~deadline:1000 ~sigs:[ ben ] ~lower:1001, true);
    ("reject-deadline-equal", mk ~deadline:1000 ~sigs:[ ben ] ~lower:1000, false);
    ("reject-unsigned", mk ~deadline:1000 ~sigs:[] ~lower:1001, false);
    ("reject-wrong-signer", mk ~deadline:1000 ~sigs:[ seller_b ] ~lower:1001, false);
  ]

let escrow_cases () =
  let datum price = uC 0 [ uB buyer_b; uB seller_b; uI price ] in
  let mk ~redeemer ~sigs ~outs =
    ctx ~inputs:[ own_input 5 [] ] ~outputs:outs ~sigs ~range:full_range
      ~redeemer ~si:(scriptinfo_spending (datum 2_000_000)) ()
  in
  let pay pkh amt = txout (addr_pkh pkh) amt [] None in
  [
    ("release-accept",
     mk ~redeemer:(uC 0 []) ~sigs:[ buyer_b ] ~outs:[ pay seller_b 2_000_000 ], true);
    ("release-underpaid",
     mk ~redeemer:(uC 0 []) ~sigs:[ buyer_b ] ~outs:[ pay seller_b 1_000_000 ], false);
    ("release-unsigned",
     mk ~redeemer:(uC 0 []) ~sigs:[ seller_b ] ~outs:[ pay seller_b 2_000_000 ], false);
    ("refund-accept",
     mk ~redeemer:(uC 1 []) ~sigs:[ seller_b ] ~outs:[ pay buyer_b 2_000_000 ], true);
    ("refund-unsigned",
     mk ~redeemer:(uC 1 []) ~sigs:[ buyer_b ] ~outs:[ pay buyer_b 2_000_000 ], false);
  ]

let mint_cases () =
  let mintmap pol tok q = U.Map [ (uB pol, U.Map [ (uB tok, uI q) ]) ] in
  let mk ~sigs ~mint =
    ctx ~inputs:[ own_input 0 [] ] ~outputs:[] ~sigs ~range:full_range
      ~redeemer:(uC 0 []) ~si:scriptinfo_minting ~mint ()
  in
  [
    ("mint-accept", mk ~sigs:[ owner_b ] ~mint:(mintmap policy_b token_b 1), true);
    ("mint-unsigned", mk ~sigs:[] ~mint:(mintmap policy_b token_b 1), false);
    ("mint-wrong-qty", mk ~sigs:[ owner_b ] ~mint:(mintmap policy_b token_b 2), false);
    ("mint-wrong-policy", mk ~sigs:[ owner_b ] ~mint:(mintmap seller_b token_b 1), false);
    ("mint-no-token", mk ~sigs:[ owner_b ] ~mint:(U.Map []), false);
    ("mint-wrong-token",
     mk ~sigs:[ owner_b ] ~mint:(mintmap policy_b (Bytes.of_string "XXX") 1), false);
  ]

let treasury_cases () =
  let fee_t = Bytes.make 28 'F' in
  let datum pot = uC 0 [ uI pot; uB fee_t; uB seller_b ] in
  let mk ~redeemer ~sigs ~outs ~range =
    ctx ~inputs:[ own_input 0 [] ] ~outputs:outs ~sigs ~range
      ~redeemer ~si:(scriptinfo_spending (datum 1_000_000)) ()
  in
  let pay pkh amt = txout (addr_pkh pkh) amt [] None in
  let after t = interval (bound (finite t) true) (bound posinf true) in
  [
    ("release-accept",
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
    ("refund-no-seller-sig",
     mk ~redeemer:(uC 1 [ uI 5000 ]) ~sigs:[ fee_t ] ~outs:[]
       ~range:(after 5001), false);
    ("refund-too-early",
     mk ~redeemer:(uC 1 [ uI 5000 ]) ~sigs:[ fee_t; seller_b ] ~outs:[]
       ~range:(after 5000), false);
    ("release-fee-out-of-range",
     mk ~redeemer:(uC 0 [ uI 10001 ]) ~sigs:[ seller_b ]
       ~outs:[ pay seller_b 0 ] ~range:full_range, false);
    ("release-fee-negative",
     mk ~redeemer:(uC 0 [ uI (-1) ]) ~sigs:[ seller_b ]
       ~outs:[ pay seller_b 0 ] ~range:full_range, false);
  ]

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
  [
    ("settle-accept",
     mk ~redeemer:(uC 2 [ uB winner; uI 2_700_000; uI 300_000 ])
       ~sigs:[ winner ] ~outs:[ pay winner 2_700_000 ] ~state:2, true);
    ("settle-bad-sum",
     mk ~redeemer:(uC 2 [ uB winner; uI 2_700_000; uI 100_000 ])
       ~sigs:[ winner ] ~outs:[ pay winner 2_700_000 ] ~state:2, false);
    ("settle-unsigned",
     mk ~redeemer:(uC 2 [ uB winner; uI 2_700_000; uI 300_000 ])
       ~sigs:[ p1 ] ~outs:[ pay winner 2_700_000 ] ~state:2, false);
    ("settle-underpaid",
     mk ~redeemer:(uC 2 [ uB winner; uI 2_700_000; uI 300_000 ])
       ~sigs:[ winner ] ~outs:[ pay winner 1_000_000 ] ~state:2, false);
    ("abort-player1",
     mk ~redeemer:(uC 3 []) ~sigs:[ p1 ] ~outs:[] ~state:2, true);
    ("abort-player2",
     mk ~redeemer:(uC 3 []) ~sigs:[ p2 ] ~outs:[] ~state:2, true);
    ("abort-unsigned",
     mk ~redeemer:(uC 3 []) ~sigs:[ winner ] ~outs:[] ~state:2, false);
    ("not-active",
     mk ~redeemer:(uC 3 []) ~sigs:[ p1 ] ~outs:[] ~state:0, false);
    ("start-match-rejected",
     mk ~redeemer:(uC 0 [ uB (Bytes.make 9 'w') ]) ~sigs:[ p1 ] ~outs:[] ~state:2, false);
  ]

let run_cases name arts cases =
  List.iter
    (fun (label, data, accept) ->
      check_case ~label:(name ^ " " ^ label) arts arts.Cabol_backend.Backend_artifacts.uplc_text
        ~data ~accept)
    cases

let test_defmacro_parity _ =
  (* defmacro_escrow.lama has vesting's datum shape and semantics, but
     its body is produced by defmacro + quasiquote/unquote-splicing +
     gensym; Eval_reference must agree with pinned pluc per case. *)
  let arts = compile_file "defmacro_escrow.lama" in
  run_cases "defmacro-escrow" arts (vesting_cases ())

let test_compile_all _ =
  ignore (compile_file "defmacro_escrow.lama");
  ignore (compile_file "vesting.lama");
  ignore (compile_file "escrow.lama");
  ignore (compile_file ~params:() "mint_policy.lama");
  ignore (compile_file "treasury_split.lama");
  ignore (compile_file "payout_invariants.lama")

let test_vectors _ =
  let vesting = compile_file "vesting.lama" in
  run_cases "vesting" vesting (vesting_cases ());
  let escrow = compile_file "escrow.lama" in
  run_cases "escrow" escrow (escrow_cases ());
  let mint = compile_file ~params:() "mint_policy.lama" in
  run_cases "mint" mint (mint_cases ());
  let treasury = compile_file "treasury_split.lama" in
  run_cases "treasury" treasury (treasury_cases ());
  let payout = compile_file "payout_invariants.lama" in
  run_cases "payout" payout (payout_cases ())

let test_deep_ingress _ =
  (* unread short hash in Fee_Target (never read on Release) must reject *)
  let fee_t_short = Bytes.make 10 'F' in
  let datum = uC 0 [ uI 1_000_000; uB fee_t_short; uB seller_b ] in
  let pay = txout (addr_pkh seller_b) 950_000 [] None in
  let data =
    ctx ~inputs:[ own_input 0 [] ] ~outputs:[ pay ] ~sigs:[ seller_b ]
      ~range:full_range ~redeemer:(uC 0 [ uI 500 ])
      ~si:(scriptinfo_spending datum) ()
  in
  let arts = compile_file "treasury_split.lama" in
  check_case ~label:"deep-ingress unread short hash" arts arts.Cabol_backend.Backend_artifacts.uplc_text
    ~data ~accept:false;
  (* negative lovelace pot (ingress range) must reject even on Release *)
  let fee_t = Bytes.make 28 'F' in
  let datum2 = uC 0 [ uI (-5); uB fee_t; uB seller_b ] in
  let data2 =
    ctx ~inputs:[ own_input 0 [] ] ~outputs:[ pay ] ~sigs:[ seller_b ]
      ~range:full_range ~redeemer:(uC 0 [ uI 500 ])
      ~si:(scriptinfo_spending datum2) ()
  in
  check_case ~label:"deep-ingress negative pot" arts arts.Cabol_backend.Backend_artifacts.uplc_text
    ~data:data2 ~accept:false

let test_params_sidecar _ =
  let applied = compile_file ~params:() "mint_policy.lama" in
  (match applied.Cabol_backend.Backend_artifacts.script_params_info with
  | Some info ->
      assert_equal Cabol_backend.Backend_artifacts.Params_applied info.Cabol_backend.Backend_artifacts.params_mode;
      assert_equal [ "owner" ] info.Cabol_backend.Backend_artifacts.params_names
  | None -> assert_failure "expected script_params_info after sidecar apply");
  let audit = compile_file "mint_policy.lama" in
  (match audit.Cabol_backend.Backend_artifacts.script_params_info with
  | Some info ->
      assert_equal Cabol_backend.Backend_artifacts.Params_audit info.Cabol_backend.Backend_artifacts.params_mode
  | None -> assert_failure "expected script_params_info for curried audit form");
  (* wrong sidecar value length is a hard BE-PARAM-TYPE error *)
  let bad =
    "{\"params\":[{\"name\":\"owner\",\"data\":\"4a00000000000000000000\"}]}"
  in
  (match
     Cabol_lamada.Lamada.compile_source
       ~params_sidecar:(Filename.concat root "bad.json", bad)
       ~path:(example_path "mint_policy.lama")
       (read_file (example_path "mint_policy.lama"))
   with
  | Error ds ->
      assert_bool "BE-PARAM-TYPE on short owner"
        (List.exists (fun d -> d.Cabol_backend.Diagnostic.code = "BE-PARAM-TYPE") ds)
  | Ok _ -> assert_failure "short sidecar owner must refuse")

let test_negative_div _ =
  let src =
    {| (module negdiv
         (define-validator negdiv spending ((datum data) (redeemer int))
           (and (= (floor-quotient redeemer 2) -4)
                (= (remainder redeemer 2) -1)
                (= (modulo redeemer 2) 1)
                (= (quotient redeemer 2) -3)))) |}
  in
  let arts = compile_src ~path:"neg.lama" src in
  let mk r =
    ctx ~inputs:[ own_input 0 [] ] ~outputs:[] ~sigs:[] ~range:full_range
      ~redeemer:(uI r) ~si:(scriptinfo_spending (uC 0 [])) ()
  in
  check_case ~label:"negdiv -7 accept" arts arts.Cabol_backend.Backend_artifacts.uplc_text
    ~data:(mk (-7)) ~accept:true;
  check_case ~label:"negdiv 7 reject" arts arts.Cabol_backend.Backend_artifacts.uplc_text
    ~data:(mk 7) ~accept:false;
  check_case ~label:"negdiv -6 reject" arts arts.Cabol_backend.Backend_artifacts.uplc_text
    ~data:(mk (-6)) ~accept:false

let test_loops_and_slice _ =
  let src =
    {| (module loops
         (define-record d0 0 (blob bytes))
         (define-validator loops spending ((datum d0) (redeemer data))
           (and (= (letrec ((loop (lambda (i acc)
                       (if (<= i 4) (loop (+ i 1) (+ acc i)) acc))))
                     (loop 0 0))
                   10)
                (bytes=? (slice-bytes (d0-blob datum) 1 2) 0x4243)
                (= (fold-range (lambda (i acc) (+ acc 1)) 0 0 3) 3)))) |}
  in
  let arts = compile_src ~path:"loops.lama" src in
  let mk blob =
    ctx ~inputs:[ own_input 0 [] ] ~outputs:[] ~sigs:[] ~range:full_range
      ~redeemer:(uC 0 []) ~si:(scriptinfo_spending (uC 0 [ uB blob ])) ()
  in
  check_case ~label:"loops+slice accept" arts arts.Cabol_backend.Backend_artifacts.uplc_text
    ~data:(mk (Bytes.of_string "ABCD")) ~accept:true;
  check_case ~label:"slice wrong bytes reject" arts arts.Cabol_backend.Backend_artifacts.uplc_text
    ~data:(mk (Bytes.of_string "AXYD")) ~accept:false

let test_hygiene_semantic _ =
  (* definition-site helper must win over the shadowing local let *)
  let src =
    {| (module hyg
         (define (helper x) (+ x 1))
         (define-syntax-rule (m y) (helper y))
         (define-validator hyg spending ((datum data) (redeemer data))
           (let ((helper (lambda ((z int)) 999))) (= (m 10) 11)))) |}
  in
  let arts = compile_src ~path:"hyg.lama" src in
  let data =
    ctx ~inputs:[ own_input 0 [] ] ~outputs:[] ~sigs:[] ~range:full_range
      ~redeemer:(uC 0 []) ~si:(scriptinfo_spending (uC 0 [])) ()
  in
  check_case ~label:"hygiene definition-site" arts arts.Cabol_backend.Backend_artifacts.uplc_text
    ~data ~accept:true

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
  if not (Sys.file_exists json_path) then
    assert_failure "shootout_vectors.json not found"
  else begin
    let json = Yojson.Safe.from_file json_path in
    let module J = Yojson.Safe.Util in
    let vesting = compile_file "vesting.lama" in
    let escrow = compile_file "escrow.lama" in
    let mint = compile_file ~params:() "mint_policy.lama" in
    List.iter
      (fun (key, arts) ->
        let vectors = J.member key json |> J.to_list in
        List.iter
          (fun v ->
            let vname = J.member "name" v |> J.to_string in
            let accept = J.member "accept" v |> J.to_bool in
            let data = data_of_json (J.member "context" v) in
            check_case ~label:("shootout " ^ key ^ " " ^ vname) arts
              arts.Cabol_backend.Backend_artifacts.uplc_text ~data ~accept)
          vectors)
      [ ("vesting", vesting); ("escrow", escrow); ("minting", mint) ]
  end

let guard_wrap ty_s =
  "(module gw (define-record d0 0 (v " ^ ty_s ^ ")) (define-validator gw spending ((datum d0) (redeemer data)) #t))"

let test_crit4_guards _ =
  (* (option basis-points): Some 10001 rejected, Some 500 accepted *)
  let arts = compile_src ~path:"gw.lama" (guard_wrap "(option basis-points)") in
  let mk v = ctx ~inputs:[ own_input 0 [] ] ~outputs:[] ~sigs:[] ~range:full_range ~redeemer:(uC 0 []) ~si:(scriptinfo_spending (uC 0 [ uC 0 [ uI v ] ])) () in
  check_case ~label:"option bps 10001 reject" arts arts.Cabol_backend.Backend_artifacts.uplc_text ~data:(mk 10001) ~accept:false;
  check_case ~label:"option bps 500 accept" arts arts.Cabol_backend.Backend_artifacts.uplc_text ~data:(mk 500) ~accept:true;
  (* (list lovelace): [-1] rejected *)
  let arts2 = compile_src ~path:"gw.lama" (guard_wrap "(list lovelace)") in
  let mk2 xs = ctx ~inputs:[ own_input 0 [] ] ~outputs:[] ~sigs:[] ~range:full_range ~redeemer:(uC 0 []) ~si:(scriptinfo_spending (uC 0 [ uL xs ])) () in
  check_case ~label:"list lovelace -1 reject" arts2 arts2.Cabol_backend.Backend_artifacts.uplc_text ~data:(mk2 [ uI (-1) ]) ~accept:false;
  check_case ~label:"list lovelace 5 accept" arts2 arts2.Cabol_backend.Backend_artifacts.uplc_text ~data:(mk2 [ uI 5 ]) ~accept:true;
  (* (list pkh): wrong byte length rejected *)
  let arts3 = compile_src ~path:"gw.lama" (guard_wrap "(list pkh)") in
  let mk3 xs = ctx ~inputs:[ own_input 0 [] ] ~outputs:[] ~sigs:[] ~range:full_range ~redeemer:(uC 0 []) ~si:(scriptinfo_spending (uC 0 [ uL xs ])) () in
  check_case ~label:"list pkh short reject" arts3 arts3.Cabol_backend.Backend_artifacts.uplc_text ~data:(mk3 [ uB (Bytes.of_string "abc") ]) ~accept:false;
  check_case ~label:"list pkh 28 accept" arts3 arts3.Cabol_backend.Backend_artifacts.uplc_text ~data:(mk3 [ uB seller_b ]) ~accept:true;
  (* (map pkh lovelace): negative value / bad key length rejected *)
  let arts4 = compile_src ~path:"gw.lama" (guard_wrap "(map pkh lovelace)") in
  let mk4 m = ctx ~inputs:[ own_input 0 [] ] ~outputs:[] ~sigs:[] ~range:full_range ~redeemer:(uC 0 []) ~si:(scriptinfo_spending (uC 0 [ m ])) () in
  check_case ~label:"map neg lovelace reject" arts4 arts4.Cabol_backend.Backend_artifacts.uplc_text ~data:(mk4 (uM [ (uB seller_b, uI (-1)) ])) ~accept:false;
  check_case ~label:"map bad pkh reject" arts4 arts4.Cabol_backend.Backend_artifacts.uplc_text ~data:(mk4 (uM [ (uB (Bytes.of_string "x"), uI 5) ])) ~accept:false;
  check_case ~label:"map good accept" arts4 arts4.Cabol_backend.Backend_artifacts.uplc_text ~data:(mk4 (uM [ (uB seller_b, uI 5) ])) ~accept:true

let test_crit5_floor_combos _ =
  let src = {| (module fq (define-validator fq spending ((datum data) (redeemer int))
    (and (= (floor-quotient -7 2) -4) (= (floor-quotient 7 -2) -4)
         (= (floor-quotient -7 -2) 3) (= (floor-quotient 7 2) 3)
         (= (floor-quotient -6 2) -3) (= (floor-quotient 6 -2) -3)))) |} in
  let arts = compile_src ~path:"fq.lama" src in
  let data = ctx ~inputs:[ own_input 0 [] ] ~outputs:[] ~sigs:[] ~range:full_range ~redeemer:(uI 0) ~si:(scriptinfo_spending (uC 0 [])) () in
  check_case ~label:"floor combos accept" arts arts.Cabol_backend.Backend_artifacts.uplc_text ~data ~accept:true;
  (* division by zero rejects *)
  let src0 = {| (module fq0 (define-validator fq0 spending ((datum data) (redeemer int)) (= (floor-quotient redeemer 0) 0))) |} in
  let arts0 = compile_src ~path:"fq0.lama" src0 in
  let data0 = ctx ~inputs:[ own_input 0 [] ] ~outputs:[] ~sigs:[] ~range:full_range ~redeemer:(uI 5) ~si:(scriptinfo_spending (uC 0 [])) () in
  check_case ~label:"floor div0 reject" arts0 arts0.Cabol_backend.Backend_artifacts.uplc_text ~data:data0 ~accept:false;
  (* blake2b-224 name lowers to Blake2b_224 builtin in UPLC text *)
  let srcb = {| (module hb (define-validator hb spending ((datum data) (redeemer bytes)) (= (bytes-length (blake2b-224 redeemer)) 28))) |} in
  let artsb = compile_src ~path:"hb.lama" srcb in
  assert_bool "blake2b_224 in uplc text" (includes artsb.Cabol_backend.Backend_artifacts.uplc_text "blake2b_224")

let test_high1_semantics _ =
  (* lexical shadowing: local signed-by? lambda wins consistently *)
  let hex28 = Bytes.make 28 'a' in
  ignore hex28;
  let src = {| (module sh (define-validator sh spending ((datum data) (redeemer data))
    (let ((signed-by? (lambda ((x pkh)) #t))) (signed-by? (ann 0xaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa pkh))))) |} in
  let arts = compile_src ~path:"sh.lama" src in
  let data = ctx ~inputs:[ own_input 0 [] ] ~outputs:[] ~sigs:[] ~range:full_range ~redeemer:(uC 0 []) ~si:(scriptinfo_spending (uC 0 [])) () in
  check_case ~label:"lexical shadow signed-by? accept unsigned" arts arts.Cabol_backend.Backend_artifacts.uplc_text ~data ~accept:true;
  (* value definition *)
  let srcv = {| (module vd (define answer 42) (define-validator vd spending ((datum data) (redeemer data)) (= answer 42))) |} in
  let artsv = compile_src ~path:"vd.lama" srcv in
  check_case ~label:"value def 42" artsv artsv.Cabol_backend.Backend_artifacts.uplc_text ~data ~accept:true;
  (* helper param shadows top-level value def *)
  let srcp = {| (module hp (define helper 999) (define (f (helper int)) (= helper 5)) (define-validator hp spending ((datum data) (redeemer data)) (f 5))) |} in
  let artsp = compile_src ~path:"hp.lama" srcp in
  check_case ~label:"param shadows top helper" artsp artsp.Cabol_backend.Backend_artifacts.uplc_text ~data ~accept:true

let test_med3_parenthesised _ =
  let src = {| (module mp (define-validator mp spending ((datum data) (redeemer data)) (any? (lambda (s) #t) (tx/signatories)))) |} in
  let arts = compile_src ~path:"mp.lama" src in
  let data = ctx ~inputs:[ own_input 0 [] ] ~outputs:[] ~sigs:[ seller_b ] ~range:full_range ~redeemer:(uC 0 []) ~si:(scriptinfo_spending (uC 0 [])) () in
  check_case ~label:"any? (tx/signatories) fast path" arts arts.Cabol_backend.Backend_artifacts.uplc_text ~data ~accept:true

let simple_ctx ?(outs = []) ?(sigs = []) () =
  ctx ~inputs:[ own_input 0 [] ] ~outputs:outs ~sigs ~range:full_range
    ~redeemer:(uC 0 []) ~si:(scriptinfo_spending (uC 0 [])) ()

let test_r2_surgical _ =
  (* NEW-CRIT-1: all-literal arithmetic evaluates *)
  let arts =
    compile_src ~path:"r2a.lama"
      {| (module r2a (define-validator r2a spending ((datum data) (redeemer data))
           (and (= (+ 1 2) 3) (= (- 10 3) 7) (= (* 2 5) 10)))) |}
  in
  check_case ~label:"all-literal arith accept" arts arts.Cabol_backend.Backend_artifacts.uplc_text
    ~data:(simple_ctx ()) ~accept:true;
  let arts_bad =
    compile_src ~path:"r2a2.lama"
      {| (module r2a2 (define-validator r2a2 spending ((datum data) (redeemer data)) (= (+ 1 2) 4))) |}
  in
  check_case ~label:"all-literal arith reject" arts_bad arts_bad.Cabol_backend.Backend_artifacts.uplc_text
    ~data:(simple_ctx ()) ~accept:false;
  (* NEW-CRIT-2: let* inside macro template *)
  let arts2 =
    compile_src ~path:"r2b.lama"
      {| (module r2b (define-syntax-rule (seq y) (let* ((a y) (b (+ a 1))) b))
           (define-validator r2b spending ((datum data) (redeemer data)) (= (seq 7) 8))) |}
  in
  check_case ~label:"macro let* accept" arts2 arts2.Cabol_backend.Backend_artifacts.uplc_text
    ~data:(simple_ctx ()) ~accept:true;
  let arts2_bad =
    compile_src ~path:"r2b2.lama"
      {| (module r2b2 (define-syntax-rule (seq y) (let* ((a y) (b (+ a 1))) b))
           (define-validator r2b2 spending ((datum data) (redeemer data)) (= (seq 7) 9))) |}
  in
  check_case ~label:"macro let* reject" arts2_bad arts2_bad.Cabol_backend.Backend_artifacts.uplc_text
    ~data:(simple_ctx ()) ~accept:false;
  (* NEW-CRIT-3: parenthesized tx/* atoms *)
  let arts3 =
    compile_src ~path:"r2c.lama"
      {| (module r2c (define-validator r2c spending ((datum data) (redeemer data))
           (and (>= (tx/fee) 0) (= (length (tx/signatories)) 0)
                (match-list (tx/signatories) ((nil) #t) ((cons h t) #t))))) |}
  in
  check_case ~label:"(tx/fee)+(tx/signatories) empty accept" arts3 arts3.Cabol_backend.Backend_artifacts.uplc_text
    ~data:(simple_ctx ()) ~accept:true;
  check_case ~label:"(tx/signatories) nonempty reject" arts3 arts3.Cabol_backend.Backend_artifacts.uplc_text
    ~data:(simple_ctx ~sigs:[ seller_b ] ()) ~accept:false;
  let arts3b =
    compile_src ~path:"r2c2.lama"
      {| (module r2c2 (define-validator r2c2 spending ((datum data) (redeemer data))
           (let ((o (first (tx/outputs)))) (signed-by? (tx-out-payment-pkh o))))) |}
  in
  let pay_seller = txout (addr_pkh seller_b) 1_000_000 [] None in
  check_case ~label:"first output payer signed accept" arts3b arts3b.Cabol_backend.Backend_artifacts.uplc_text
    ~data:(simple_ctx ~outs:[ pay_seller ] ~sigs:[ seller_b ] ()) ~accept:true;
  check_case ~label:"first output payer unsigned reject" arts3b arts3b.Cabol_backend.Backend_artifacts.uplc_text
    ~data:(simple_ctx ~outs:[ pay_seller ] ()) ~accept:false;
  (* NEW-CRIT-4: chained value defs (validator, helper fn, macro DefRef) *)
  let arts4 =
    compile_src ~path:"r2d.lama"
      {| (module r2d (define a 10) (define b (+ a 1))
           (define (getb) b)
           (define-syntax-rule (get-b2) b)
           (define-validator r2d spending ((datum data) (redeemer data))
             (and (= b 11) (= (getb) 11) (= (get-b2) 11)))) |}
  in
  check_case ~label:"chained value defs accept" arts4 arts4.Cabol_backend.Backend_artifacts.uplc_text
    ~data:(simple_ctx ()) ~accept:true;
  let arts4_bad =
    compile_src ~path:"r2d2.lama"
      {| (module r2d2 (define a 10) (define b (+ a 1))
           (define-validator r2d2 spending ((datum data) (redeemer data)) (= b 12))) |}
  in
  check_case ~label:"chained value defs reject wrong" arts4_bad arts4_bad.Cabol_backend.Backend_artifacts.uplc_text
    ~data:(simple_ctx ()) ~accept:false;
  let arts4_rev =
    compile_src ~path:"r2d3.lama"
      {| (module r2d3 (define b (+ a 1)) (define a 10)
           (define-validator r2d3 spending ((datum data) (redeemer data)) (= b 11))) |}
  in
  check_case ~label:"chained value defs reversed accept" arts4_rev arts4_rev.Cabol_backend.Backend_artifacts.uplc_text
    ~data:(simple_ctx ()) ~accept:true;
  (* NEW-MED-1: (define-syntax-rule (m m) ...) *)
  let arts5 =
    compile_src ~path:"r2e.lama"
      {| (module r2e (define-syntax-rule (m m) (+ m 1))
           (define-validator r2e spending ((datum data) (redeemer data)) (= (m 5) 6))) |}
  in
  check_case ~label:"(m m) macro accept" arts5 arts5.Cabol_backend.Backend_artifacts.uplc_text
    ~data:(simple_ctx ()) ~accept:true;
  (* NEW-HIGH-2: tx/votes binds at the wire type *)
  let arts6 =
    compile_src ~path:"r2f.lama"
      {| (module r2f (define-validator r2f spending ((datum data) (redeemer data))
           (let ((v tx/votes)) #t))) |}
  in
  check_case ~label:"tx/votes let accept" arts6 arts6.Cabol_backend.Backend_artifacts.uplc_text
    ~data:(simple_ctx ()) ~accept:true;
  (* NEW-LOW-3: no unused 0-arg fn_decl for value defs *)
  (match Cabol_lamada.Lamada.program_of_source ~path:"r2f.lama"
      {| (module r2f (define a 10) (define b (+ a 1))
           (define-validator r2f spending ((datum data) (redeemer data)) (= b 11))) |} with
  | Ok prog ->
      assert_bool "no fn_decl for value defs a/b"
        (not (List.exists (fun f -> f.Cabol_backend.Cardano_ir.fn_name = "la_a" || f.Cabol_backend.Cardano_ir.fn_name = "la_b") prog.Cabol_backend.Cardano_ir.fns))
  | Error ds ->
      assert_failure (String.concat "; " (List.map D.to_string ds)))

let test_r3_surgical _ =
  (* R3-CRIT-1a: macro expanding to a ledger atom inside a value def
     must not hang; b is tx/fee, so (>= b 0) holds. *)
  let arts =
    compile_src ~path:"r3a.lama"
      {| (module r3a (define-syntax-rule (fee) tx/fee) (define b (fee))
           (define-validator r3a spending ((datum data) (redeemer data)) (>= b 0))) |}
  in
  check_case ~label:"macro tx/fee value def accept" arts arts.Cabol_backend.Backend_artifacts.uplc_text
    ~data:(simple_ctx ()) ~accept:true;
  (* R3-CRIT-1b: macro-introduced SDefRef of a top-level value def
     shadowed by a local binder resolves definition-site (10 + 99). *)
  let arts2 =
    compile_src ~path:"r3b.lama"
      {| (module r3b (define a 10) (define-syntax-rule (use-a) a)
           (define b (let ((a 99)) (+ a (use-a))))
           (define-validator r3b spending ((datum data) (redeemer data)) (= b 109))) |}
  in
  check_case ~label:"macro SDefRef shadowed a=109 accept" arts2 arts2.Cabol_backend.Backend_artifacts.uplc_text
    ~data:(simple_ctx ()) ~accept:true;
  let arts2_bad =
    compile_src ~path:"r3b2.lama"
      {| (module r3b2 (define a 10) (define-syntax-rule (use-a) a)
           (define b (let ((a 99)) (+ a (use-a))))
           (define-validator r3b2 spending ((datum data) (redeemer data)) (= b 198))) |}
  in
  check_case ~label:"macro SDefRef shadowed a=198 reject" arts2_bad arts2_bad.Cabol_backend.Backend_artifacts.uplc_text
    ~data:(simple_ctx ()) ~accept:false;
  (* R3-CRIT-2a: user's signed-by? called from a value def wins over
     the builtin even with no signatories. *)
  let hex0_28 = "0x" ^ String.make 56 '0' in
  let src3 =
    "(module r3c (define (signed-by? (p pkh)) #t) (define a (signed-by? "
    ^ hex0_28
    ^ ")) (define-validator r3c spending ((datum data) (redeemer data)) a))"
  in
  let arts3 = compile_src ~path:"r3c.lama" src3 in
  check_case ~label:"user signed-by? from value def accept unsigned" arts3 arts3.Cabol_backend.Backend_artifacts.uplc_text
    ~data:(simple_ctx ()) ~accept:true;
  (* R3-CRIT-2b: user's length called from a value def wins over the
     builtin list-length (pre-fix: CIR-E-TYPE crash). *)
  let arts4 =
    compile_src ~path:"r3d.lama"
      {| (module r3d (define (length (x int)) (+ x 1)) (define a (length 10))
           (define-validator r3d spending ((datum data) (redeemer data)) (= a 11))) |}
  in
  check_case ~label:"user length from value def accept" arts4 arts4.Cabol_backend.Backend_artifacts.uplc_text
    ~data:(simple_ctx ()) ~accept:true;
  (* unify self-TVar: (= x x) inside a helper must not be a bogus
     recursive-type error, and must evaluate. *)
  let arts5 =
    compile_src ~path:"r3e.lama"
      {| (module r3e (define (g x) (if (= x x) (+ x 1) 0))
           (define-validator r3e spending ((datum data) (redeemer data)) (= (g 41) 42))) |}
  in
  check_case ~label:"self-eq helper accept" arts5 arts5.Cabol_backend.Backend_artifacts.uplc_text
    ~data:(simple_ctx ()) ~accept:true

let () =
  run_test_tt_main
    ("lamada_lower" >:::
     [
       "compile all five" >:: test_compile_all;
       "defmacro Eval_reference==pluc" >:: test_defmacro_parity;
       "vectors Eval_reference==pluc" >:: test_vectors;
       "deep ingress unread+range" >:: test_deep_ingress;
       "params sidecar round-trip" >:: test_params_sidecar;
       "negative div/rem/mod" >:: test_negative_div;
       "tail loops + slice-bytes" >:: test_loops_and_slice;
       "hygiene semantic" >:: test_hygiene_semantic;
       "shootout vectors" >:: test_shootout;
       "CRIT-4 container ingress guards" >:: test_crit4_guards;
       "CRIT-5 floor combos + blake2b-224" >:: test_crit5_floor_combos;
       "HIGH-1 shadowing semantics" >:: test_high1_semantics;
       "MED-3 parenthesised collections" >:: test_med3_parenthesised;
       "round-2 surgical eval==pluc" >:: test_r2_surgical;
       "round-3 surgical eval==pluc" >:: test_r3_surgical;
     ])
