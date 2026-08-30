(** OX source-truth P0 — FC01/FC05 specialization must not bake policy
    operands the source reads from datum. *)

open OUnit2
open Cabol_backend
open Cabol_karda

module Eval = Eval_reference
module Types = Cabol_kernel.Types
module U = Cabol_uplc.Uplc_ast

let fc01_source =
  "credentials: credential' tx`outputs`address\n\
   matches: credentials = datum`beneficiary\n\
   selected: tx`outputs`value where matches\n\
   paid: +/ selected\n\
   paid_lovelace: lovelace' paid\n\
   paid_enough: paid_lovelace >= datum`amount\n\
   unlocked: tx`validity`from >= datum`deadline\n\
   claim_ok: paid_enough & unlocked\n\
   require[\"vesting claim failed\"] claim_ok"

let fc05_source =
  "credentials: credential' tx`outputs`address\n\
   matches: credentials = datum`beneficiary\n\
   selected: tx`outputs`value where matches\n\
   paid: +/ selected\n\
   paid_lovelace: lovelace' paid\n\
   beneficiary_signed: datum`beneficiary in tx`signatories\n\
   custodian_signed: datum`custodian in tx`signatories\n\
   paid_enough: paid_lovelace >= datum`amount\n\
   unlocked: tx`validity`from >= datum`deadline\n\
   claim_ok: beneficiary_signed & unlocked & paid_enough\n\
   claim_action: redeemer`action = \"CLAIM\"\n\
   cancel_action: redeemer`action = \"CANCEL\"\n\
   claim_selected: claim_action & claim_ok\n\
   cancel_selected: cancel_action & custodian_signed\n\
   authorized: claim_selected | cancel_selected\n\
   require[\"vault action unauthorized\"] authorized"

let pkh name = Types.Pub_key_hash.of_string name
let pkh_bytes name = Bytes.of_string name

let fc01_spec ~beneficiary ~minimum ~deadline =
  { Fc01_live.beneficiary = pkh beneficiary;
    minimum = Z.of_int minimum;
    deadline = Z.of_int deadline }

let fc05_spec ~beneficiary ~custodian ~minimum ~deadline =
  { Fc05_live.beneficiary = pkh beneficiary;
    custodian = pkh custodian;
    minimum = Z.of_int minimum;
    deadline = Z.of_int deadline }

let compile_fc01 ~path specialization =
  try
    Surface.compile_auto ~path ~fc01_specialization:specialization fc01_source
  with Invalid_argument message -> assert_failure ("FC01 compile: " ^ message)

let compile_fc05 ~path specialization =
  try
    Surface.compile_auto ~path ~fc05_specialization:specialization fc05_source
  with Invalid_argument message -> assert_failure ("FC05 compile: " ^ message)

let artifact_of label outcome =
  match outcome.Compile.artifacts with
  | Some artifact -> artifact
  | None ->
      assert_failure
        (label ^ " produced no artifact: "
        ^ String.concat "; "
            (List.map Diagnostic.to_string outcome.diagnostics))

let accepts arts ctx =
  Eval.is_unit_success (Eval.evaluate_validator_with_data arts ctx)

let rejects arts ctx = not (accepts arts ctx)

let spending_with_datum datum =
  U.Constr
    (Z.one,
     [ U.Constr (Z.zero, [ U.B (Bytes.of_string "ox-source-truth"); U.I Z.zero ]);
       U.Constr (Z.zero, [ datum ]) ])

let fc01_datum ~beneficiary ~amount ~deadline =
  U.Constr
    (Z.zero,
     [ U.B (pkh_bytes beneficiary); U.I (Z.of_int amount);
       U.I (Z.of_int deadline) ])

let fc05_datum ~beneficiary ~custodian ~amount ~deadline =
  U.Constr
    (Z.zero,
     [ U.B (pkh_bytes beneficiary); U.B (pkh_bytes custodian);
       U.I (Z.of_int amount); U.I (Z.of_int deadline) ])

let teaching_output address lovelace =
  Cabol_kernel.Sc_fixture.data_teaching_txout ~address ~lovelace ()

let signer_bytes name = U.B (pkh_bytes name)

