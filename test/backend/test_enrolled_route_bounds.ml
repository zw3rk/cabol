open OUnit2
open Cabol_backend

module F = Residual_sc_fragment
module R = Enrolled_sc_fragment
module K = Cabol_kernel.Script_context
module Fixture = Cabol_kernel.Sc_fixture
module U = Cabol_uplc.Uplc_ast

let get = function
  | Ok value -> value
  | Error e -> assert_failure (F.error_code e ^ ": " ^ F.error_message e)

let site name =
  { F.stable_name = name;
    loc = { Cabol_common.Ast.filename = "enrolled-bounds";
            line_start = 1; line_end = 1; col_start = 0; col_end = 1 } }

let beneficiary = String.make 28 'b'
let other_signer = String.make 28 'o'
let authority = String.make 32 'a'
let policy = String.make 28 'p'

type walk = Signer | Threshold | Outputs | Inputs | Policies

let walk_name = function
  | Signer -> "signer" | Threshold -> "threshold" | Outputs -> "outputs"
  | Inputs -> "inputs" | Policies -> "policies"

let maximum = function Signer | Threshold | Outputs -> 8 | Inputs | Policies -> 64
let purpose = function Inputs | Policies -> K.Minting | _ -> K.Spending

(* Limit removal, 2026-10-14: the enrolled constructors apply no list
   maximum. The fragment call with the maximum omitted is the same walk.
   A missing match still rejects. *)
let fragment ~strict walk =
  let scope = get (F.make_scope "enrolled-bound-test") in
  let success = get (F.unit_success ~scope ~site:(site "finish")) in
  let bounds = R.bounds in
  match walk with
  | Signer ->
      let build =
        if strict then
          R.signer_present ~bounds ~overflow_site:(site "overflow")
            ~overflow_reject:"too many signers"
        else F.signer_present
      in
      get (build ~scope ~context_var:"ctx" ~pkh:(Bytes.of_string beneficiary)
        ~site:(site "signer") ~reject:"missing signer" ~success)
  | Threshold ->
      let build =
        if strict then R.bounded_authorized_signer_count_at_least ~bounds
        else F.bounded_authorized_signer_count_at_least ?max_signatories:None
      in
      get (build ~scope ~context_var:"ctx"
        ~authorized:[Bytes.of_string beneficiary] ~threshold:1
        ~loop_site:(site "loop") ~membership_site:(site "membership")
        ~sum_site:(site "sum") ~threshold_site:(site "threshold")
        ~overflow_site:(site "overflow") ~reject:"missing signer"
        ~overflow_reject:"too many signers" ~success)
  | Outputs ->
      let build =
        if strict then R.bounded_value_paid_to_at_least ~bounds
        else F.bounded_value_paid_to_at_least ?max_outputs:None
      in
      get (build ~scope ~context_var:"ctx"
        ~beneficiary_credential:(Bytes.of_string beneficiary) ~minimum:1
        ~loop_site:(site "loop") ~projection_site:(site "projection")
        ~filter_site:(site "filter") ~sum_site:(site "sum")
        ~threshold_site:(site "threshold") ~overflow_site:(site "overflow")
        ~reject:"underpaid" ~overflow_reject:"too many outputs" ~success)
  | Inputs ->
      let build =
        if strict then R.minting_authority_input_spent ~bounds
        else F.minting_authority_input_spent ?max_inputs:None
          ?ti_fields_var:None ?fail_term:None
      in
      get (build ~scope ~context_var:"ctx" ~tx_id:(Bytes.of_string authority)
        ~index:0 ~site:(site "authority") ~reject:"missing authority" ~success)
  | Policies ->
      let build =
        if strict then R.minting_exactly_one_token ~bounds
        else F.minting_exactly_one_token ?max_policies:None
          ?ti_fields_var:None ?fail_term:None
      in
      get (build ~scope ~context_var:"ctx" ~site:(site "mint")
        ~reject:"wrong mint" ~success)

let compile_term purpose body =
  let program = Cps_builder.program ~name:"enrolled-bounds" ~params:["ctx"] ~body () in
  let input : Backend_input.t =
    { program; source_files = []; field_strategy = Backend_input.No_fields;
      language_id = "bounds-test"; language_version = "1";
      purpose = Some purpose; source_map_locs = None }
  in
  let output = Compile.compile_from_cps (Backend_config.default ()) input in
  match output.artifacts with
  | Some artifact -> artifact
  | None -> assert_failure (String.concat "\n" (List.map Diagnostic.to_string output.diagnostics))

