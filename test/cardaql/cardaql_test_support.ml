(** CardaQL's public compiler and two independent UPLC evaluators.
    Every successful compilation is exercised as emitted, with authentic
    Plutus V3 Data. Unsupported evaluation and runner failures fail tests. *)
open OUnit2
module D = Cabol_backend.Diagnostic
module U = Cabol_uplc.Uplc_ast
module O = Cabol_common.Optimization_level
module CP = Cabol_common.Check_policy
module Pluc = Cabol_backend.Pluc_process
module Eval = Cabol_backend.Eval_reference

let diag_text ds = String.concat "\n" (List.map D.to_string ds)
let read_file path = In_channel.with_open_bin path In_channel.input_all
let example name =
  let path = Filename.concat "../../examples/cardaql" name in
  (path, read_file path)
let policy args =
  match CP.extract ~value_options:[] args with
  | Ok (cli, _) -> CP.merge ~cli ~source:[]
  | Error (_, msg) -> failwith msg
let checked = policy [ "--checked=all" ]
let unchecked = policy [ "--unchecked=ledger-context,fault-guards,purpose,payload-shape,purpose-tag,scriptinfo-payload,txinfo-arity,txoutref-walk,field-kinds" ]
let tracks = [ ("checked", checked); ("unchecked", unchecked) ]
let levels = [ ("O0", O.O0); ("O1", O.O1); ("O2", O.O2); ("O3", O.O3) ]

let compile ?(path = "test.upql") ?(checks = checked) level source =
  match
    Cabol_cardaql.Cardaql.compile_source ~path ~cabol_checks:checks
      ~requested_optimization:level source
  with
  | Error ds -> assert_failure ("compile failed: " ^ diag_text ds)
  | Ok result ->
      match result.Cabol_backend.Compile.artifacts with
      | None -> assert_failure ("no artifacts: " ^ diag_text result.diagnostics)
      | Some artifacts ->
          assert_bool "source map is emitted" (artifacts.source_map_v3 <> None);
          artifacts

let uI n = U.I (Z.of_int n)
let uB b = U.B b
let uC tag fields : U.data = U.Constr (Z.of_int tag, fields)
let uL values = U.DataList values
let uM pairs = U.Map pairs
let nothing = uC 1 []
let just d = uC 0 [d]
let key c = Bytes.make 28 c
let seller = key 'S'
let buyer = key 'B'
let issuer = key 'I'
let policy_id = key 'P'
let script_hash = key 'H'
let token = Bytes.of_string "NFT"
let tx_id = Bytes.make 32 'T'
let addr_pkh h = uC 0 [uC 0 [uB h]; nothing]
let addr_script h = uC 0 [uC 1 [uB h]; nothing]

(** Canonical Value: nonzero quantities; policy/name keys in byte order. *)
let value ada assets =
  let entries =
    List.fold_left (fun acc (p, n, q) ->
      let old = Option.value (List.assoc_opt p acc) ~default:[] in
      (p, (n, q) :: old) :: List.remove_assoc p acc) [] assets
    |> List.sort (fun (a, _) (b, _) -> Bytes.compare a b)
    |> List.map (fun (p, tokens) ->
      (uB p, uM (List.sort (fun (a, _) (b, _) -> Bytes.compare a b) tokens
        |> List.map (fun (n, q) -> (uB n, uI q)))))
  in
  uM (if ada = 0 then entries else (uB Bytes.empty, uM [uB Bytes.empty, uI ada]) :: entries)
let txout ?(datum = uC 0 []) ?(assets = []) address ada =
  uC 0 [address; value ada assets; datum; nothing]
let outref idx = uC 0 [uB tx_id; uI idx]
let txin idx output = uC 0 [outref idx; output]
let own_input = txin 0 (txout (addr_script script_hash) 20)
let neginf = uC 0 []
let posinf = uC 2 []
let finite n = uC 1 [uI n]
let bound ext closed = uC 0 [ext; uC (if closed then 1 else 0) []]
let interval lower upper = uC 0 [lower; upper]
let all_time = interval (bound neginf true) (bound posinf true)
let from n = interval (bound (finite n) true) (bound posinf true)
let until n = interval (bound neginf true) (bound (finite n) true)

