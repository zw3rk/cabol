(* RB-01: execute one retained installed UPLC file per production route.
   Frozen canonical positive contexts supply the unrelated ledger fields;
   only the walked collection or ScriptInfo is changed by each boundary. *)
open OUnit2
module U = Cabol_uplc.Uplc_ast
module P = Cabol_common.Plutus_v3
module F = Cabol_kernel.Sc_fixture
module Pluc = Cabol_backend.Pluc_process
module Canonical = Cabol_adabasic.Adabasic_canonical_cli
module Arts = Cabol_backend.Backend_artifacts

let rec root directory =
  if Sys.file_exists (Filename.concat directory "dune-project") then directory
  else
    let parent = Filename.dirname directory in
    if parent = directory then failwith "missing project root" else root parent
let project_root = root (Filename.dirname Sys.executable_name)
let read path = In_channel.with_open_bin path In_channel.input_all
let contains s part =
  let rec go i = i + String.length part <= String.length s &&
    (String.sub s i (String.length part) = part || go (i + 1)) in
  go 0
let rec remove_tree path =
  match (Unix.lstat path).Unix.st_kind with
  | Unix.S_DIR -> Array.iter (fun name -> remove_tree (Filename.concat path name))
      (Sys.readdir path); Unix.rmdir path
  | _ -> Sys.remove path
let with_directory f =
  match Sys.getenv_opt "ADABASIC_RB01_ARTIFACT_DIR" with
  | Some path when path <> "" ->
      (* A verification run can retain the exact installed artifacts for
         independent replay. Existing route directories are never replaced. *)
      if not (Sys.file_exists path) then Unix.mkdir path 0o700;
      f path
  | _ ->
      let path = Filename.temp_file "adabasic-rb01-" "" in
      Sys.remove path; Unix.mkdir path 0o700;
      Fun.protect ~finally:(fun () -> remove_tree path) (fun () -> f path)

let run program args =
  match Pluc.run_contained ~program ~argv:(Array.of_list (program :: args))
    ~environment:(Unix.environment ()) ~cwd:project_root ~stdin:Pluc.Dev_null_stdin
    ~wall_seconds:30. ~term_grace_seconds:0.25 ~kill_grace_seconds:0.5
    ~output_bytes:Pluc.max_output_bytes with
  | Ok result -> result
  | Error error -> assert_failure (Pluc.contained_failure_message error)
let success label result =
  assert_equal ~msg:(label ^ ": " ^ Bytes.to_string result.Pluc.stderr)
    (Pluc.Exited 0) result.status
let published text =
  if String.ends_with ~suffix:"\n" text then text else text ^ "\n"

let routes () =
  let open Yojson.Safe.Util in
  let census = Yojson.Safe.from_file
      (Filename.concat project_root "test/family/family_contract_coverage.json") in
  let paths = census |> member "source_rows" |> to_list |> List.map (fun row ->
    let fields = to_list row in (to_string (List.nth fields 0), to_string (List.nth fields 1))) in
  let routes = census |> member "implementation_rows" |> to_list |> List.filter_map (fun row ->
    let fields = to_list row in
    if to_string (List.nth fields 1) <> "AdaBasic" then None else
    let bindings = List.nth fields 3 |> to_list |> List.map (fun binding ->
      match to_list binding with
      | [id; role] -> (to_string id, to_string role)
      | _ -> assert_failure "invalid source binding") in
    let selected = match bindings with
      | [binding] -> binding
      | _ -> List.find (fun (_, role) -> role = "action-dispatch") bindings in
    let name = to_string (List.nth fields 0) ^ "/" ^ to_string (List.nth fields 2) in
    Some (name, Filename.concat project_root (List.assoc (fst selected) paths))) in
  assert_equal ~msg:"all enrolled AdaBasic routes" 10 (List.length routes);
  routes

let positive_ids = function
  | "FC00/always-accept" -> ["fc00-accept"]
  | "FC01/claim" | "FC01/port" -> ["fc01-claim-accept"]
  | "FC01/refund" -> ["fc01-refund-accept"]
  | "FC02/hello-owner" -> ["fc02-accept"]
  | "FC03/multisig-threshold" -> ["fc03-accept"]
  | "FC04/nft-mint-one-shot" -> ["fc04-accept"]
  | "FC05/vault-claim-cancel" -> ["fc05-claim-accept"; "fc05-cancel-accept"]
  | "FC06/htlc-hashlock" -> ["fc06-claim-accept"; "fc06-refund-accept"]
  | "FC07/gift-simple" -> ["fc07-accept"]
  | route -> assert_failure ("uncovered enrolled route " ^ route)

let tx_field index = function
  | U.Constr (_, [U.Constr (_, fields); _; _]) -> List.nth fields index
  | _ -> assert_failure "canonical ScriptContext expected"