let compile ~strict walk = compile_term (purpose walk) (F.term (fragment ~strict walk))

let fixture ?(signatories = []) ?(output_addrs = []) ?(input_refs = [])
    ?(mint = U.Map []) purpose =
  let model =
    match purpose with
    | K.Minting -> Fixture.Minting
        { currency_symbol = policy; redeemer_int = 0; lovelace_have = 0;
          lovelace_need = 0 }
    | _ -> Fixture.Spending
        { tx_id = authority; out_index = 0; redeemer_int = 0;
          deadline_posix_ms = 1; lovelace_have = 0; lovelace_need = 0;
          datum_beneficiary = beneficiary }
  in
  Fixture.to_script_context_data ~signatories ~output_addrs ~input_refs ~mint model

let context walk count matching_index =
  let select yes no i = if i = matching_index then yes else no i in
  match walk with
  | Signer | Threshold ->
      fixture K.Spending ~signatories:(List.init count (select beneficiary (fun _ -> other_signer)))
  | Outputs ->
      fixture K.Spending ~output_addrs:(List.init count (select (beneficiary, 1) (fun _ -> other_signer, 0)))
  | Inputs ->
      fixture K.Minting ~input_refs:(List.init count (select (authority, 0) (fun i -> String.make 32 'z', i)))
  | Policies ->
      let entries = List.init count
        (select (policy, ["nft", 1])
          (fun i -> String.make 27 'z' ^ String.make 1 (Char.chr i), ["other", 1])) in
      fixture K.Minting ~mint:(Fixture.data_mint_value entries)

let accepts artifact context =
  match Eval_reference.evaluate_validator_with_data artifact context with
  | Eval_reference.Success (Eval_reference.VConst U.Unit) -> true
  | Eval_reference.Failure _ -> false
  | result -> assert_failure ("not a validator verdict: " ^ Eval_reference.string_of_outcome result)

let boundary_cases walk =
  let n = maximum walk in
  (* The old profile lengths stay as the probe sizes. Past that length the
     walk still accepts when the checked element is present. *)
  [ "at-bound-last", n, n - 1, true;
    "over-bound-last", n + 1, n, true;
    "early-success-over-bound-tail", n + 1, 0, true;
    "at-bound-no-match", n, -1, false ]

let boundary_tests walk =
  [walk_name walk ^ "/same-artifact-boundaries" >:: fun _ ->
    let artifact = compile ~strict:true walk in
    List.iter (fun (label, count, matched, expected) ->
      assert_equal ~msg:label ~printer:string_of_bool expected
        (accepts artifact (context walk count matched))) (boundary_cases walk)]

let mutation_test walk =
  walk_name walk ^ "/enrolled-reads-the-whole-list" >:: fun _ ->
    let enrolled = compile ~strict:true walk and omitted = compile ~strict:false walk in
    let n = maximum walk in
    (* Limit removal, 2026-10-14: enrolled and the omitted maximum agree.
       A long list with the checked element accepts. A list with no match
       rejects. *)
    List.iter (fun matched ->
      let context = context walk (n + 1) matched in
      assert_bool "omitted maximum accepts this valid fixture" (accepts omitted context);
      assert_bool "enrolled reads the whole list" (accepts enrolled context))
      [n; 0];
    let absent = context walk n (-1) in
    assert_bool "omitted maximum rejects a missing match" (not (accepts omitted absent));
    assert_bool "enrolled rejects a missing match" (not (accepts enrolled absent))

(* Exercise every strict overload, including live datum operands and contexts
   owned by the shared decoder. A wrapper that forgets its bound must fail the
   same N/N+1 observations as its standalone constant-operand counterpart. *)
