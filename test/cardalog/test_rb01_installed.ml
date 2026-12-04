open OUnit2
open Public_compile_test_support
open Cabol_uplc.Uplc_ast
module E = Cabol_backend.Eval_reference
module Layout = Cabol_kernel.Script_context.Layout

let frozen = Family_frozen_data.load
  (Filename.concat project_root "test/family/frozen_semantic_cases.json")
let input id = (List.find (fun (c : Family_frozen_data.frozen_case) -> c.id = id)
  frozen.semantic_cases).input

let routes = [
  "FC00/always-accept", ["fc00-accept"];
  "FC01/claim", ["fc01-claim-accept"];
  "FC01/port", ["fc01-claim-accept"];
  "FC01/refund", ["fc01-refund-accept"];
  "FC02/hello-owner", ["fc02-accept"];
  "FC03/multisig-threshold", ["fc03-accept"];
  "FC04/nft-mint-one-shot", ["fc04-accept"];
  "FC05/vault-claim-cancel", ["fc05-claim-accept"; "fc05-cancel-accept"];
  "FC06/htlc-hashlock", ["fc06-claim-accept"; "fc06-refund-accept"];
  "FC07/gift-simple", ["fc07-accept"]]

let tx_field index = function
  | Constr (_, [Constr (_, fields); _; _]) -> List.nth fields index
  | _ -> assert_failure "canonical ScriptContext"
let replace_at index value fields = List.mapi (fun i old -> if i=index then value else old) fields
let with_tx_field index value = function
  | Constr (tag, [Constr (tx_tag, fields); redeemer; info]) ->
      Constr (tag, [Constr (tx_tag, replace_at index value fields); redeemer; info])
  | _ -> assert_failure "canonical ScriptContext"
let with_info info = function
  | Constr (tag, [tx; redeemer; _]) -> Constr (tag, [tx; redeemer; info])
  | _ -> assert_failure "canonical ScriptContext"
let list = function DataList values -> values | _ -> assert_failure "ledger list"
let map = function Map values -> values | _ -> assert_failure "ledger map"

let check label expected program data =
  let result = E.run_applied program [Data data] in
  Printf.printf "%s: expected=%s actual=%s\n%!" label
    (if expected then "accept" else "reject") (E.string_of_outcome result);
  assert_bool (label ^ ": " ^ E.string_of_outcome result)
    (if expected then E.is_unit_success result else E.is_failure result)

let signers program id =
  let data = input id in
  let index = Layout.TxInfo.signatories in
  let required = list (tx_field index data) in
  let filler = B (Bytes.make 28 '\238') in
  let set values = with_tx_field index (DataList values) data in
  let late n = List.init (n - List.length required) (fun _ -> filler) @ required in
  check (id ^ " missing needed signer") false program (set []);
  check (id ^ " last signer is necessary") false program
    (set (List.filteri (fun i _ -> i < List.length required - 1) required));
  check (id ^ " S8 needed last") true program (set (late 8));
  (* Limit removal, 2026-10-14: nine signers are not a length reject. *)
  check (id ^ " S9 needed last") true program (set (late 9));
  check (id ^ " S9 early success") true program
    (set (required @ List.init (9 - List.length required) (fun _ -> filler)))

let check_outputs program =
  let claim = input "fc05-claim-accept" in
  let required = list (tx_field Layout.TxInfo.outputs claim) in
  let filler = match List.hd required with
    | Constr (tag, address :: _value :: rest) ->
        Constr (tag, address :: Map [B Bytes.empty, Map [B Bytes.empty, I Z.zero]] :: rest)
    | _ -> assert_failure "canonical output" in
  let set data values = with_tx_field Layout.TxInfo.outputs (DataList values) data in
  let late n = List.init (n - List.length required) (fun _ -> filler) @ required in
  check "Claim O8 needed last" true program (set claim (late 8));
  (* Limit removal, 2026-10-14: nine outputs are not a length reject. *)
  check "Claim O9 needed last" true program (set claim (late 9));
  check "Claim O9 early success" true program
    (set claim (required @ List.init (9 - List.length required) (fun _ -> filler)));
  check "Cancel nine outputs are not inspected" true program
    (set (input "fc05-cancel-accept") (List.init 9 (fun _ -> filler)))

let mint program =
  let data = input "fc04-accept" in
  let needed = List.hd (list (tx_field Layout.TxInfo.inputs data)) in
  let unrelated i = match needed with
    | Constr (tag, Constr (ref_tag, _id :: ref_rest) :: rest) ->
        Constr (tag, Constr (ref_tag, B (Bytes.init 32 (fun j -> if j = 31 then Char.chr i else '\238')) :: ref_rest) :: rest)
    | _ -> assert_failure "canonical input" in
  let set_inputs values = with_tx_field Layout.TxInfo.inputs (DataList values) data in
  check "I64 authority last" true program (set_inputs (List.init 63 unrelated @ [needed]));
  (* Limit removal, 2026-10-14: 65 inputs are not a length reject. *)
  check "I65 authority last" true program (set_inputs (List.init 64 unrelated @ [needed]));
  check "I65 early authority" true program (set_inputs (needed :: List.init 64 unrelated));
  let policy = match data with
    | Constr (_, [_; _; Constr (_, [policy])]) -> policy
    | _ -> assert_failure "canonical Minting purpose" in
  let needed = List.find (fun (key, _) -> key = policy)
    (map (tx_field Layout.TxInfo.mint data)) in
  let unrelated i = B (Bytes.make 28 (Char.chr (i+2))), Map [B (Bytes.of_string "other"), I Z.one] in
  let set_policies values = with_tx_field Layout.TxInfo.mint (Map values) data in
  check "P64 policy last" true program (set_policies (List.init 63 unrelated @ [needed]));
  (* Limit removal, 2026-10-14: 65 policies are not a length reject. *)
  check "P65 policy last" true program (set_policies (List.init 64 unrelated @ [needed]));
  check "P65 early policy" true program (set_policies (needed :: List.init 64 unrelated))