let context ?(inputs = [own_input]) ?(reference_inputs = []) ?(outputs = [])
    ?(mint = []) ?(withdrawals = []) ?(certs = []) ?(votes = [])
    ?(proposals = []) ?(datums = []) ?(redeemers = [])
    ?(treasury = nothing) ?(donation = nothing) ?(range = all_time)
    ?(signers = []) ?(redeemer = uI 0) scriptinfo =
  let info = uC 0 [uL inputs; uL reference_inputs; uL outputs; uI 1;
    uM mint; uL certs; uM withdrawals; range;
    uL (List.map uB signers); uM redeemers; uM datums; uB tx_id;
    uM votes; uL proposals; treasury; donation] in
  uC 0 [info; redeemer; scriptinfo]
let spending datum = uC 1 [outref 0; just datum]
let minting = uC 0 [uB policy_id]
let rewarding hash = uC 2 [uC 0 [uB hash]]
let certifying idx cert = uC 3 [uI idx; cert]
let voting voter = uC 4 [voter]
let proposing idx proposal = uC 5 [uI idx; proposal]

let contains s sub =
  let rec go i = i + String.length sub <= String.length s &&
    (String.sub s i (String.length sub) = sub || go (i + 1)) in
  go 0

let pluc ~label artifacts ctx =
  match Pluc.with_temp_files ~prefix:"cardaql_" (fun input _ ->
    match Pluc.try_write_text input artifacts.Cabol_backend.Backend_artifacts.uplc_text with
    | Error msg -> Error msg
    | Ok () ->
      match Pluc.run_contained ~program:"pluc"
        ~argv:[|"pluc"; "--arg"; Pluc.data_constant ctx; input|]
        ~environment:(Unix.environment ()) ~cwd:(Sys.getcwd ())
        ~stdin:Pluc.Dev_null_stdin ~wall_seconds:30.0
        ~term_grace_seconds:0.25 ~kill_grace_seconds:0.5
        ~output_bytes:Pluc.max_output_bytes with
      | Error failure -> Error (Pluc.contained_failure_message failure)
      | Ok result -> Ok result) with
  | Error msg -> assert_failure (label ^ ": pluc runner: " ^ msg)
  | Ok result -> result

let parity ~label artifacts expected ctx =
  let reference = Eval.evaluate_validator_with_data artifacts ctx in
  let ref_ok = match reference with
    | Eval.Success (Eval.VConst U.Unit) -> true
    | Eval.Failure _ -> false
    | outcome -> assert_failure (label ^ ": unexpected reference outcome " ^ Eval.string_of_outcome outcome)
  in
  assert_equal ~msg:(label ^ ": Eval_reference verdict") ~printer:string_of_bool expected ref_ok;
  let result = pluc ~label artifacts ctx in
  let output = Bytes.to_string result.Pluc.stdout ^ Bytes.to_string result.stderr in
  let pluc_ok = match result.status with
    | Pluc.Exited 0 ->
        assert_bool (label ^ ": pluc must return unit: " ^ output) (contains output "(con unit ())"); true
    | Pluc.Exited _ ->
        assert_bool (label ^ ": pluc reject must be script failure: " ^ output)
          (contains output "Encountered error term" || contains output "empty list" || contains output "Case out of bounds"); false
    | _ -> assert_failure (label ^ ": pluc abnormal termination: " ^ output)
  in
  assert_equal ~msg:(label ^ ": pluc/Eval_reference parity") ~printer:string_of_bool ref_ok pluc_ok

let run_source ?(all_levels = false) ?(path = "test.upql") source cases =
  List.iter (fun (track, checks) ->
    List.iter (fun (lname, level) ->
      let artifacts = compile ~path ~checks level source in
      List.iter (fun (name, expected, ctx) ->
        parity ~label:(path ^ "/" ^ track ^ "/" ^ lname ^ "/" ^ name)
          artifacts expected ctx) cases)
      (if all_levels then levels else ["O3", O.O3])) tracks
let run_example ?all_levels name cases =
  let path, source = example name in
  run_source ?all_levels ~path source cases