let alternate_fragment walk ~in_context ~bound_operands =
  let scope = get (F.make_scope "enrolled-alternate") in
  let bounds = R.bounds in
  let success = get (F.unit_success ~scope ~site:(site "finish")) in
  let signer_bound pkh_var =
    R.signer_present_bound ~bounds ~scope ~context_var:"ctx" ~pkh_var
      ~site:(site "signer") ~overflow_site:(site "overflow")
      ~reject:"missing signer" ~overflow_reject:"too many signers" ~success
  in
  let paid build =
    build ~loop_site:(site "loop") ~projection_site:(site "projection")
      ~filter_site:(site "filter") ~sum_site:(site "sum")
      ~threshold_site:(site "threshold") ~overflow_site:(site "overflow")
      ~reject:"underpaid" ~overflow_reject:"too many outputs" ~success
  in
  let bind_field index element body =
    F.with_datum_field ~scope ~context_var:"ctx" ~index ~element
      ~site:(site ("datum-" ^ string_of_int index)) ~reject:"invalid datum" ~body
  in
  if not in_context then
    get (bind_field 0 F.Datum_bytes (fun beneficiary_var ->
      match walk with
      | Signer -> signer_bound beneficiary_var
      | Outputs -> bind_field 1 F.Datum_int (fun minimum_var ->
          paid (R.bounded_value_paid_to_at_least_bound ~bounds ~scope
            ~context_var:"ctx" ~beneficiary_var ~minimum_var))
      | _ -> assert_failure "unsupported bound-operand test"))
  else
    get (F.with_decoded_context ~purpose:F.Guard_spending ~scope
      ~context_var:"ctx" ~decoder_use_site:(site "decoder")
      ~stable_projection_site:None ~reject:"invalid context"
      ~body:(fun context ->
        let bound_body beneficiary_var minimum_var =
          match walk with
          | Signer -> R.signer_present_bound_in_context ~bounds ~context ~pkh_var:beneficiary_var
              ~site:(site "signer") ~reject:"missing signer" ~success ()
          | Outputs -> paid (R.bounded_value_paid_to_at_least_bound_in_context
              ~bounds ~context ~beneficiary_var ~minimum_var)
          | _ -> assert_failure "unsupported bound-context test"
        in
        if bound_operands then
          F.with_spending_datum_in_context ~context ~constr_tag:0 ~constr_arity:2
            ~site:(site "datum") ~reject:"invalid datum"
            ~body:(fun datum ->
              F.with_datum_field_in_decoded ~datum ~index:0 ~element:F.Datum_bytes
                ~site:(site "datum-key") ~reject:"invalid key"
                ~body:(fun beneficiary_var ->
                  F.with_datum_field_in_decoded ~datum ~index:1 ~element:F.Datum_int
                    ~site:(site "datum-minimum") ~reject:"invalid minimum"
                    ~body:(fun minimum_var -> bound_body beneficiary_var minimum_var)))
        else
          match walk with
          | Signer -> R.signer_present_in_context ~bounds ~context
              ~pkh:(Bytes.of_string beneficiary) ~site:(site "signer")
              ~reject:"missing signer" ~success ()
          | Outputs -> paid (R.bounded_value_paid_to_at_least_in_context
              ~bounds ~context ~beneficiary_credential:(Bytes.of_string beneficiary) ~minimum:1)
          | Threshold -> R.bounded_authorized_signer_count_at_least_in_context
              ~bounds ~context ~authorized:[Bytes.of_string beneficiary] ~threshold:1
              ~loop_site:(site "loop") ~membership_site:(site "membership")
              ~sum_site:(site "sum") ~threshold_site:(site "threshold")
              ~overflow_site:(site "overflow") ~reject:"missing signer"
              ~overflow_reject:"too many signers" ~success
          | _ -> assert_failure "unsupported decoded-context test"))

let alternate_tests =
  List.map (fun (walk, in_context, bound_operands) ->
    Printf.sprintf "%s/context=%b/operands=%b/same-artifact-boundaries"
      (walk_name walk) in_context bound_operands >:: fun _ ->
      let fragment = alternate_fragment walk ~in_context ~bound_operands in
      let artifact = compile_term K.Spending (F.term fragment) in
      List.iter (fun (label, count, matched, expected) ->
        assert_equal ~msg:label ~printer:string_of_bool expected
          (accepts artifact (context walk count matched))) (boundary_cases walk))
    [Signer, false, true; Signer, true, false; Signer, true, true;
     Threshold, true, false;
     Outputs, false, true; Outputs, true, false; Outputs, true, true]

let constr tag fields = U.Constr (Z.of_int tag, fields)
let replace_script_info info = function
  | U.Constr (tag, [tx; redeemer; _]) -> U.Constr (tag, [tx; redeemer; info])
  | _ -> assert_failure "invalid synthetic context"

(* Canonical V3 encodings, independently specified by PlutusLedgerApi:
   https://plutus.cardano.intersectmbo.org/haddock/master/plutus-ledger-api/src/PlutusLedgerApi.V3.Contexts.html
   Rewarding uses a PubKeyCredential; Certifying a pool retirement;
   Voting a StakePoolVoter; Proposing a zero-deposit InfoAction. *)