let fc01_context ~beneficiary ~amount ~deadline ~pay_to ~pay_amount ~validity =
  let empty = U.DataList [] in
  let outputs = U.DataList [ teaching_output pay_to pay_amount ] in
  let valid =
    Cabol_kernel.Sc_fixture.data_teaching_valid_range ~lower:validity ()
  in
  let txinfo =
    U.Constr
      (Z.zero,
       [ empty; empty; outputs; U.I Z.zero; empty; empty; empty; valid; empty;
         empty; empty; empty; empty; empty; empty; empty ])
  in
  U.Constr
    (Z.zero,
     [ txinfo; U.I Z.zero;
       spending_with_datum (fc01_datum ~beneficiary ~amount ~deadline) ])

let fc05_context ~action ~beneficiary ~custodian ~amount ~deadline ~outputs
    ~signers ~validity =
  let empty = U.DataList [] in
  let valid =
    Cabol_kernel.Sc_fixture.data_teaching_valid_range ~lower:validity ()
  in
  let txinfo =
    U.Constr
      (Z.zero,
       [ empty; empty; U.DataList outputs; U.I Z.zero; empty; empty; empty;
         valid; U.DataList signers; empty; empty; empty; empty; empty; empty;
         empty ])
  in
  U.Constr
    (Z.zero,
     [ txinfo; U.I (Z.of_int action);
       spending_with_datum
         (fc05_datum ~beneficiary ~custodian ~amount ~deadline) ])

let test_fc01_specialization_independent_uplc _ =
  let spec_a =
    fc01_spec ~beneficiary:"ox-fc01-alice" ~minimum:5 ~deadline:10
  in
  let spec_b =
    fc01_spec ~beneficiary:"ox-fc01-bob" ~minimum:99 ~deadline:1000
  in
  let outcome_a = compile_fc01 ~path:"test/karda/ox-fc01-a.karda" spec_a in
  let arts_a = artifact_of "FC01 A" outcome_a in
  let arts_b =
    artifact_of "FC01 B"
      (compile_fc01 ~path:"test/karda/ox-fc01-b.karda" spec_b)
  in
  assert_equal ~msg:"FC01 UPLC must ignore specialization values"
    arts_a.uplc_text arts_b.uplc_text;
  assert_bool "FC01 must not emit KARD-W2401 once baking is gone"
    (not
       (List.exists
          (fun d -> d.Diagnostic.code = "KARD-W2401")
          outcome_a.diagnostics))

let test_fc01_datum_controls_verdict _ =
  let baked =
    fc01_spec ~beneficiary:"ox-fc01-baked" ~minimum:5 ~deadline:10
  in
  let arts =
    artifact_of "FC01 datum"
      (compile_fc01 ~path:"test/karda/ox-fc01-datum.karda" baked)
  in
  let accept =
    fc01_context ~beneficiary:"ox-fc01-live" ~amount:7 ~deadline:20
      ~pay_to:"ox-fc01-live" ~pay_amount:7 ~validity:20
  in
  let wrong_beneficiary =
    fc01_context ~beneficiary:"ox-fc01-other" ~amount:7 ~deadline:20
      ~pay_to:"ox-fc01-live" ~pay_amount:7 ~validity:20
  in
  let underpaid =
    fc01_context ~beneficiary:"ox-fc01-live" ~amount:7 ~deadline:20
      ~pay_to:"ox-fc01-live" ~pay_amount:6 ~validity:20
  in
  let too_early =
    fc01_context ~beneficiary:"ox-fc01-live" ~amount:7 ~deadline:20
      ~pay_to:"ox-fc01-live" ~pay_amount:7 ~validity:19
  in
  let baked_rescue =
    fc01_context ~beneficiary:"ox-fc01-other" ~amount:7 ~deadline:20
      ~pay_to:"ox-fc01-baked" ~pay_amount:7 ~validity:20
  in
  assert_bool "datum-matching claim accepts" (accepts arts accept);
  assert_bool "wrong datum beneficiary rejects" (rejects arts wrong_beneficiary);
  assert_bool "under datum amount rejects" (rejects arts underpaid);
  assert_bool "before datum deadline rejects" (rejects arts too_early);
  assert_bool "baked specialization payment does not override datum"
    (rejects arts baked_rescue)

