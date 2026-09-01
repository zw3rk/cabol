(* Red-first: enrolled FC00 through the public compile route must fail closed
   on the canonical Plutus V3 ScriptContext ABI.

   A valid Spending context still accepts. The exact frozen malformed consumed
   TxInfo or ScriptInfo field rejects. Wrong-purpose input rejects. The test
   compiles the enrolled public source and evaluates the frozen Data bytes;
   it does not change the vector or its approved outcome.

   Shape fail-closed is Residual_sc_pred.compile_accept_all (substrate, the
   explicit .mli). This frontend must not wrap a local decoder. Until that
   shared commit is integrated, the malformed-consumed-TxInfo assertion stays
   honestly RED. *)

open OUnit2
open Cabol_pascard
open Cabol_backend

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

let fc00_path =
  port_path "PASCARD_FC00_PORT"
    "examples/family/contracts/FC00-always-accept/pascard/port.pascard"

let frozen_path =
  port_path "PASCARD_FROZEN_SEMANTIC"
    "test/family/frozen_semantic_cases.json"

let compile_enrolled path =
  let source = read_file path in
  let out = Pascard.compile_source source in
  match out.Compile.artifacts with
  | None ->
      assert_failure
        (Printf.sprintf "%s: no artifact: %s" path
           (String.concat "; "
              (List.map Diagnostic.to_string out.diagnostics)))
  | Some arts ->
      assert_bool "enrolled FC00 is a residual validator"
        (arts.Backend_artifacts.residual_mode = Some Backend_artifacts.Residual);
      arts

type verdict = Accept | Reject

let load_frozen () = Family_frozen_data.load frozen_path

let all_cases (frozen : Family_frozen_data.frozen_cases) =
  frozen.semantic_cases @ frozen.abi_cases

let require_case frozen id =
  match
    List.find_opt
      (fun (c : Family_frozen_data.frozen_case) -> String.equal c.id id)
      (all_cases frozen)
  with
  | Some case -> case
  | None -> assert_failure ("frozen corpus has no case " ^ id)

let observe arts want (case : Family_frozen_data.frozen_case) =
  let outcome = Eval_reference.evaluate_validator_with_data arts case.input in
  let ok =
    match want with
    | Accept -> Eval_reference.is_unit_success outcome
    | Reject -> Eval_reference.is_failure outcome
  in
  if not ok then
    Printf.eprintf "FAIL %s → %s (want %s)\n%!" case.id
      (Eval_reference.string_of_outcome outcome)
      (match want with Accept -> "accept" | Reject -> "reject");
  ok

let test_enrolled_fc00_public_abi_fail_closed _ =
  let arts = compile_enrolled fc00_path in
  let frozen = load_frozen () in
  let accept = require_case frozen "fc00-accept" in
  let malformed =
    require_case frozen
      "abi-always-accept-malformed-consumed-txinfo-or-scriptinfo-field"
  in
  let wrong_purpose =
    require_case frozen "abi-always-accept-wrong-known-purpose"
  in
  assert_equal ~msg:"fc00-accept frozen expected" "success-unit" accept.expected;
  assert_equal ~msg:"malformed frozen expected" "validator-failure"
    malformed.expected;
  assert_equal ~msg:"wrong-purpose frozen expected" "validator-failure"
    wrong_purpose.expected;
  let ok_accept = observe arts Accept accept in
  let ok_malformed = observe arts Reject malformed in
  let ok_wrong = observe arts Reject wrong_purpose in
  assert_bool "valid Spending context still accepts" ok_accept;
  assert_bool
    "malformed consumed TxInfo or ScriptInfo field rejects" ok_malformed;
  assert_bool "wrong-purpose input rejects" ok_wrong

let suite =
  "pascard-fc00-public-abi"
  >::: [ "enrolled public FC00 fail-closed on frozen ABI"
         >:: test_enrolled_fc00_public_abi_fail_closed ]

let () = run_test_tt_main suite