let canonical_fields purpose =
  let key = U.B (Bytes.of_string beneficiary) in
  let credential = constr 0 [key] in
  match purpose with
  | K.Minting -> [U.B (Bytes.of_string policy)]
  | K.Spending -> [constr 0 [U.B (Bytes.of_string authority); U.I Z.zero]; constr 1 []]
  | K.Rewarding -> [credential]
  | K.Certifying -> [U.I Z.zero; constr 8 [key; U.I Z.zero]]
  | K.Voting -> [constr 2 [key]]
  | K.Proposing -> [U.I Z.zero; constr 0 [U.I Z.zero; credential; constr 6 []]]

let expected_shapes =
  [K.Minting, 0, 1; K.Spending, 1, 2; K.Rewarding, 2, 1;
   K.Certifying, 3, 2; K.Voting, 4, 1; K.Proposing, 5, 2]

let purpose_artifact selected =
    let sp = Cps_builder.synthetic_span () in
    let body = Purpose_gate.gate_term ~sp ~context_var:"ctx"
      ~reject:"wrong purpose" ~purpose:(Purpose_gate.of_kernel_purpose selected)
      ~body:(Cps_builder.unit sp) in
    compile_term selected body

let purpose_test (selected, _, _) =
  K.purpose_to_string selected ^ "/all-purpose-shapes" >:: fun _ ->
    let artifact = purpose_artifact selected in
    List.iter (fun (actual, tag, arity) ->
      let fields = canonical_fields actual in
      assert_equal ~msg:"canonical inner fields have the advertised arity"
        arity (List.length fields);
      let run fields = accepts artifact
        (replace_script_info (constr tag fields) (fixture K.Spending)) in
      assert_equal ~printer:string_of_bool (K.purpose_equal selected actual) (run fields);
      assert_bool "short ScriptInfo must reject" (not (run (List.tl fields)));
      assert_bool "long ScriptInfo must reject" (not (run (fields @ [U.I Z.zero]))))
      R.purpose_shapes

(* A corrupted catalogue drives malformed or wrong-purpose ScriptInfo into
   the actual gate. The original matrix must pass before either mutant can
   count as detected; a host-only comparison of the catalogue is insufficient. *)
let catalogue_matrix_passes catalogue =
  List.for_all (fun (selected, _, _) ->
    let artifact = purpose_artifact selected in
    List.for_all (fun (actual, tag, arity) ->
      let canonical = canonical_fields actual in
      let fields = List.init arity (fun index ->
        if index < List.length canonical then List.nth canonical index else U.I Z.zero) in
      Bool.equal (K.purpose_equal selected actual)
        (accepts artifact (replace_script_info (constr tag fields) (fixture K.Spending))))
      catalogue) expected_shapes

let catalogue_mutant label mutate =
  label >:: fun _ ->
    assert_bool "canonical catalogue passes emitted gates"
      (catalogue_matrix_passes R.purpose_shapes);
    let mutated = List.map (fun (p, tag, arity) ->
      if K.purpose_equal p K.Minting then mutate (p, tag, arity) else p, tag, arity)
      R.purpose_shapes in
    assert_bool "catalogue mutant must fail the emitted-gate matrix"
      (not (catalogue_matrix_passes mutated))

let tests =
  [ "profile" >:: (fun _ ->
      assert_equal (8, 8, 64, 64)
        (R.bounds.max_signatories, R.bounds.max_outputs,
         R.bounds.max_inputs, R.bounds.max_policies));
    "canonical-purpose-catalogue" >:: (fun _ -> assert_equal expected_shapes R.purpose_shapes);
    "cancel-does-not-bound-unread-outputs" >:: (fun _ ->
      let artifact = compile ~strict:true Signer in
      assert_bool "valid signer-only cancel ignores nine outputs"
        (accepts artifact (fixture K.Spending ~signatories:[beneficiary]
          ~output_addrs:(List.init 9 (fun _ -> other_signer, 0))))) ]
  @ List.concat_map boundary_tests [Signer; Threshold; Outputs; Inputs; Policies]
  @ List.map mutation_test [Signer; Threshold; Outputs; Inputs; Policies]
  @ alternate_tests
  @ List.map purpose_test expected_shapes
  @ [catalogue_mutant "wrong-catalogue-tag-is-detected"
       (fun (p, tag, arity) -> p, tag + 1, arity);
     catalogue_mutant "wrong-catalogue-arity-is-detected"
       (fun (p, tag, arity) -> p, tag, arity + 1)]

let () = run_test_tt_main ("enrolled route bounds" >::: tests)
