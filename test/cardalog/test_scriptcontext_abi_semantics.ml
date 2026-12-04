(* Public compile/eval of FC00 ABI fail-closed and explicit PKH bindings.

   Teaching atoms stay ordinary Horn constants. Frozen 28-byte credentials
   are introduced by quoted 56-hex facts or literals, then used as variables. *)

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

let fc01_claim_raw_atom =
  port_path "CARDALOG_FC01_CLAIM_RAW_ATOM"
    "test/cardalog/fixtures/fc01_claim_raw_atom.clog"

let fc01_claim_bound =
  port_path "CARDALOG_FC01_CLAIM_BOUND"
    "test/cardalog/fixtures/fc01_claim_bound.clog"

let fc01_refund_bound =
  port_path "CARDALOG_FC01_REFUND_BOUND"
    "test/cardalog/fixtures/fc01_refund_bound.clog"

let fc02_bound =
  port_path "CARDALOG_FC02_BOUND"
    "test/cardalog/fixtures/fc02_bound.clog"

let fc01_claim_alias_bound =
  port_path "CARDALOG_FC01_CLAIM_ALIAS_BOUND"
    "test/cardalog/fixtures/fc01_claim_alias_bound.clog"

let fc01_refund_alias_bound =
  port_path "CARDALOG_FC01_REFUND_ALIAS_BOUND"
    "test/cardalog/fixtures/fc01_refund_alias_bound.clog"

let frozen_path =
  port_path "CARDALOG_FROZEN_SEMANTIC" "test/family/frozen_semantic_cases.json"

let ben_hex = "82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b"
let attacker_hex = "865a8e2ab14d2dc3b6f68e244b03af75c9bdaa6e0d62b8ae57ca0458"

let write path contents =
  Out_channel.with_open_bin path (fun channel -> output_string channel contents)

let compile_path path =
  let source = read_file path in
  if Cabol_cardalog.Locked_surface.has_module_skeleton source then
    match Cabol_cardalog.Locked_lower.compile ~filename:path source with
    | Error error ->
        assert_failure
          (Printf.sprintf "%s: locked refuse %s: %s" path
             error.Cabol_cardalog.Locked_lower.code
             error.Cabol_cardalog.Locked_lower.message)
    | Ok lowered -> (
        match
          lowered.Cabol_cardalog.Locked_lower.outcome.Compile.artifacts
        with
        | None -> assert_failure (Printf.sprintf "%s: no artifact" path)
        | Some arts ->
            assert_bool "residual"
              (arts.Backend_artifacts.residual_mode
              = Some Backend_artifacts.Residual);
            arts)
  else
    let out =
      try M.compile ~name:path source
      with Invalid_argument message ->
        assert_failure (Printf.sprintf "%s: compile refused: %s" path message)
    in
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

let with_temp_source label source k =
  let path = Filename.temp_file ("cardalog-" ^ label ^ "-") ".clog" in
  write path source;
  Fun.protect
    ~finally:(fun () -> try Sys.remove path with Sys_error _ -> ())
    (fun () -> k path)

let compile_text label source = with_temp_source label source compile_path

let compile_refused label source =
  with_temp_source label source (fun path ->
      match
        try
          match (M.compile ~name:path source).Compile.artifacts with
          | Some _ -> `Compiled
          | None -> `No_artifact
        with Invalid_argument _ -> `Refused
      with
      | `Compiled -> assert_failure (label ^ " unexpectedly compiled")
      | `Refused | `No_artifact -> ())

let compile_located_refusal ~label ~code source =
  with_temp_source label source (fun path ->
      let out =
        try M.compile ~name:path source
        with Invalid_argument message ->
          assert_failure (label ^ ": expected located outcome, got " ^ message)
      in
      assert_equal ~msg:(label ^ " publishes no artifact") None
        out.Compile.artifacts;
      let codes =
        List.map (fun d -> d.Cabol_backend.Diagnostic.code) out.diagnostics
      in
      assert_bool
        (label ^ " expected " ^ code ^ ", got " ^ String.concat "," codes)
        (List.mem code codes);
      assert_bool (label ^ " diagnostic is located")
        (List.exists
           (fun d -> Option.is_some d.Cabol_backend.Diagnostic.primary)
           out.diagnostics))