let with_tx_field index value = function
  | U.Constr (tag, [U.Constr (tx_tag, fields); redeemer; info]) ->
      U.Constr (tag, [U.Constr (tx_tag, List.mapi (fun i old -> if i = index then value else old) fields); redeemer; info])
  | _ -> assert_failure "canonical ScriptContext expected"
let with_info info = function
  | U.Constr (tag, [tx; redeemer; _]) -> U.Constr (tag, [tx; redeemer; info])
  | _ -> assert_failure "canonical ScriptContext expected"
let list_data = function U.DataList items -> items | _ -> assert_failure "DataList expected"
let constr n fields = U.Constr (Z.of_int n, fields)
let bytes text = U.B (Bytes.of_string text)
let number n = U.I (Z.of_int n)

let check_retained ~label ~path ~expected context =
  let result = run "pluc" ["--arg"; Pluc.data_constant context; path] in
  if expected then (
    success label result;
    assert_equal ~msg:(label ^ " must return unit")
      "(program 1.1.0 (con unit ()))" (String.trim (Bytes.to_string result.stdout)))
  else (
    (* pluc exits 6 for an evaluation error (its failure classes: 2 parse,
       3 timeout, 4 resource, 5 I/O, 6 evaluation; 1 is usage only). The
       stderr assertion below still insists the failure is the CEK error
       term. Before the pluc pin of 2026-10-14 every failure exited 1. *)
    assert_equal ~msg:(label ^ ": " ^ Bytes.to_string result.stderr)
      (Pluc.Exited 6) result.status;
    assert_bool (label ^ " must fail in CEK, not parsing/tool setup: " ^ Bytes.to_string result.stderr)
      (contains (Bytes.to_string result.stderr) "Evaluation error: Encountered error term"))

let boundaries ~check ~label ~maximum ~required ~filler ~replace
    ?(length_rejects = false) base =
  assert_bool "boundary needs at least one matching item" (required <> []);
  let fill n = List.init n filler in
  let late n = fill (n - List.length required) @ required
  and early n = required @ fill (n - List.length required) in
  (* Limit removal, 2026-10-14: a walk with no author cap reads the whole
     list. [length_rejects] stays for an author cap such as UP TO 8. *)
  let past = not length_rejects in
  List.iter (fun (name, items, expected) ->
    check ~label:(label ^ "/" ^ name) ~expected (replace items base))
    ["at-bound-last", late maximum, true;
     "over-bound-last", late (maximum + 1), past;
     "early-success-over-bound-tail", early (maximum + 1), past;
     "at-bound-no-match", fill maximum, false]

(* Independent canonical V3 tags and payload arities, including nested data. *)
let purposes =
  let key = bytes (String.make 28 'k') in
  let credential = constr 0 [key] in
  [0, [bytes (String.make 28 'p')];
   1, [constr 0 [bytes (String.make 32 't'); number 0]; constr 1 []];
   2, [credential];
   3, [number 0; constr 8 [key; number 0]];
   4, [constr 2 [key]];
   5, [number 0; constr 0 [number 0; credential; constr 6 []]]]

let mutate_purpose source =
  let lines = String.split_on_char '\n' source in
  let changed = ref false in
  let lines = List.map (fun line ->
    if String.starts_with ~prefix:"VALIDATOR " line then (
      changed := true;
      let words = String.split_on_char ' ' line in
      List.map (function "SPENDING" -> "MINTING" | "MINTING" -> "SPENDING" | word -> word) words
      |> String.concat " ") else line) lines in
  assert_bool "source purpose mutation reached VALIDATOR" !changed;
  String.concat "\n" lines

