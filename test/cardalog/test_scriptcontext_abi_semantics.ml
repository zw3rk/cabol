(* RED: public CardaLog compile/eval of enrolled FC00 and FC01 claim.

   Frozen outcomes stay approved: the malformed consumed TxInfo/ScriptInfo
   ABI vector must reject, and fc01-claim-accept must accept. Controls that
   already match stay pinned. *)

open OUnit2
open Cabol_backend

module M = Cabol_cardalog.Surface

let read_file path = In_channel.with_open_text path In_channel.input_all

let port_path env_var rel =
  match Sys.getenv_opt env_var with
  | Some path when Sys.file_exists path -> path
  | _ ->
      let from_cwd = Filename.concat (Sys.getcwd ()) rel in
      if Sys.file_exists from_cwd then from_cwd
      else
        Filename.concat
          (Filename.dirname Sys.argv.(0))
          (Filename.concat "../../../../" rel)

let fc00_port =
  port_path "CARDALOG_FC00_PORT"
    "examples/family/contracts/FC00-always-accept/cardalog/port.clog"

let fc01_claim_port =
  port_path "CARDALOG_FC01_CLAIM"
    "examples/family/contracts/FC01-vesting/cardalog/claim.clog"

let frozen_path =
  port_path "CARDALOG_FROZEN_SEMANTIC" "test/family/frozen_semantic_cases.json"

let compile_path path =
  let source = read_file path in
  let out = M.compile ~name:path source in
  match out.Compile.artifacts with
  | None ->
      assert_failure
        (Printf.sprintf "%s: no artifact: %s" path
           (String.concat "; "
              (List.map Diagnostic.to_string out.diagnostics)))
  | Some arts ->
      assert_bool "residual"
        (arts.Backend_artifacts.residual_mode = Some Backend_artifacts.Residual);
      arts

type verdict = Accept | Reject

let observe ~want arts case_id input =
  let outcome = Eval_reference.evaluate_validator_with_data arts input in
  let ok =
    match want with
    | Accept -> Eval_reference.is_unit_success outcome
    | Reject -> Eval_reference.is_failure outcome
  in
  if not ok then
    Printf.eprintf "FAIL %s → %s (want %s)\n%!" case_id
      (Eval_reference.string_of_outcome outcome)
      (match want with Accept -> "accept" | Reject -> "reject");
  assert_bool
    (Printf.sprintf "%s wanted %s, observed %s" case_id
       (match want with Accept -> "accept" | Reject -> "reject")
       (Eval_reference.string_of_outcome outcome))
    ok

let case_by_id cases id =
  match
    List.find_opt
      (fun (c : Family_frozen_data.frozen_case) -> String.equal c.id id)
      cases
  with
  | Some c -> c
  | None -> assert_failure ("missing frozen case " ^ id)

let test_fc00_malformed_consumed_field_rejects _ =
  let arts = compile_path fc00_port in
  let frozen = Family_frozen_data.load frozen_path in
  let accept = case_by_id frozen.semantic_cases "fc00-accept" in
  let malformed =
    case_by_id frozen.abi_cases
      "abi-always-accept-malformed-consumed-txinfo-or-scriptinfo-field"
  in
  observe ~want:Accept arts accept.id accept.input;
  observe ~want:Reject arts malformed.id malformed.input

let test_fc01_claim_accept_accepts _ =
  let arts = compile_path fc01_claim_port in
  let frozen = Family_frozen_data.load frozen_path in
  let accept = case_by_id frozen.semantic_cases "fc01-claim-accept" in
  let early = case_by_id frozen.semantic_cases "fc01-claim-early" in
  observe ~want:Reject arts early.id early.input;
  observe ~want:Accept arts accept.id accept.input

let suite =
  "cardalog-scriptcontext-abi-semantics"
  >::: [
         "FC00 malformed consumed TxInfo/ScriptInfo field rejects"
         >:: test_fc00_malformed_consumed_field_rejects;
         "FC01 claim approved accept accepts"
         >:: test_fc01_claim_accept_accepts;
       ]

let () = run_test_tt_main suite