let claim_body extras goals =
  Printf.sprintf
    "pred tx_signatory(payment_key_hash::out) is nondet.\n\
     pred tx_validity_lower(integer::out) is semidet.\n\
     %s\
     unlocked(Lower) :- %s tx_validity_lower(Lower), Lower >= 1000.\n"
    extras goals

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

(** FAM-2/LD-D4: the raw-atom claim is refused at check with the located
    CLOG-E2013 key error — the atom never reaches lowering, so it cannot
    become a hidden hash. *)
let test_raw_atom_claim_is_not_a_hidden_hash _ =
  compile_located_refusal ~label:"raw atom claim" ~code:"CLOG-E2013"
    (read_file fc01_claim_raw_atom)

let test_bound_fc01_claim_accepts _ =
  let arts = compile_path fc01_claim_bound in
  let frozen = Family_frozen_data.load frozen_path in
  let accept = case_by_id frozen.semantic_cases "fc01-claim-accept" in
  let early = case_by_id frozen.semantic_cases "fc01-claim-early" in
  observe ~want:Reject arts early.id early.input;
  observe ~want:Accept arts accept.id accept.input

let test_bound_fc01_refund_accepts _ =
  let arts = compile_path fc01_refund_bound in
  let frozen = Family_frozen_data.load frozen_path in
  let accept = case_by_id frozen.semantic_cases "fc01-refund-accept" in
  observe ~want:Accept arts accept.id accept.input

let test_bound_fc02_accepts _ =
  let arts = compile_path fc02_bound in
  let frozen = Family_frozen_data.load frozen_path in
  let accept = case_by_id frozen.semantic_cases "fc02-accept" in
  observe ~want:Accept arts accept.id accept.input

let test_alias_fc01_claim_accepts _ =
  let arts = compile_path fc01_claim_alias_bound in
  let frozen = Family_frozen_data.load frozen_path in
  let accept = case_by_id frozen.semantic_cases "fc01-claim-accept" in
  observe ~want:Accept arts accept.id accept.input

let test_alias_fc01_refund_accepts _ =
  let arts = compile_path fc01_refund_alias_bound in
  let frozen = Family_frozen_data.load frozen_path in
  let accept = case_by_id frozen.semantic_cases "fc01-refund-accept" in
  observe ~want:Accept arts accept.id accept.input

let test_unrelated_hex_string_fact_does_not_authorize _ =
  compile_refused "unrelated-hex-string"
    (claim_body
       (Printf.sprintf
          "pred decoy(string::in) is semidet.\n\
           pred unlocked(integer::out) is semidet.\n\
           decoy(\"%s\").\n"
          ben_hex)
       "decoy(Key), tx_signatory(Key),")

let test_mismatched_variable_does_not_compile _ =
  compile_refused "mismatched-variable"
    (claim_body
       (Printf.sprintf
          "pred payee(payment_key_hash::in) is semidet.\n\
           pred unlocked(integer::out) is semidet.\n\
           payee(\"%s\").\n"
          ben_hex)
       "payee(A), tx_signatory(B),")

let test_wrong_fact_type_does_not_compile _ =
  compile_refused "wrong-fact-type"
    (claim_body
       (Printf.sprintf
          "pred payee(string::in) is semidet.\n\
           pred unlocked(integer::out) is semidet.\n\
           payee(\"%s\").\n"
          ben_hex)
       "payee(Key), tx_signatory(Key),")

let test_wrong_fact_mode_does_not_compile _ =
  compile_refused "wrong-fact-mode"
    (claim_body
       (Printf.sprintf
          "pred payee(payment_key_hash::out) is semidet.\n\
           pred unlocked(integer::out) is semidet.\n\
           payee(\"%s\").\n"
          ben_hex)
       "payee(Key), tx_signatory(Key),")

let test_attacker_key_rejects_approved_accept _ =
  let arts =
    compile_text "attacker-key"
      (claim_body
         (Printf.sprintf
            "pred payee(payment_key_hash::in) is semidet.\n\
             pred unlocked(integer::out) is semidet.\n\
             payee(\"%s\").\n"
            attacker_hex)
         "payee(Key), tx_signatory(Key),")
  in
  let frozen = Family_frozen_data.load frozen_path in
  let accept = case_by_id frozen.semantic_cases "fc01-claim-accept" in
  observe ~want:Reject arts accept.id accept.input