let test_retained_route_matrix _ =
  let frozen = Family_frozen_data.load
      (Filename.concat project_root "test/family/frozen_semantic_cases.json") in
  let dynamic = ref 0 and wrong_purpose = ref 0 and identities = ref 0 and source_mutations = ref 0 in
  with_directory (fun directory ->
    List.iteri (fun index (route, source_path) ->
      let out = Filename.concat directory (string_of_int index) in
      Unix.mkdir out 0o700;
      let path = Filename.concat out "out.uplc" in
      let cli = Filename.concat project_root "_build/install/default/bin/adabasic" in
      success (route ^ " installed compile")
        (run cli ["compile"; "--family-diagnostic"; "--source"; source_path;
          "--out"; path; "--compact-out"; path ^ ".compact"; "--map"; path ^ ".map";
          "--fingerprint"; path ^ ".fingerprint"; "--blueprint"; path ^ ".blueprint"]);
      let source = read source_path in
      let direct = Canonical.compile_source_for_output ~output_file:path ~filename:source_path source in
      let artifacts = match direct.Cabol_backend.Compile.artifacts with
        | Some artifacts -> artifacts
        | None -> assert_failure (route ^ " direct lowerer failed") in
      assert_equal ~msg:(route ^ " retained installed/direct pretty identity")
        (published artifacts.Arts.uplc_text) (read path);
      assert_equal ~msg:(route ^ " retained installed/direct compact identity")
        (published (Option.get artifacts.uplc_compact_text)) (read (path ^ ".compact"));
      incr identities;
      let retained = read path in
      Printf.printf "RB01 retained %s %s md5=%s\n%!" route path
        (Digest.to_hex (Digest.string retained));
      let positive id =
        let case = List.find (fun (case : Family_frozen_data.frozen_case) -> case.id = id) frozen.semantic_cases in
        assert_equal ~msg:(id ^ " frozen positive") "success-unit" case.expected;
        case.input in
      let check ~label ~expected context =
        check_retained ~label:(route ^ "/" ^ label) ~path ~expected context in
      let ids = positive_ids route in
      List.iter (fun id -> check ~label:id ~expected:true (positive id)) ids;
      let base = positive (List.hd ids) in
      let selected_tag = if String.starts_with ~prefix:"FC04/" route then 0 else 1 in
      List.iter (fun (tag, fields) -> if tag <> selected_tag then (
        check ~label:("wrong-purpose-" ^ string_of_int tag) ~expected:false (with_info (constr tag fields) base);
        incr wrong_purpose)) purposes;
      let changed = Canonical.compile_source_for_output ~output_file:path ~filename:source_path
          (mutate_purpose source) in
      assert_bool (route ^ " incompatible source purpose is rejected")
        (changed.artifacts = None && Cabol_backend.Diagnostic.has_error changed.diagnostics);
      incr source_mutations;
      let bound ~label ~maximum ~required ~filler ~replace
          ?(length_rejects = false) base =
        boundaries ~check ~label ~maximum ~required ~filler ~replace
          ~length_rejects base;
        dynamic := !dynamic + 4 in
      if selected_tag = 0 then (
        let required = tx_field P.TxInfo.inputs base |> list_data in
        bound ~label:"authority-inputs" ~maximum:64 ~required
          ~filler:(fun i -> F.data_teaching_txin ~tx_id:(String.make 32 'x') ~index:i ~lovelace:0 ())
          ~replace:(fun items -> with_tx_field P.TxInfo.inputs (U.DataList items)) base;
        let own_policy = match base with
          | U.Constr (_, [_; _; U.Constr (_, [policy])]) -> policy
          | _ -> assert_failure "minting ScriptInfo expected" in
        let required = match tx_field P.TxInfo.mint base with
          | U.Map pairs -> List.filter (fun (policy, _) -> policy = own_policy) pairs
          | _ -> assert_failure "mint Value expected" in
        bound ~label:"mint-policies" ~maximum:64 ~required
          ~filler:(fun i -> (bytes (String.make 27 'x' ^ String.make 1 (Char.chr i)), U.Map [bytes "other", number 1]))
          ~replace:(fun pairs -> with_tx_field P.TxInfo.mint (U.Map pairs)) base)
      else if not (String.starts_with ~prefix:"FC00/" route) then
        List.iter (fun id ->
          let context = positive id in
          bound ~label:(id ^ "/signatories") ~maximum:8
            ~required:(tx_field P.TxInfo.signatories context |> list_data)
            ~filler:(fun i -> bytes (String.make 27 'x' ^ String.make 1 (Char.chr i)))
            ~replace:(fun items -> with_tx_field P.TxInfo.signatories (U.DataList items)) context) ids;
      if String.starts_with ~prefix:"FC05/" route then (
        (* The census action-dispatch is port.abas. Its payment check is
           VALUE_PAID_TO_AT_LEAST, which has no author output cap.
           claim.abas still says UP TO 8; that cap is pinned in the A4G
           suite. Limit removal, 2026-10-14. *)
        bound ~label:"claim-outputs" ~maximum:8
          ~required:(tx_field P.TxInfo.outputs base |> list_data)
          ~filler:(fun _ -> F.data_teaching_txout ~address:(String.make 28 'x') ~lovelace:0 ())
          ~replace:(fun items -> with_tx_field P.TxInfo.outputs (U.DataList items)) base;
        check ~label:"Cancel-does-not-read-nine-outputs" ~expected:true
          (with_tx_field P.TxInfo.outputs (U.DataList (List.init 9 (fun _ ->
             F.data_teaching_txout ~address:(String.make 28 'x') ~lovelace:0 ())))
             (positive "fc05-cancel-accept")));
      assert_equal ~msg:(route ^ " retained artifact unchanged for every execution") retained (read path))
      (routes ()));
  assert_equal ~msg:"installed/direct identities" 10 !identities;
  assert_equal ~msg:"wrong-purpose executions" 50 !wrong_purpose;
  assert_equal ~msg:"source-purpose mutations" 10 !source_mutations;
  assert_equal ~msg:"dynamic bound executions" 52 !dynamic;
  Printf.printf "RB01 verified identities=%d dynamic=%d wrong-purpose=%d source-purpose=%d Cancel9=1\n%!"
    !identities !dynamic !wrong_purpose !source_mutations

let () = run_test_tt_main ("adabasic-rb01" >::: ["retained installed route matrix" >:: test_retained_route_matrix])
