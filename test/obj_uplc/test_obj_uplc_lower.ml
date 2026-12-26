(** Obj-uplC Wave A lowering gates: [Eval_reference == pluc] across
    the shared shootout vectors (vesting 9 + escrow 13 + minting 10 +
    auction 30 from [test/spada/shootout_vectors.json], treasury 6
    hand cases), Hydra payout, deep-ingress guards in checked mode
    (and their absence in --unchecked mode), helper [fn_decl]
    emission, source maps, and CLI smoke. *)
open OUnit2
module D = Cabol_backend.Diagnostic
module U = Cabol_uplc.Uplc_ast
module Pluc = Cabol_backend.Pluc_process
module O = Cabol_obj_uplc.Obj_uplc
module CP = Cabol_common.Check_policy

let root =
  let rec up dir n =
    if n = 0 then Sys.getcwd ()
    else if Sys.file_exists (Filename.concat dir "dune-project") then dir
    else up (Filename.dirname dir) (n - 1)
  in
  up (Sys.getcwd ()) 8

let read_file path = In_channel.with_open_bin path In_channel.input_all

let example_path name =
  let p1 = Filename.concat root ("examples/obj_uplc/" ^ name) in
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
    List.map
      (fun (pol, tok, q) -> (uB pol, U.Map [ (uB tok, uI q) ]))
      assets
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
    [
      uL inputs; uL []; uL outputs; uI 1; mint; uL []; uM []; range;
      uL (List.map (fun s -> uB s) sigs); uM []; uM []; uB txid_b;
      uM []; uL []; nothing; nothing;
    ]

let spent_ref = uC 0 [ uB txid_b; uI 0 ]
let scriptinfo_spending datum = uC 1 [ spent_ref; just datum ]
let _scriptinfo_minting = uC 0 [ uB policy_b ]

let ctx ~inputs ~outputs ~range ~sigs ~redeemer ~si ?(mint = U.Map []) () =
  uC 0 [ txinfo ~mint ~inputs ~outputs ~range ~sigs (); redeemer; si ]

let own_input lov assets =
  txin 0 (txout (addr_script script_h) lov assets None)