let test_extra_pkh_fact_does_not_compile _ =
  compile_refused "extra-pkh-fact"
    (claim_body
       (Printf.sprintf
          "pred payee(payment_key_hash::in) is semidet.\n\
           pred other(payment_key_hash::in) is semidet.\n\
           pred unlocked(integer::out) is semidet.\n\
           payee(\"%s\").\n\
           other(\"%s\").\n"
          ben_hex attacker_hex)
       "payee(Key), tx_signatory(Key),")

let test_extra_rule_does_not_compile _ =
  compile_refused "extra-rule"
    (claim_body
       (Printf.sprintf
          "pred payee(payment_key_hash::in) is semidet.\n\
           pred unlocked(integer::out) is semidet.\n\
           pred extra(payment_key_hash::out) is semidet.\n\
           payee(\"%s\").\n\
           extra(X) :- tx_signatory(X).\n"
          ben_hex)
       "payee(Key), tx_signatory(Key),")

let malformed_56 = String.make 56 'Z'

let test_typed_malformed_56_key_is_located_refusal _ =
  compile_located_refusal ~label:"typed-malformed-56" ~code:"CLOG-E2013"
    (claim_body
       (Printf.sprintf
          "pred payee(payment_key_hash::in) is semidet.\n\
           pred unlocked(integer::out) is semidet.\n\
           payee(\"%s\").\n"
          malformed_56)
       "payee(Key), tx_signatory(Key),")

let narrowing_member key =
  Printf.sprintf
    ":- plutus(v3).\n\
     :- context(Ctx).\n\
     script(Ctx, spending(_Ref, just(D))),\n\
     datum(D, vesting_datum(_, Deadline)),\n\
     tx(Ctx, Tx),\n\
     signatories(Tx, Signers), member(%s, Signers),\n\
     validity_from(Tx, From), From >= Deadline.\n"
    key

let test_narrowing_malformed_56_member_is_located_refusal _ =
  (* Parse-time normalize refuses 56-nonhex before compile, so the owned
     code is CLOG-RESIDUAL-SC with a primary span — not the unlocated
     CLOG-SC-NARROW wrapper around Invalid_argument. *)
  compile_located_refusal ~label:"narrow-malformed-56" ~code:"CLOG-RESIDUAL-SC"
    (narrowing_member (Printf.sprintf "\"%s\"" malformed_56))

let test_narrowing_short_teaching_atom_still_compiles _ =
  let arts = compile_text "narrow-ben" (narrowing_member "ben") in
  ignore arts

let suite =
  "cardalog-scriptcontext-abi-semantics"
  >::: [
         "FC00 malformed consumed TxInfo/ScriptInfo field rejects"
         >:: test_fc00_malformed_consumed_field_rejects;
         "raw teaching atom is not a hidden family hash"
         >:: test_raw_atom_claim_is_not_a_hidden_hash;
         "bound FC01 claim approved accept accepts"
         >:: test_bound_fc01_claim_accepts;
         "bound FC01 refund approved accept accepts"
         >:: test_bound_fc01_refund_accepts;
         "typed FC02 unary PKH fact approved accept accepts"
         >:: test_bound_fc02_accepts;
         "aliased FC01 claim head/fact approved accept accepts"
         >:: test_alias_fc01_claim_accepts;
         "aliased FC01 refund head/fact approved accept accepts"
         >:: test_alias_fc01_refund_accepts;
         "unrelated hex string fact does not authorize"
         >:: test_unrelated_hex_string_fact_does_not_authorize;
         "mismatched fact/signatory variables do not compile"
         >:: test_mismatched_variable_does_not_compile;
         "wrong fact type does not compile" >:: test_wrong_fact_type_does_not_compile;
         "wrong fact mode does not compile" >:: test_wrong_fact_mode_does_not_compile;
         "attacker hex fact rejects approved accept"
         >:: test_attacker_key_rejects_approved_accept;
         "extra pkh hex fact does not compile"
         >:: test_extra_pkh_fact_does_not_compile;
         "extra rule does not compile" >:: test_extra_rule_does_not_compile;
         "typed 56-char non-hex signer is a located refusal"
         >:: test_typed_malformed_56_key_is_located_refusal;
         "narrowing 56-char non-hex member is a located refusal"
         >:: test_narrowing_malformed_56_member_is_located_refusal;
         "narrowing short teaching atom still compiles"
         >:: test_narrowing_short_teaching_atom_still_compiles;
       ]

let () = run_test_tt_main suite
