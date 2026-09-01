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

module P = Cabol_common.Plutus_v3
module U = Cabol_uplc.Uplc_ast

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

let assert_reject arts label input =
  let outcome = Eval_reference.evaluate_validator_with_data arts input in
  assert_bool
    (Printf.sprintf "%s: expected rejection; got %s" label
       (Eval_reference.string_of_outcome outcome))
    (Eval_reference.is_failure outcome)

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

let test_enrolled_fc00_exact_context_boundary _ =
  let arts = compile_enrolled fc00_path in
  let accept = require_case (load_frozen ()) "fc00-accept" in
  match accept.input with
  | U.Constr
      ( context_tag,
        [ (U.Constr (txinfo_tag, txinfo_fields) as txinfo); redeemer;
          (U.Constr (script_info_tag, script_info_fields) as script_info) ] ) ->
      let context txinfo script_info =
        U.Constr (context_tag, [ txinfo; redeemer; script_info ])
      in
      let short = function
        | [] -> assert_failure "fc00-accept unexpectedly has an empty field list"
        | fields -> List.rev (List.tl (List.rev fields))
      in
      let fields = [ txinfo; redeemer; script_info ] in
      List.iter
        (fun (label, input) -> assert_reject arts label input)
        [ ("ScriptContext wrong tag", U.Constr (Z.succ context_tag, fields));
          ("ScriptContext short", U.Constr (context_tag, short fields));
          ("ScriptContext long", U.Constr (context_tag, fields @ [ U.I Z.zero ]));
          ("ScriptContext non-Constr", U.DataList fields);
          ( "TxInfo wrong tag",
            context (U.Constr (Z.succ txinfo_tag, txinfo_fields)) script_info );
          ( "TxInfo short",
            context (U.Constr (txinfo_tag, short txinfo_fields)) script_info );
          ( "TxInfo long",
            context
              (U.Constr (txinfo_tag, txinfo_fields @ [ U.I Z.zero ]))
              script_info );
          ("TxInfo non-Constr", context (U.DataList txinfo_fields) script_info);
          ( "ScriptInfo wrong tag",
            context txinfo (U.Constr (Z.of_int 99, script_info_fields)) );
          ( "ScriptInfo short",
            context txinfo
              (U.Constr (script_info_tag, short script_info_fields)) );
          ( "ScriptInfo long",
            context txinfo
              (U.Constr
                 (script_info_tag, script_info_fields @ [ U.I Z.zero ])) );
          ( "ScriptInfo non-Constr",
            context txinfo (U.DataList script_info_fields) ) ];
      let one_field = [ List.hd script_info_fields ] in
      List.iter
        (fun (label, tag, purpose_fields) ->
          assert_reject arts label
            (context txinfo (U.Constr (Z.of_int tag, purpose_fields))))
        [ ("Minting purpose", P.ScriptInfo.minting_tag, one_field);
          ("Rewarding purpose", P.ScriptInfo.rewarding_tag, one_field);
          ("Certifying purpose", P.ScriptInfo.certifying_tag, script_info_fields);
          ("Voting purpose", P.ScriptInfo.voting_tag, one_field);
          ("Proposing purpose", P.ScriptInfo.proposing_tag, script_info_fields) ]
  | _ -> assert_failure "fc00-accept is not the exact canonical Context shape"

let suite =
  "pascard-fc00-public-abi"
  >::: [ "enrolled public FC00 fail-closed on frozen ABI"
         >:: test_enrolled_fc00_public_abi_fail_closed;
         "enrolled public FC00 exact Context boundary"
         >:: test_enrolled_fc00_exact_context_boundary ]

let () = run_test_tt_main suite