let full_range = interval (bound neginf true) (bound posinf true)
let pay pkh amt = txout (addr_pkh pkh) amt [] None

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
    Pluc.with_temp_files ~prefix:"objuplc_" (fun input _output ->
        match Pluc.try_write_text input program with
        | Error message -> Error message
        | Ok () -> (
            let argv =
              Array.of_list ([ "pluc" ] @ arg_flags @ [ input ])
            in
            match
              Pluc.run_contained ~program:"pluc" ~argv
                ~environment:(Unix.environment ()) ~cwd:(Sys.getcwd ())
                ~stdin:Pluc.Dev_null_stdin ~wall_seconds:30.0
                ~term_grace_seconds:0.25 ~kill_grace_seconds:0.5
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

let compile_src ?params_sidecar ?cabol_checks ?level ~path source =
  match
    O.compile_source ?requested_optimization:level ?params_sidecar
      ?cabol_checks ~path source
  with
  | Error ds ->
      assert_failure
        (Printf.sprintf "compile %s failed: %s" path
           (String.concat "; " (List.map D.to_string ds)))
  | Ok outcome -> (
      match outcome.Cabol_backend.Compile.artifacts with
      | Some a -> a
      | None -> assert_failure ("compile " ^ path ^ " produced no artifacts"))

let compile_file ?params_sidecar ?cabol_checks name =
  let path = example_path name in
  compile_src ?params_sidecar ?cabol_checks ~path (read_file path)

let mint_sidecar_text () =
  let owner_hex =
    let b = Buffer.create 64 in
    Buffer.add_string b "581c";
    for _ = 1 to 28 do
      Buffer.add_string b "0a"
    done;
    Buffer.contents b
  in
  Printf.sprintf {|{"params":[{"name":"owner","data":"%s"}]}|} owner_hex

let unchecked_checks () =
  let cli =
    List.fold_left
      (fun cli name ->
         match CP.add_unchecked cli name with
         | Ok cli -> cli
         | Error msg -> failwith msg)
      CP.empty_cli
      (List.map CP.name CP.all)
  in
  CP.merge ~cli ~source:[]

(* ---------- shootout JSON vectors ---------- *)
let bytes_of_hex s =
  let n = String.length s / 2 in
  let b = Bytes.create n in
  let v c =
    match c with
    | '0' .. '9' -> Char.code c - Char.code '0'
    | 'a' .. 'f' -> 10 + Char.code c - Char.code 'a'
    | 'A' .. 'F' -> 10 + Char.code c - Char.code 'A'
    | _ -> 0
  in
  for i = 0 to n - 1 do
    Bytes.set b i (Char.chr ((v s.[2 * i] * 16) + v s.[2 * i + 1]))
  done;
  b

let rec data_of_json (j : Yojson.Safe.t) : U.data =
  let open Yojson.Safe.Util in
  let obj = j |> to_assoc in
  let get k = List.assoc k obj in
  if List.mem_assoc "constr" obj then
    let tag = get "constr" |> to_int in
    let fields = get "fields" |> to_list |> List.map data_of_json in
    uC tag fields
  else if List.mem_assoc "bytes" obj then
    uB (bytes_of_hex (get "bytes" |> to_string))
  else if List.mem_assoc "int" obj then
    (match get "int" with
     | `String s -> U.I (Z.of_string s)
     | `Int n -> uI n
     | `Intlit s -> U.I (Z.of_string s)
     | other -> failwith ("bad int node: " ^ Yojson.Safe.to_string other))
  else if List.mem_assoc "list" obj then
    uL (get "list" |> to_list |> List.map data_of_json)
  else if List.mem_assoc "map" obj then
    uM
      (get "map" |> to_list
       |> List.map (fun pair ->
              match pair |> to_list with
              | [ k; v ] -> (data_of_json k, data_of_json v)
              | _ -> failwith "bad map pair"))
  else failwith ("bad data node: " ^ Yojson.Safe.to_string j)

let shootout_vectors () =
  Yojson.Safe.from_file
    (Filename.concat root "test/spada/shootout_vectors.json")

let test_shootout_json _ =
  let open Yojson.Safe.Util in
  let vectors = shootout_vectors () in
  let workloads =
    [
      ("vesting.m", "vesting", 9, None);
      ("escrow.m", "escrow", 13, None);
      ("auction.m", "auction", 30, None);
      ( "mint_policy.m",
        "minting",
        10,
        Some ("mint.json", mint_sidecar_text ()) );
    ]
  in
  List.iter
    (fun (file, key, expected, sidecar) ->
       let arts =
         match sidecar with
         | None -> compile_file file
         | Some sc -> compile_file ~params_sidecar:sc file
       in
       let rows = vectors |> member key |> to_list in
       assert_equal ~msg:(key ^ " canonical vector count") expected
         (List.length rows);
       List.iter
         (fun row ->
            let label = key ^ "/" ^ (row |> member "name" |> to_string) in
            let accept = row |> member "accept" |> to_bool in
            let data = row |> member "context" |> data_of_json in
            check_case ~label arts arts.Cabol_backend.Backend_artifacts.uplc_text
              ~data ~accept)
         rows)
    workloads

let test_shootout_unchecked_accepts _ =
  (* every accept vector must still accept in --unchecked mode *)
  let open Yojson.Safe.Util in
  let vectors = shootout_vectors () in
  let workloads =
    [
      ("vesting.m", "vesting", None);
      ("escrow.m", "escrow", None);
      ("auction.m", "auction", None);
      ("mint_policy.m", "minting", Some ("mint.json", mint_sidecar_text ()));
    ]
  in
  List.iter
    (fun (file, key, sidecar) ->
       let arts =
         match sidecar with
         | None ->
             compile_file ~cabol_checks:(unchecked_checks ()) file
         | Some sc ->
             compile_file ~params_sidecar:sc
               ~cabol_checks:(unchecked_checks ()) file
       in
       let rows = vectors |> member key |> to_list in
       List.iter
         (fun row ->
            let accept = row |> member "accept" |> to_bool in
            if accept then begin
              let label =
                key ^ "/unchecked/" ^ (row |> member "name" |> to_string)
              in
              let data = row |> member "context" |> data_of_json in
              assert_bool (label ^ ": Eval_reference accepts unchecked")
                (eval_accepts arts data);
              assert_bool (label ^ ": pluc accepts unchecked")
                (pluc_accepts ~label
                   arts.Cabol_backend.Backend_artifacts.uplc_text data)
            end)
         rows)
    workloads

(* ---------- treasury (6 hand cases, SPADA parity) ---------- *)
let treasury_cases () =
  let fee_t = Bytes.make 28 'F' in
  let datum pot = uC 0 [ uI pot; uB fee_t; uB seller_b ] in
  let mk ~redeemer ~sigs ~outs ~range =
    ctx ~inputs:[ own_input 0 [] ] ~outputs:outs ~sigs ~range
      ~redeemer ~si:(scriptinfo_spending (datum 1_000_000)) ()
  in
  let after t = interval (bound (finite t) true) (bound posinf true) in
  [
    ( "release-accept",
      mk ~redeemer:(uC 0 [ uI 500 ]) ~sigs:[ seller_b ]
        ~outs:[ pay seller_b 950_000 ] ~range:full_range,
      true );
    ( "release-underpaid",
      mk ~redeemer:(uC 0 [ uI 500 ]) ~sigs:[ seller_b ]
        ~outs:[ pay seller_b 900_000 ] ~range:full_range,
      false );
    ( "release-unsigned",
      mk ~redeemer:(uC 0 [ uI 500 ]) ~sigs:[] ~outs:[ pay seller_b 950_000 ]
        ~range:full_range,
      false );
    ( "refund-accept",
      mk ~redeemer:(uC 1 [ uI 5000 ]) ~sigs:[ fee_t; seller_b ] ~outs:[]
        ~range:(after 5001),
      true );
    ( "refund-too-early",
      mk ~redeemer:(uC 1 [ uI 5000 ]) ~sigs:[ fee_t; seller_b ] ~outs:[]
        ~range:(after 5000),
      false );
    ( "release-fee-out-of-range",
      mk ~redeemer:(uC 0 [ uI 10001 ]) ~sigs:[ seller_b ]
        ~outs:[ pay seller_b 0 ] ~range:full_range,
      false );
  ]

let test_treasury _ =
  let arts = compile_file "treasury_split.m" in
  List.iter
    (fun (label, data, accept) ->
       check_case ~label:("treasury_split.m " ^ label) arts
         arts.Cabol_backend.Backend_artifacts.uplc_text ~data ~accept)
    (treasury_cases ())

(* ---------- Hydra payout ---------- *)
let payout_cases () =
  let p1 = Bytes.make 28 '1' and p2 = Bytes.make 28 '2' in
  let winner = Bytes.make 28 'W' in
  let datum state =
    uC 0
      [
        uB (Bytes.make 8 'M'); uB (Bytes.make 9 'w'); uB p1; uB p2;
        uI 3_000_000; uC state []; uI 7; uB (Bytes.make 4 'h');
      ]
  in
  let mk ~redeemer ~sigs ~outs ~state =
    ctx ~inputs:[ own_input 0 [] ] ~outputs:outs ~sigs ~range:full_range
      ~redeemer ~si:(scriptinfo_spending (datum state)) ()
  in
  [
    ( "settle-accept",
      mk ~redeemer:(uC 2 [ uB winner; uI 2_700_000; uI 300_000 ])
        ~sigs:[ winner ] ~outs:[ pay winner 2_700_000 ] ~state:2,
      true );
    ( "settle-bad-sum",
      mk ~redeemer:(uC 2 [ uB winner; uI 2_700_000; uI 100_000 ])
        ~sigs:[ winner ] ~outs:[ pay winner 2_700_000 ] ~state:2,
      false );
    ( "settle-unsigned",
      mk ~redeemer:(uC 2 [ uB winner; uI 2_700_000; uI 300_000 ])
        ~sigs:[ p1 ] ~outs:[ pay winner 2_700_000 ] ~state:2,
      false );
    ( "abort-player1",
      mk ~redeemer:(uC 3 []) ~sigs:[ p1 ] ~outs:[] ~state:2, true );
    ( "abort-player2",
      mk ~redeemer:(uC 3 []) ~sigs:[ p2 ] ~outs:[] ~state:2, true );
    ( "not-active",
      mk ~redeemer:(uC 3 []) ~sigs:[ p1 ] ~outs:[] ~state:0, false );
  ]

let test_payout _ =
  let arts = compile_file "payout_invariants.m" in
  List.iter
    (fun (label, data, accept) ->
       check_case ~label:("payout_invariants.m " ^ label) arts
         arts.Cabol_backend.Backend_artifacts.uplc_text ~data ~accept)
    (payout_cases ())

(* ---------- deep ingress + unchecked ---------- *)
let test_deep_ingress _ =
  (* unread short fee_target on Release must still reject (checked) *)
  let fee_tshort = Bytes.make 10 'F' in
  let datum = uC 0 [ uI 1_000_000; uB fee_tshort; uB seller_b ] in
  let data =
    ctx ~inputs:[ own_input 0 [] ] ~outputs:[ pay seller_b 950_000 ]
      ~sigs:[ seller_b ] ~range:full_range ~redeemer:(uC 0 [ uI 500 ])
      ~si:(scriptinfo_spending datum) ()
  in
  let arts = compile_file "treasury_split.m" in
  check_case ~label:"deep-ingress unread short hash (checked)" arts
    arts.Cabol_backend.Backend_artifacts.uplc_text ~data ~accept:false;
  (* the same context accepts in --unchecked mode (guards off) *)
  let arts_u =
    compile_file ~cabol_checks:(unchecked_checks ()) "treasury_split.m"
  in
  check_case ~label:"short hash accepted (--unchecked)" arts_u
    arts_u.Cabol_backend.Backend_artifacts.uplc_text ~data ~accept:true;
  (* lovelace above the 45e15 ingress cap (checked rejects) *)
  let big_datum =
    uC 0 [ uB buyer_b; uB seller_b; U.I (Z.of_string "45000000000000001") ]
  in
  let data2 =
    ctx ~inputs:[ own_input 5 [] ] ~outputs:[ pay seller_b 2_000_000 ]
      ~sigs:[ buyer_b ] ~range:full_range ~redeemer:(uC 0 [])
      ~si:(scriptinfo_spending big_datum) ()
  in
  let arts2 = compile_file "escrow.m" in
  check_case ~label:"deep-ingress lovelace overflow (checked)" arts2
    arts2.Cabol_backend.Backend_artifacts.uplc_text ~data:data2 ~accept:false;
  (* Bps ingress: fee 10001 rejects checked, accepts unchecked when paid *)
  let cases = treasury_cases () in
  let (_label, fee_data, _) =
    List.find (fun (l, _, _) -> String.equal l "release-fee-out-of-range") cases
  in
  check_case ~label:"bps ingress (checked)" arts
    arts.Cabol_backend.Backend_artifacts.uplc_text ~data:fee_data
    ~accept:false;
  check_case ~label:"bps accepted (--unchecked)" arts_u
    arts_u.Cabol_backend.Backend_artifacts.uplc_text ~data:fee_data
    ~accept:true

let test_compile_all _ =
  List.iter
    (fun name -> ignore (compile_file name))
    [ "vesting.m"; "escrow.m"; "treasury_split.m"; "auction.m";
      "payout_invariants.m" ];
  ignore
    (compile_file ~params_sidecar:("mint.json", mint_sidecar_text ())
       "mint_policy.m");
  (* checked vs unchecked size: unchecked strictly smaller *)
  let checked = compile_file "treasury_split.m" in
  let unchecked =
    compile_file ~cabol_checks:(unchecked_checks ()) "treasury_split.m"
  in
  assert_bool "unchecked artifact smaller than checked"
    (String.length unchecked.Cabol_backend.Backend_artifacts.uplc_text
     < String.length checked.Cabol_backend.Backend_artifacts.uplc_text)

let test_helper_fn _ =
  let src =
    {|@record D { Pkh beneficiary; Lovelace pot; }
@opaque R;
@validator(spending) V
@implementation V
- (Lovelace)feeFor:(Lovelace)amount bps:(Bps)bps {
  return (amount * bps) / 10000;
}
- (Bool)validate:(D)datum redeeming:(R)redeemer {
  TxInfo tx = [self txInfo];
  require([tx paidLovelaceTo:datum.beneficiary] >= datum.pot - [self feeFor:datum.pot bps:250]);
  return true;
}
@end
|}
  in
  (match O.program_of_source ~path:"helper.m" src with
   | Error ds ->
       assert_failure
         (String.concat "; " (List.map D.to_string ds))
   | Ok prog ->
       assert_bool "helper emitted as fn_decl"
         (List.exists
            (fun f ->
               includes f.Cabol_backend.Cardano_ir.fn_name "feeFor")
            prog.Cabol_backend.Cardano_ir.fns))

let test_source_map _ =
  let arts = compile_file "escrow.m" in
  assert_bool "source map v3 emitted"
    (match arts.Cabol_backend.Backend_artifacts.source_map_v3 with
     | Some sm -> includes sm "\"version\":3" || includes sm "\"version\": 3"
     | None -> false)

let objuplc_exe () =
  let c1 =
    Filename.concat root "_build/default/src/obj_uplc/obj_uplc_main.exe"
  in
  if Sys.file_exists c1 then Some c1
  else begin
    let c2 =
      Filename.concat (Sys.getcwd ()) "../../src/obj_uplc/obj_uplc_main.exe"
    in
    if Sys.file_exists c2 then Some c2 else None
  end

let test_cli _ =
  match objuplc_exe () with
  | None -> assert_failure "obj_uplc_main.exe not found for CLI smoke"
  | Some exe ->
      let out = Filename.concat (match Sys.getenv_opt "TMPDIR" with Some d when d <> "" -> d | _ -> "/tmp") "objuplc-cli-smoke.txt" in
      let cmd =
        String.concat " "
          [
            exe; "check";
            Filename.concat root "examples/obj_uplc/escrow.m";
            ">"; out; "2>&1";
          ]
      in
      assert_equal ~msg:"objuplc check escrow exit" 0 (Sys.command cmd);
      let cmd2 =
        String.concat " "
          [
            exe; "midnight";
            Filename.concat root "examples/obj_uplc/midnight_counter.m";
            ">"; out; "2>&1";
          ]
      in
      assert_equal ~msg:"objuplc midnight exit" 0 (Sys.command cmd2)

(* Wave 4B 3a: a branch-local declaration shadowing an outer variable
   must not leak into the post-branch continuation (the has-return
   SIf path duplicated the continuation per branch with the branch
   env). 3b: [break] in a switch arm must exit the switch, not fall
   through to the next statement in the arm. *)
let test_wave4b_branch_scope_break _ =
  let src3a =
    {|@record D { Int flag; }
@opaque R;
@validator(spending) V
@implementation V
- (Bool)validate:(D)datum redeeming:(R)redeemer {
  Int x = 1;
  if (datum.flag == 1) {
    Int x = 2;
    require(x == 2);
  } else {
    return false;
  }
  return x == 1;
}
@end
|}
  in
  let arts = compile_src ~path:"w4b3a.m" src3a in
  let mk flag =
    ctx ~inputs:[ own_input 0 [] ] ~outputs:[] ~sigs:[] ~range:full_range
      ~redeemer:(uC 0 [])
      ~si:(scriptinfo_spending (uC 0 [ uI flag ])) ()
  in
  check_case ~label:"w4b3a outer x survives branch shadow" arts
    arts.Cabol_backend.Backend_artifacts.uplc_text ~data:(mk 1)
    ~accept:true;
  check_case ~label:"w4b3a else returns false" arts
    arts.Cabol_backend.Backend_artifacts.uplc_text ~data:(mk 0)
    ~accept:false;
  let src3b =
    {|@record D { Int v; }
@variant Act { Go(Int n) = 0, Stop = 1 }
@validator(spending) V
@implementation V
- (Bool)validate:(D)datum redeeming:(Act)redeemer {
  Int x = 0;
  switch (redeemer) {
    case @Go(Int n):
      x = n;
      break;
      x = 99;
    case @Stop:
      x = 7;
  }
  return x == 5;
}
@end
|}
  in
  let arts = compile_src ~path:"w4b3b.m" src3b in
  let mk3b red =
    ctx ~inputs:[ own_input 0 [] ] ~outputs:[] ~sigs:[] ~range:full_range
      ~redeemer:red ~si:(scriptinfo_spending (uC 0 [ uI 0 ])) ()
  in
  check_case ~label:"w4b3b break exits switch" arts
    arts.Cabol_backend.Backend_artifacts.uplc_text
    ~data:(mk3b (uC 0 [ uI 5 ])) ~accept:true;
  check_case ~label:"w4b3b break skips x=99" arts
    arts.Cabol_backend.Backend_artifacts.uplc_text
    ~data:(mk3b (uC 0 [ uI 99 ])) ~accept:false;
  check_case ~label:"w4b3b stop arm" arts
    arts.Cabol_backend.Backend_artifacts.uplc_text ~data:(mk3b (uC 1 []))
    ~accept:false

(* Wave 4B 3c: a script parameter literally named [ou_d_1] must not
   capture (or be captured by) the generated datum binder [ou_d_1].
   3d: a one-argument non-minting entry takes the redeemer, not the
   script-info subject. 3e: void helpers return unit on fallthrough
   and on bare [return;]. 3f: helper parameters carry the same
   ingress guards as entry parameters. 3g: [uniqueOutputAtScript:]
   is a true singleton (0 or 2+ matches reject). *)
let test_wave4b_params_purposes_helpers _ =
  let src3c =
    {|@params { Int ou_d_1; }
@record D { Int v; }
@opaque R;
@validator(spending) V
@implementation V
- (Bool)validate:(D)d redeeming:(R)redeemer {
  require(ou_d_1 == 5);
  require(d.v == 99);
  return true;
}
@end
|}
  in
  let sidecar =
    ("w4b3c.json", {|{"params":[{"name":"ou_d_1","data":"05"}]}|})
  in
  let arts =
    compile_src ~params_sidecar:sidecar ~path:"w4b3c.m" src3c
  in
  let mk3c v =
    ctx ~inputs:[ own_input 0 [] ] ~outputs:[] ~sigs:[] ~range:full_range
      ~redeemer:(uC 0 [])
      ~si:(scriptinfo_spending (uC 0 [ uI v ])) ()
  in
  check_case ~label:"w4b3c script param not captured by datum binder"
    arts arts.Cabol_backend.Backend_artifacts.uplc_text ~data:(mk3c 99)
    ~accept:true;
  check_case ~label:"w4b3c datum still read distinctly" arts
    arts.Cabol_backend.Backend_artifacts.uplc_text ~data:(mk3c 1)
    ~accept:false;
  let src3d =
    {|@record Red { Int tag; }
@validator(certifying) V
@implementation V
- (Bool)validate:(Red)redeemer {
  return redeemer.tag == 7;
}
@end
|}
  in
  let arts = compile_src ~path:"w4b3d.m" src3d in
  let mk3d tag =
    ctx ~inputs:[ own_input 0 [] ] ~outputs:[] ~sigs:[] ~range:full_range
      ~redeemer:(uC 0 [ uI tag ]) ~si:(uC 3 [ uI 0; uC 0 [] ]) ()
  in
  check_case ~label:"w4b3d one-arg certifying reads redeemer" arts
    arts.Cabol_backend.Backend_artifacts.uplc_text ~data:(mk3d 7)
    ~accept:true;
  check_case ~label:"w4b3d one-arg certifying wrong tag" arts
    arts.Cabol_backend.Backend_artifacts.uplc_text ~data:(mk3d 8)
    ~accept:false;
  let src3e =
    {|@record D { Int v; }
@opaque R;
@validator(spending) V
@implementation V
- (void)check:(Int)x {
  if (x > 0) { return; }
  require(x == 0);
}
- (Bool)validate:(D)datum redeeming:(R)redeemer {
  [self check:datum.v];
  return true;
}
@end
|}
  in
  let arts = compile_src ~path:"w4b3e.m" src3e in
  let mk3e v =
    ctx ~inputs:[ own_input 0 [] ] ~outputs:[] ~sigs:[] ~range:full_range
      ~redeemer:(uC 0 [])
      ~si:(scriptinfo_spending (uC 0 [ uI v ])) ()
  in
  check_case ~label:"w4b3e void helper bare return" arts
    arts.Cabol_backend.Backend_artifacts.uplc_text ~data:(mk3e 5)
    ~accept:true;
  check_case ~label:"w4b3e void helper fallthrough" arts
    arts.Cabol_backend.Backend_artifacts.uplc_text ~data:(mk3e 0)
    ~accept:true;
  check_case ~label:"w4b3e void helper require fails" arts
    arts.Cabol_backend.Backend_artifacts.uplc_text ~data:(mk3e (-1))
    ~accept:false;
  let src3f =
    {|@record D { Pkh who; }
@opaque R;
@validator(spending) V
@implementation V
- (Bool)isOwner:(Pkh)who { return true; }
- (Bool)validate:(D)datum redeeming:(R)redeemer {
  return [self isOwner:datum.who];
}
@end
|}
  in
  let arts = compile_src ~path:"w4b3f.m" src3f in
  let mk3f who =
    ctx ~inputs:[ own_input 0 [] ] ~outputs:[] ~sigs:[] ~range:full_range
      ~redeemer:(uC 0 [])
      ~si:(scriptinfo_spending (uC 0 [ uB who ])) ()
  in
  check_case ~label:"w4b3f helper guard accepts 28-byte pkh" arts
    arts.Cabol_backend.Backend_artifacts.uplc_text
    ~data:(mk3f (Bytes.make 28 'W')) ~accept:true;
  (* The datum field is Int-typed (no ingress cap), so only the
     helper's own Lovelace guard can reject the out-of-range value:
     pre-fix helpers ran unguarded and accepted. *)
  let src3f_short =
    {|@record D { Int amount; }
@opaque R;
@validator(spending) V
@implementation V
- (Bool)takeFee:(Lovelace)amt { return true; }
- (Bool)validate:(D)datum redeeming:(R)redeemer {
  return [self takeFee:datum.amount];
}
@end
|}
  in
  let arts = compile_src ~path:"w4b3f2.m" src3f_short in
  let mk3f2 amt =
    ctx ~inputs:[ own_input 0 [] ] ~outputs:[] ~sigs:[] ~range:full_range
      ~redeemer:(uC 0 [])
      ~si:(scriptinfo_spending (uC 0 [ U.I amt ])) ()
  in
  check_case ~label:"w4b3f helper guard rejects over-cap lovelace" arts
    arts.Cabol_backend.Backend_artifacts.uplc_text
    ~data:(mk3f2 (Z.of_string "45000000000000001")) ~accept:false;
  check_case ~label:"w4b3f helper guard accepts in-cap lovelace" arts
    arts.Cabol_backend.Backend_artifacts.uplc_text
    ~data:(mk3f2 (Z.of_int 100)) ~accept:true;
  let src3g =
    {|@record D { Data expected; }
@opaque R;
@validator(spending) V
@implementation V
- (Bool)validate:(D)datum redeeming:(R)redeemer {
  TxInfo tx = [self txInfo];
  Data o = [tx uniqueOutputAtScript:[self ownScriptHash]];
  return o == datum.expected;
}
@end
|}
  in
  let arts = compile_src ~path:"w4b3g.m" src3g in
  let out1 = txout (addr_script script_h) 1_000_000 [] None in
  let mk3g expected outs =
    ctx ~inputs:[ own_input 0 [] ] ~outputs:outs ~sigs:[] ~range:full_range
      ~redeemer:(uC 0 [])
      ~si:(scriptinfo_spending (uC 0 [ expected ])) ()
  in
  check_case ~label:"w4b3g singleton exactly one match" arts
    arts.Cabol_backend.Backend_artifacts.uplc_text
    ~data:(mk3g out1 [ out1 ]) ~accept:true;
  check_case ~label:"w4b3g singleton two matches reject" arts
    arts.Cabol_backend.Backend_artifacts.uplc_text
    ~data:(mk3g out1 [ out1; out1 ]) ~accept:false;
  check_case ~label:"w4b3g singleton zero matches reject" arts
    arts.Cabol_backend.Backend_artifacts.uplc_text
    ~data:(mk3g out1 []) ~accept:false

(* R1-5 (0.9.2 remediation): selector whitelist single source, nested
   break join, TxInfo-helper void path, case-binder shadow restore;
   R2: duplicate [default:], PosixTime literal decl, PP case binders. *)
let test_r15_regressions _ =
  let mkdata red =
    ctx ~inputs:[ own_input 0 [] ] ~outputs:[] ~sigs:[] ~range:full_range
      ~redeemer:red ~si:(scriptinfo_spending (uC 0 [ uI 0 ])) ()
  in
  (* (a) [tx fee] — implemented TxInfo selector rejected by the old
     hand-copied whitelist. *)
  let src_fee =
    {|@record D { Int v; }
@opaque R;
@validator(spending) V
@implementation V
- (Bool)validate:(D)datum redeeming:(R)redeemer {
  TxInfo tx = [self txInfo];
  require([tx fee] == 1);
  return true;
}
@end
|}
  in
  let arts = compile_src ~path:"r15fee.m" src_fee in
  check_case ~label:"R1-5a tx fee compiles and reads 1" arts
    arts.Cabol_backend.Backend_artifacts.uplc_text ~data:(mkdata (uC 0 []))
    ~accept:true;
  (* (b) nested break inside an if inside a switch arm: the break
     must exit the switch with the arm pack, not fall into the
     if-join continuation. *)
  let src_break =
    {|@record D { Int v; }
@variant Act { Go(Int n) = 0, Stop = 1 }
@validator(spending) V
@implementation V
- (Bool)validate:(D)datum redeeming:(Act)redeemer {
  Int x = 0;
  switch (redeemer) {
    case @Go(Int n):
      x = n;
      if (n > 3) {
        break;
      }
      x = 99;
    case @Stop:
      x = 7;
  }
  return x == 5;
}
@end
|}
  in
  let arts = compile_src ~path:"r15break.m" src_break in
  check_case ~label:"R1-5b nested break exits switch with x=5" arts
    arts.Cabol_backend.Backend_artifacts.uplc_text
    ~data:(mkdata (uC 0 [ uI 5 ])) ~accept:true;
  check_case ~label:"R1-5b nested break skips x=99" arts
    arts.Cabol_backend.Backend_artifacts.uplc_text
    ~data:(mkdata (uC 0 [ uI 99 ])) ~accept:false;
  check_case ~label:"R1-5b small n falls through if to x=99" arts
    arts.Cabol_backend.Backend_artifacts.uplc_text
    ~data:(mkdata (uC 0 [ uI 2 ])) ~accept:false;
  (* (c) TxInfo-returning helper takes the value path, not void. *)
  let src_helper =
    {|@record D { Int v; }
@opaque R;
@validator(spending) V
@implementation V
- (TxInfo)info {
  return [self txInfo];
}
- (Bool)validate:(D)datum redeeming:(R)redeemer {
  TxInfo tx = [self info];
  require([tx fee] == 1);
  return true;
}
@end
|}
  in
  let arts = compile_src ~path:"r15helper.m" src_helper in
  check_case ~label:"R1-5c TxInfo helper returns value" arts
    arts.Cabol_backend.Backend_artifacts.uplc_text ~data:(mkdata (uC 0 []))
    ~accept:true;
  (* (d) case binder shadow: outer [n] restored after switch. *)
  let src_shadow =
    {|@record D { Int v; }
@variant Act { Go(Int n) = 0, Stop = 1 }
@validator(spending) V
@implementation V
- (Bool)validate:(D)datum redeeming:(Act)redeemer {
  Int n = 100;
  switch (redeemer) {
    case @Go(Int n):
      require(n == 5);
    case @Stop:
  }
  return n == 100;
}
@end
|}
  in
  let arts = compile_src ~path:"r15shadow.m" src_shadow in
  check_case ~label:"R1-5d outer n restored after switch" arts
    arts.Cabol_backend.Backend_artifacts.uplc_text
    ~data:(mkdata (uC 0 [ uI 5 ])) ~accept:true;
  check_case ~label:"R1-5d binder required inside arm" arts
    arts.Cabol_backend.Backend_artifacts.uplc_text
    ~data:(mkdata (uC 0 [ uI 7 ])) ~accept:false

let test_r2_objuplc_cells _ =
  (* Duplicate [default:] is refused at parse. *)
  let src_dup =
    {|@variant Act { Go = 0, Stop = 1 }
@validator(spending) V
@implementation V
- (Bool)validate:(Int)datum redeeming:(Act)redeemer {
  switch (redeemer) {
    case @Go:
      return true;
    default:
      return false;
    default:
      return true;
  }
}
@end
|}
  in
  (match O.parse_source ~path:"dupdefault.m" src_dup with
   | Ok _ -> assert_failure "duplicate default: must be refused"
   | Error ds ->
       assert_bool "duplicate default diagnosed"
         (List.exists
            (fun d -> includes (D.to_string d) "duplicate")
            ds));
  (* PP preserves case binders. *)
  let src_pp =
    {|@variant Act { Go(Int n, Pkh who) = 0, Stop = 1 }
@validator(spending) V
@implementation V
- (Bool)validate:(Int)datum redeeming:(Act)redeemer {
  switch (redeemer) {
    case @Go(Int n, Pkh who):
      return n == 5;
    case @Stop:
      return false;
  }
}
@end
|}
  in
  (match O.parse_source ~path:"ppbinders.m" src_pp with
   | Error ds ->
       assert_failure (String.concat "; " (List.map D.to_string ds))
   | Ok prog ->
       let text = O.Pp.program_to_string prog in
       assert_bool "PP keeps case binders"
         (includes text "case @Go(Int n, Pkh who):"));
  (* PosixTime declaration from an integer literal compiles. *)
  let src_posix =
    {|@opaque R;
@validator(spending) V
@implementation V
- (Bool)validate:(Int)datum redeeming:(R)redeemer {
  PosixTime t = 0;
  require(t == 0);
  return true;
}
@end
|}
  in
  let arts = compile_src ~path:"r2posix.m" src_posix in
  let data =
    ctx ~inputs:[ own_input 0 [] ] ~outputs:[] ~sigs:[] ~range:full_range
      ~redeemer:(uC 0 []) ~si:(scriptinfo_spending (uI 0)) ()
  in
  check_case ~label:"R2 PosixTime t = 0 compiles and accepts" arts
    arts.Cabol_backend.Backend_artifacts.uplc_text ~data ~accept:true;
  (* Option literals [@Some]/[@None] compile (TVariant wire). *)
  let src_opt =
    {|@validator(spending) V
@implementation V
- (Bool)validate:(Int)datum redeeming:(Int)redeemer {
  Option<Int> x = @None;
  Option<Int> y = @Some(3);
  return datum == 0;
}
@end
|}
  in
  let arts = compile_src ~path:"r2opt.m" src_opt in
  let data_opt =
    ctx ~inputs:[ own_input 0 [] ] ~outputs:[] ~sigs:[] ~range:full_range
      ~redeemer:(uI 0) ~si:(scriptinfo_spending (uI 0)) ()
  in
  check_case ~label:"R2 Option literals compile and evaluate" arts
    arts.Cabol_backend.Backend_artifacts.uplc_text ~data:data_opt
    ~accept:true;
  (* Standalone brace scope: inner declaration does not leak. *)
  let src_block =
    {|@validator(spending) V
@implementation V
- (Bool)validate:(Int)datum redeeming:(Int)redeemer {
  Int x = 1;
  {
    Int x = 2;
    require(x == 2);
  }
  return x == 1;
}
@end
|}
  in
  let arts = compile_src ~path:"r2block.m" src_block in
  check_case ~label:"R2 standalone brace scopes declarations" arts
    arts.Cabol_backend.Backend_artifacts.uplc_text ~data:data_opt
    ~accept:true;
  (* Helper selectors are validator-local: cross-validator call
     refuses in the checker. *)
  let src_cross =
    {|@validator(spending) A
@implementation A
- (Int)secretFor:(Int)v {
  return v + 1;
}
- (Bool)validate:(Int)datum redeeming:(Int)redeemer {
  return [self secretFor:datum] == 4;
}
@end
@validator(minting) B
@implementation B
- (Bool)policy:(Int)redeemer {
  return [self secretFor:1] == 2;
}
@end
|}
  in
  (match O.check_source ~path:"crosshelper.m" src_cross with
   | _, Some _ -> assert_failure "cross-validator helper call must refuse"
   | ds, None ->
       assert_bool "cross-validator helper call refused"
         (List.exists
            (fun d -> includes (D.to_string d) "unknown selector") ds));
  (* Bytes-like coercion: a hex literal (TBytes wire) bound to a Pkh
     declaration (THash28 wire) compiles and keeps the length check. *)
  let ben_hex =
    "070aaad364e0aa33e3fd51816ccb04f9162489064a9e378ea5afcbf3"
  in
  let src_pkh =
    Printf.sprintf
      {|@validator(spending) V
@implementation V
- (Bool)validate:(Int)datum redeeming:(Int)redeemer {
  TxInfo tx = [self txInfo];
  Pkh p = 0x%s;
  require([tx isSignedBy:p]);
  return true;
}
@end
|}
      ben_hex
  in
  let arts = compile_src ~path:"r2pkh.m" src_pkh in
  let signed_data =
    ctx ~inputs:[ own_input 0 [] ] ~outputs:[]
      ~sigs:[ bytes_of_hex ben_hex ] ~range:full_range
      ~redeemer:(uI 0) ~si:(scriptinfo_spending (uI 0)) ()
  in
  check_case ~label:"R2 Pkh decl from hex literal compiles and accepts"
    arts arts.Cabol_backend.Backend_artifacts.uplc_text ~data:signed_data
    ~accept:true;
  let src_pkh_short =
    {|@validator(spending) V
@implementation V
- (Bool)validate:(Int)datum redeeming:(Int)redeemer {
  Pkh p = 0xabcd;
  return true;
}
@end
|}
  in
  let arts = compile_src ~path:"r2pkhshort.m" src_pkh_short in
  check_case ~label:"R2 short Pkh literal still length-rejected" arts
    arts.Cabol_backend.Backend_artifacts.uplc_text ~data:data_opt
    ~accept:false;
  (* Method parameter colliding with a script parameter refuses. *)
  let src_collide =
    {|@params { Int owner; }
@validator(spending) V
@implementation V
- (Bool)validate:(Int)owner redeeming:(Int)redeemer {
  return owner == 1;
}
@end
|}
  in
  (match O.check_source ~path:"collide.m" src_collide with
   | _, Some _ -> assert_failure "param collision must refuse"
   | ds, None ->
       assert_bool "param collision diagnosed"
         (List.exists
            (fun d -> includes (D.to_string d) "collides") ds))

(* R1-D (0.9.3): depth-17 List/Option guard refusal, CLI check
   Refuse handling, cross-validator duplicate-helper check/compile
   agreement, TxIn inlineDatum selectors, Pkh-returning helper
   coercion, and generic @None at an Option<Pkh> site. *)
let nest_ty kind n inner =
  let rec go k acc = if k <= 0 then acc else go (k - 1) (kind ^ "<" ^ acc ^ ">") in
  go n inner

let test_r093_objuplc_cells _ =
  let data0 =
    ctx ~inputs:[ own_input 0 [] ] ~outputs:[] ~sigs:[] ~range:full_range
      ~redeemer:(uI 0) ~si:(scriptinfo_spending (uI 0)) ()
  in
  (* D2+D1: depth-17 List and Option datum types refuse OU-E-GUARD
     through program_of_source (the compile route) ... *)
  List.iter
    (fun kind ->
       let src =
         Printf.sprintf
           {|@validator(spending) V
@implementation V
- (Bool)validate:(%s)datum redeeming:(Int)redeemer {
  return true;
}
@end
|}
           (nest_ty kind 17 "Lovelace")
       in
       (match O.program_of_source ~path:"r093depth.m" src with
        | Ok _ -> assert_failure (kind ^ "17 must refuse OU-E-GUARD")
        | Error ds ->
            assert_bool (kind ^ "17 refuses OU-E-GUARD")
              (List.exists (fun d -> includes (D.to_string d) "OU-E-GUARD") ds)))
    [ "List"; "Option" ];
  (* ... and the CLI [check] subcommand reports the located
     diagnostic with exit 1, never an uncaught-exception dump. *)
  (match objuplc_exe () with
   | None -> assert_failure "obj_uplc_main.exe not found for R1-D1 CLI cell"
   | Some exe ->
       let dir =
         match Sys.getenv_opt "TMPDIR" with
         | Some d when d <> "" -> d
         | _ -> "/tmp"
       in
       let src_path = Filename.concat dir "r093-depth17.m" in
       let out_path = Filename.concat dir "r093-depth17.out" in
       let oc = open_out src_path in
       output_string oc
         (Printf.sprintf
            {|@validator(spending) V
@implementation V
- (Bool)validate:(%s)datum redeeming:(Int)redeemer {
  return true;
}
@end
|}
            (nest_ty "List" 17 "Lovelace"));
       close_out oc;
       let cmd =
         String.concat " "
           [ exe; "check"; Filename.quote src_path; ">"; Filename.quote out_path; "2>&1" ]
       in
       let rc = Sys.command cmd in
       assert_equal ~msg:"objuplc check depth-17 exit is 1, not 2" 1 rc;
       let out = read_file out_path in
       assert_bool "CLI check prints OU-E-GUARD"
         (includes out "OU-E-GUARD");
       assert_bool "CLI check has no exception dump"
         (not (includes out "exception")) ;
       assert_bool "CLI check has no backtrace"
         (not (includes out "Raised")) );
  (* D3: the same helper selector in two validators is refused by
     BOTH check_source and the compile route (program_of_source). *)
  let src_dup =
    {|@validator(spending) A
@implementation A
- (Int)secretFor:(Int)v {
  return v + 1;
}
- (Bool)validate:(Int)datum redeeming:(Int)redeemer {
  return [self secretFor:datum] == 4;
}
@end
@validator(minting) B
@implementation B
- (Int)secretFor:(Int)v {
  return v + 9;
}
- (Bool)policy:(Int)redeemer {
  return [self secretFor:1] == 2;
}
@end
|}
  in
  (match O.check_source ~path:"r093dup.m" src_dup with
   | _, Some _ -> assert_failure "duplicate helper must refuse in checker"
   | ds, None ->
       assert_bool "checker refuses duplicate helper across validators"
         (List.exists
            (fun d -> includes (D.to_string d) "duplicate helper selector") ds));
  (match O.program_of_source ~path:"r093dup.m" src_dup with
   | Ok _ -> assert_failure "duplicate helper must refuse in compile route"
   | Error ds ->
       assert_bool "compile route refuses duplicate helper (check==compile)"
         (List.exists
            (fun d -> includes (D.to_string d) "duplicate helper selector") ds));
  (* D4: [TxIn inlineDatum] / [hasInlineDatum] end-to-end at value
     level: no inline datum accepts, an input carrying one rejects
     the [hasInlineDatum == false] requirement. *)
  let src_txin =
    {|@validator(spending) V
@implementation V
- (Bool)validate:(Int)datum redeeming:(Int)redeemer {
  TxInfo tx = [self txInfo];
  for (TxIn i in [tx inputs]) {
    Data d = [i inlineDatum];
    require([i hasInlineDatum] == true);
  }
  return datum == 0;
}
@end
|}
  in
  let arts = compile_src ~path:"r093txin.m" src_txin in
  check_case ~label:"R1-D4 TxIn hasInlineDatum false rejects requirement"
    arts arts.Cabol_backend.Backend_artifacts.uplc_text ~data:data0
    ~accept:false;
  let with_datum =
    ctx ~inputs:[ txin 0 (txout (addr_script script_h) 0 [] (Some (uI 7))) ]
      ~outputs:[] ~sigs:[] ~range:full_range ~redeemer:(uI 0)
      ~si:(scriptinfo_spending (uI 0)) ()
  in
  check_case ~label:"R1-D4 TxIn inlineDatum/hasInlineDatum with datum accepts"
    arts arts.Cabol_backend.Backend_artifacts.uplc_text ~data:with_datum
    ~accept:true;
  (* D5: a Pkh-returning helper whose return is a 28-byte hex literal
     coerces to the declared return wire (no CIR-E-TYPE). *)
  let owner_hex = "070aaad364e0aa33e3fd51816ccb04f9162489064a9e378ea5afcbf3" in
  let src_pkhret =
    Printf.sprintf
      {|@validator(spending) V
@implementation V
- (Pkh)ownerFor {
  return 0x%s;
}
- (Bool)validate:(Int)datum redeeming:(Int)redeemer {
  TxInfo tx = [self txInfo];
  Pkh p = [self ownerFor];
  require([tx isSignedBy:p]);
  return true;
}
@end
|}
      owner_hex
  in
  let arts = compile_src ~path:"r093pkhret.m" src_pkhret in
  let signed =
    ctx ~inputs:[ own_input 0 [] ] ~outputs:[]
      ~sigs:[ bytes_of_hex owner_hex ] ~range:full_range ~redeemer:(uI 0)
      ~si:(scriptinfo_spending (uI 0)) ()
  in
  check_case ~label:"R1-D5 Pkh-returning helper hex literal accepts signed"
    arts arts.Cabol_backend.Backend_artifacts.uplc_text ~data:signed
    ~accept:true;
  check_case ~label:"R1-D5 Pkh-returning helper rejects unsigned"
    arts arts.Cabol_backend.Backend_artifacts.uplc_text ~data:data0
    ~accept:false;
  (* D6: generic [@None] at an [Option<Pkh>] declaration lowers with
     the destination Option wire and evaluates cleanly. *)
  let src_none =
    {|@validator(spending) V
@implementation V
- (Bool)validate:(Int)datum redeeming:(Int)redeemer {
  Option<Pkh> x = @None;
  return datum == 0;
}
@end
|}
  in
  let arts = compile_src ~path:"r093none.m" src_none in
  check_case ~label:"R1-D6 Option<Pkh> x = @None compiles and accepts"
    arts arts.Cabol_backend.Backend_artifacts.uplc_text ~data:data0
    ~accept:true

let suite =
  "obj_uplc_lower" >::: [
    "compile all" >:: test_compile_all;
    "shootout JSON vectors Eval==pluc (9+13+10+30)" >:: test_shootout_json;
    "shootout accepts in --unchecked" >:: test_shootout_unchecked_accepts;
    "treasury 6 Eval==pluc" >:: test_treasury;
    "hydra payout Eval==pluc" >:: test_payout;
    "deep ingress + unchecked" >:: test_deep_ingress;
    "helper fn_decl" >:: test_helper_fn;
    "source map v3" >:: test_source_map;
    "CLI smoke" >:: test_cli;
    "W4B branch scope + break" >:: test_wave4b_branch_scope_break;
    "W4B params/purposes/helpers/singleton" >:: test_wave4b_params_purposes_helpers;
    "R1-5 regressions" >:: test_r15_regressions;
    "R2 obj-uplc cells" >:: test_r2_objuplc_cells;
    "R1-D obj-uplc cells (0.9.3)" >:: test_r093_objuplc_cells;
  ]

let () = run_test_tt_main suite