let evidence_root = match Sys.getenv_opt "CARDALOG_RB01_EVIDENCE" with
  | Some path -> path
  | None -> let p = Filename.temp_file "cardalog-rb01-retained-" "" in
      Sys.remove p; Unix.mkdir p 0o700; p

(* Same canonical V3 payloads as the controller substrate gate: PubKey
   credential, pool retirement, StakePoolVoter, and InfoAction proposal. *)
let canonical_info selected_purpose tag =
  let open Cabol_kernel.Script_context in
  let c tag fields = Constr (Z.of_int tag, fields) in
  let key = B (Bytes.make 28 '\238') in
  let credential = c 0 [key] in
  let fields = match selected_purpose with
    | Minting -> [key]
    | Spending -> [c 0 [B (Bytes.make 32 '\238'); I Z.zero]; c 1 []]
    | Rewarding -> [credential]
    | Certifying -> [I Z.zero; c 8 [key; I Z.zero]]
    | Voting -> [c 2 [key]]
    | Proposing -> [I Z.zero; c 0 [I Z.zero; credential; c 6 []]] in
  c tag fields

let test_route index (route, cases) _ =
  let root = Filename.concat evidence_root (Printf.sprintf "%02d" index) in
  if not (Sys.file_exists root) then Unix.mkdir root 0o700;
  let source = route_source route in
  let output = outputs root in
  let direct = match Cabol_cardalog.Cardalog_tooling.compile_public_structured
    ~input_file:source ~output_file:output.pretty with
    | Ok artifact -> artifact
    | Error e -> assert_failure (Cabol_cardalog.Cardalog_tooling.format_compile_failure e) in
  let result = run_compile ~source output in
  assert_equal ~msg:result.stderr 0 result.status;
  assert_equal ~msg:"installed/direct pretty identity" direct.uplc_text (read output.pretty);
  assert_equal ~msg:"installed/direct compact identity" direct.compact_uplc (read output.compact);
  assert_equal ~msg:"installed/direct map identity" direct.source_map (read output.source_map);
  assert_equal ~msg:"installed/direct fingerprint identity" direct.build_fingerprint
    (String.trim (read output.fingerprint));
  let program = Retained_uplc.program (read output.compact) in
  List.iter (fun id -> check id true program (input id)) cases;
  let selected = if String.starts_with ~prefix:"FC04/" route then 0 else 1 in
  Cabol_backend.Enrolled_sc_fragment.purpose_shapes |> List.iter (fun (purpose, tag, arity) ->
    if tag <> selected then
      let info = canonical_info purpose tag in
      assert_equal arity (match info with Constr (_, fields) -> List.length fields | _ -> 0);
      check (route ^ " wrong purpose " ^ string_of_int tag) false program
        (with_info info (input (List.hd cases))));
  (* A conflicting source purpose cannot borrow this route's retained body. *)
  let mutated = Filename.concat root "wrong-purpose.clog" in
  write mutated (read source ^ "\n:- purpose(" ^
    (if selected = 0 then "spending" else "minting") ^ ").\n");
  (match Cabol_cardalog.Cardalog_tooling.compile_public_structured
    ~input_file:mutated ~output_file:(mutated ^ ".uplc") with
   | Error _ -> ()
   | Ok _ -> assert_failure (route ^ " accepted a conflicting source purpose"));
  (* Keep the enrolled basename but replace the body with a valid source of
     the opposite purpose. This positive twin proves that the source, rather
     than the route name or the previous artifact, owns the emitted gate. *)
  let changed_root = Filename.concat root "changed-purpose" in
  if not (Sys.file_exists changed_root) then Unix.mkdir changed_root 0o700;
  let changed_source = Filename.concat changed_root (Filename.basename source) in
  let opposite_route, opposite_case = if selected = 0 then
    "FC00/always-accept", "fc00-accept"
    else "FC04/nft-mint-one-shot", "fc04-accept" in
  write changed_source (read (route_source opposite_route));
  let changed_output = outputs changed_root in
  let changed_direct = match Cabol_cardalog.Cardalog_tooling.compile_public_structured
    ~input_file:changed_source ~output_file:changed_output.pretty with
    | Ok artifact -> artifact
    | Error e -> assert_failure (Cabol_cardalog.Cardalog_tooling.format_compile_failure e) in
  let result = run_compile ~source:changed_source changed_output in
  assert_equal ~msg:result.stderr 0 result.status;
  assert_equal ~msg:"changed source installed/direct identity" changed_direct.compact_uplc
    (read changed_output.compact);
  let changed_program = Retained_uplc.program (read changed_output.compact) in
  check (route ^ " changed source selects opposite purpose") true changed_program
    (input opposite_case);
  check (route ^ " changed source rejects original purpose") false changed_program
    (input (List.hd cases));
  if selected = 0 then mint program
  else if not (String.starts_with ~prefix:"FC00/" route) then
    List.iter (signers program) cases;
  if String.starts_with ~prefix:"FC05/" route then check_outputs program

let () =
  assert_equal ~msg:"exact enrolled matrix" (List.map fst enrolled_sources |> List.sort compare)
    (List.map fst routes |> List.sort compare);
  Printf.printf "Retained RB01 artifacts: %s\n%!" evidence_root;
  run_test_tt_main ("RB01 installed" >::: List.mapi
    (fun i ((route, _) as row) -> route >:: test_route i row) routes)