let test_fc05_specialization_independent_uplc _ =
  let spec_a =
    fc05_spec ~beneficiary:"ox-fc05-ben-a" ~custodian:"ox-fc05-cus-a"
      ~minimum:5 ~deadline:10
  in
  let spec_b =
    fc05_spec ~beneficiary:"ox-fc05-ben-b" ~custodian:"ox-fc05-cus-b"
      ~minimum:50 ~deadline:999
  in
  let outcome_a = compile_fc05 ~path:"test/karda/ox-fc05-a.karda" spec_a in
  let arts_a = artifact_of "FC05 A" outcome_a in
  let arts_b =
    artifact_of "FC05 B"
      (compile_fc05 ~path:"test/karda/ox-fc05-b.karda" spec_b)
  in
  assert_equal ~msg:"FC05 UPLC must ignore specialization values"
    arts_a.uplc_text arts_b.uplc_text;
  assert_bool "FC05 must not emit KARD-W2450 once baking is gone"
    (not
       (List.exists
          (fun d -> d.Diagnostic.code = "KARD-W2450")
          outcome_a.diagnostics))

let test_fc05_datum_controls_claim_and_cancel _ =
  let baked =
    fc05_spec ~beneficiary:"ox-fc05-baked-ben" ~custodian:"ox-fc05-baked-cus"
      ~minimum:5 ~deadline:10
  in
  let arts =
    artifact_of "FC05 datum"
      (compile_fc05 ~path:"test/karda/ox-fc05-datum.karda" baked)
  in
  let ben = "ox-fc05-live-ben" in
  let cus = "ox-fc05-live-cus" in
  let claim_ok =
    fc05_context ~action:1 ~beneficiary:ben ~custodian:cus ~amount:7
      ~deadline:20
      ~outputs:[ teaching_output ben 7 ]
      ~signers:[ signer_bytes ben ] ~validity:20
  in
  let claim_wrong_ben =
    fc05_context ~action:1 ~beneficiary:"ox-fc05-other" ~custodian:cus
      ~amount:7 ~deadline:20
      ~outputs:[ teaching_output ben 7 ]
      ~signers:[ signer_bytes ben ] ~validity:20
  in
  let claim_underpaid =
    fc05_context ~action:1 ~beneficiary:ben ~custodian:cus ~amount:7
      ~deadline:20
      ~outputs:[ teaching_output ben 6 ]
      ~signers:[ signer_bytes ben ] ~validity:20
  in
  let claim_early =
    fc05_context ~action:1 ~beneficiary:ben ~custodian:cus ~amount:7
      ~deadline:20
      ~outputs:[ teaching_output ben 7 ]
      ~signers:[ signer_bytes ben ] ~validity:19
  in
  let cancel_ok =
    fc05_context ~action:2 ~beneficiary:ben ~custodian:cus ~amount:7
      ~deadline:20 ~outputs:[] ~signers:[ signer_bytes cus ] ~validity:0
  in
  let cancel_wrong_cus =
    fc05_context ~action:2 ~beneficiary:ben ~custodian:"ox-fc05-other-cus"
      ~amount:7 ~deadline:20 ~outputs:[] ~signers:[ signer_bytes cus ]
      ~validity:0
  in
  let cancel_ignores_claim_fields =
    fc05_context ~action:2 ~beneficiary:"ox-fc05-ignored-ben"
      ~custodian:cus ~amount:1 ~deadline:9999 ~outputs:[]
      ~signers:[ signer_bytes cus ] ~validity:0
  in
  let unknown_action =
    fc05_context ~action:99 ~beneficiary:ben ~custodian:cus ~amount:7
      ~deadline:20
      ~outputs:[ teaching_output ben 7 ]
      ~signers:[ signer_bytes ben ] ~validity:20
  in
  assert_bool "claim accepts live datum" (accepts arts claim_ok);
  assert_bool "claim rejects wrong datum beneficiary"
    (rejects arts claim_wrong_ben);
  assert_bool "claim rejects under datum minimum" (rejects arts claim_underpaid);
  assert_bool "claim rejects before datum deadline" (rejects arts claim_early);
  assert_bool "cancel accepts live custodian" (accepts arts cancel_ok);
  assert_bool "cancel rejects wrong datum custodian"
    (rejects arts cancel_wrong_cus);
  assert_bool "cancel ignores claim-only datum fields"
    (accepts arts cancel_ignores_claim_fields);
  assert_bool "unknown action rejects" (rejects arts unknown_action)

let suite =
  "ox-source-truth-p0"
  >::: [ "FC01 specialization-independent UPLC"
         >:: test_fc01_specialization_independent_uplc;
         "FC01 datum controls verdict" >:: test_fc01_datum_controls_verdict;
         "FC05 specialization-independent UPLC"
         >:: test_fc05_specialization_independent_uplc;
         "FC05 datum controls claim and cancel"
         >:: test_fc05_datum_controls_claim_and_cancel ]

let () = run_test_tt_main suite
