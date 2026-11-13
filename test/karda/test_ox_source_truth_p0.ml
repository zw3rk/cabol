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

let includes text part =
  let n = String.length part in
  if n = 0 then true
  else
    let rec loop i =
      i + n <= String.length text
      && (String.sub text i n = part || loop (i + 1))
    in
    loop 0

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

(* OX-A02 / WO-OX-KARDA-SOURCE-TRUTH-P0: Cancel needs the same four-field Just
   datum envelope as Claim. The controller native-identity Cancel vector still
   supplies datum=None (pre-source-truth); do not weaken Karda to accept that.
   This pin uses Fc05_live with the family harness identities. *)
let test_fc05_cancel_requires_four_field_datum _ =
  let module L05 = Fc05_live in
  let specialization =
    { L05.beneficiary = Types.Pub_key_hash.of_string "fc05-live-beneficiary";
      custodian = Types.Pub_key_hash.of_string "fc05-live-custodian";
      minimum = Z.of_int 5;
      deadline = Z.of_int 10 }
  in
  let plan =
    match
      L05.lower_source ~path:"ox-a02-fc05.karda"
        ~output_guard_id:"fc05-live-outputs" ~signer_guard_id:"fc05-live-signers"
        ~output_maximum:(Z.of_int 8) ~signer_maximum:(Z.of_int 8)
        ~specialization fc05_source
    with
    | Ok plan -> plan
    | Error error -> assert_failure (L05.string_of_error error)
  in
  let compiled =
    match L05.compile plan with
    | Ok compiled -> compiled
    | Error error -> assert_failure (L05.string_of_error error)
  in
  let beneficiary = "fc05-live-beneficiary" in
  let custodian = "fc05-live-custodian" in
  let teaching_datum =
    U.Constr
      ( Z.zero,
        [ U.B (Bytes.of_string beneficiary);
          U.B (Bytes.of_string custodian);
          U.I specialization.minimum;
          U.I (Z.of_int 10) ] )
  in
  let empty = U.DataList [] in
  let context ~datum ~action_tag ~signers =
    let script_info =
      let maybe =
        match datum with
        | None ->
            U.Constr
              (Z.of_int Cabol_common.Plutus_v3.Maybe.nothing_tag, [])
        | Some d ->
            U.Constr
              (Z.of_int Cabol_common.Plutus_v3.Maybe.just_tag, [ d ])
      in
      U.Constr
        ( Z.of_int Cabol_common.Plutus_v3.ScriptInfo.spending_tag,
          [ U.Constr
              ( Z.zero,
                [ U.B (Bytes.of_string "ox-a02-cancel"); U.I Z.zero ] );
            maybe ] )
    in
    let txinfo =
      U.Constr
        ( Z.zero,
          [ empty; empty; empty; empty; empty; empty; empty;
            Cabol_kernel.Sc_fixture.data_teaching_valid_range ~lower:0 ();
            U.DataList signers; empty; empty; empty; empty; empty; empty;
            empty ] )
    in
    U.Constr (Z.zero, [ txinfo; action_tag; script_info ])
  in
  let cancel_with_datum =
    context ~datum:(Some teaching_datum) ~action_tag:(U.I (Z.of_int 2))
      ~signers:[ U.B (Bytes.of_string custodian) ]
  in
  let cancel_without_datum =
    context ~datum:None ~action_tag:(U.I (Z.of_int 2))
      ~signers:[ U.B (Bytes.of_string custodian) ]
  in
  assert_bool "OX-A02 Cancel accepts with four-field Just datum"
    (Eval.is_unit_success (L05.evaluate compiled cancel_with_datum));
  assert_bool "OX-A02 Cancel fails closed on Nothing datum"
    (not (Eval.is_unit_success (L05.evaluate compiled cancel_without_datum)))

(* —— Retained requirement 3: checked source operand mutation —— *)

let test_checked_source_operand_mutation _ =
  let specialization =
    fc01_spec ~beneficiary:"ox-mutate-ben" ~minimum:5 ~deadline:10
  in
  let baseline =
    artifact_of "FC01 baseline"
      (compile_fc01 ~path:"test/karda/ox-fc01-mutate-base.karda" specialization)
  in
  (* Checked operand mutation: literalize the datum amount comparison. *)
  let mutated_source =
    "credentials: credential' tx`outputs`address\n\
     matches: credentials = datum`beneficiary\n\
     selected: tx`outputs`value where matches\n\
     paid: +/ selected\n\
     paid_lovelace: lovelace' paid\n\
     paid_enough: paid_lovelace >= 5\n\
     unlocked: tx`validity`from >= datum`deadline\n\
     claim_ok: paid_enough & unlocked\n\
     require[\"vesting claim failed\"] claim_ok"
  in
  (match
     try
       Ok
         (Surface.compile_auto ~path:"test/karda/ox-fc01-mutate.karda"
            ~fc01_specialization:specialization mutated_source)
     with Invalid_argument message -> Error message
   with
   | Ok outcome ->
       (match outcome.Compile.artifacts with
        | Some arts ->
            assert_bool "checked operand mutation changes UPLC"
              (not (String.equal baseline.uplc_text arts.uplc_text))
        | None ->
            let errors =
              List.filter
                (fun d -> d.Diagnostic.severity = Diagnostic.Error)
                outcome.diagnostics
            in
            (match errors with
             | [ diag ] ->
                 assert_equal ~msg:"unsupported mutation code" "KARD-E2213"
                   diag.Diagnostic.code
             | _ ->
                 assert_failure
                   "unsupported mutation must emit exactly one KARD-E2213"))
   | Error message ->
       assert_bool
         ("mutation fail-closed with owned code; message=[" ^ message ^ "]")
         (includes message "KARD-E2213" || includes message "KARD-E2001"
         || includes message "KARD-E2400");
       assert_bool "mutation has no vector fallback"
         (not (includes (String.lowercase_ascii message) "karda vector")));
  (* Path-only mutation must not select semantics. *)
  let renamed =
    artifact_of "FC01 rename"
      (compile_fc01 ~path:"test/karda/ox-fc01-other-name.karda" specialization)
  in
  assert_equal ~msg:"path must not select FC01 semantics" baseline.uplc_text
    renamed.uplc_text;
  (* compile_auto ~name-only mutation must not select semantics. *)
  let named =
    try
      Surface.compile_auto ~name:"ox-fc01-alt-surface-name"
        ~path:"test/karda/ox-fc01-mutate-base.karda"
        ~fc01_specialization:specialization fc01_source
    with Invalid_argument message ->
      assert_failure ("~name compile: " ^ message)
  in
  assert_equal ~msg:"~name must not select FC01 semantics" baseline.uplc_text
    (artifact_of "FC01 name" named).uplc_text;
  (* Source binding-name mutation: rename a plan-significant binder. *)
  let binding_renamed_source =
    "credentials: credential' tx`outputs`address\n\
     matches: credentials = datum`beneficiary\n\
     selected: tx`outputs`value where matches\n\
     paid: +/ selected\n\
     paid_lovelace: lovelace' paid\n\
     paid_enough: paid_lovelace >= datum`minimum\n\
     unlocked: tx`validity`from >= datum`deadline\n\
     claim_ok: paid_enough & unlocked\n\
     require[\"vesting claim failed\"] claim_ok"
  in
  (match
     try
       Ok
         (Surface.compile_auto ~path:"test/karda/ox-fc01-bind-rename.karda"
            ~fc01_specialization:specialization binding_renamed_source)
     with Invalid_argument message -> Error message
   with
   | Ok outcome ->
       (match outcome.Compile.artifacts with
        | Some arts ->
            assert_bool "binding-name mutation changes UPLC"
              (not (String.equal baseline.uplc_text arts.uplc_text))
        | None ->
            assert_bool "binding-name mutation located owned refuse"
              (List.exists
                 (fun d ->
                   d.Diagnostic.severity = Diagnostic.Error
                   && String.length d.Diagnostic.code >= 6
                   && String.sub d.Diagnostic.code 0 6 = "KARD-E")
                 outcome.diagnostics))
   | Error message ->
       assert_bool "binding-name mutation owned refuse"
         (includes message "KARD-E");
       assert_bool "binding-name mutation no vector fallback"
         (not (includes (String.lowercase_ascii message) "karda vector")));
  let commented =
    try
      Surface.compile_auto ~path:"test/karda/ox-fc01-comment.karda"
        ~fc01_specialization:specialization
        ("% comment only\n" ^ fc01_source)
    with Invalid_argument message ->
      assert_failure ("commented compile: " ^ message)
  in
  assert_equal ~msg:"comment must not select FC01 semantics" baseline.uplc_text
    (artifact_of "FC01 comment" commented).uplc_text

(* —— Retained requirement 4: owned errors final —— *)

let karda_exe =
  let path = Ox_cli_path_source_truth.path in
  if not (Sys.file_exists path) then
    failwith ("ox-source-truth: missing CLI build dep: " ^ path);
  path

let write_file path text =
  let oc = open_out_bin path in
  Fun.protect ~finally:(fun () -> close_out_noerr oc) (fun () ->
      output_string oc text)

let read_file path =
  let ic = open_in_bin path in
  Fun.protect ~finally:(fun () -> close_in_noerr ic) (fun () ->
      really_input_string ic (in_channel_length ic))

let remove path = try Sys.remove path with _ -> ()

let test_shared_signer_named_binding _ =
  (* Portfolio fc03_a1 is decode_hex_exact → 28 bytes. Authorizing the
     56-character ASCII spelling of the hex is a false-positive exact-key
     gate: the readable source keeps quoted hex on [ben], but lowering must
     embed the PaymentKeyHash bytes. *)
  let path =
    match Sys.getenv_opt "KARDA_SHARED_SIGNER" with
    | Some path -> path
    | None -> Filename.concat (Sys.getcwd ()) "examples/karda/shared_signer.karda"
  in
  let source = read_file path in
  let shared_key_hex =
    "070aaad364e0aa33e3fd51816ccb04f9162489064a9e378ea5afcbf3"
  in
  let shared_key_bytes =
    match Residual_line_dsl.decode_hex shared_key_hex with
    | Some bytes -> Bytes.to_string bytes
    | None -> assert_failure "shared key hex is invalid"
  in
  assert_equal ~printer:string_of_int 28 (String.length shared_key_bytes);
  assert_bool "shared key has readable ben binding"
    (includes source ("ben: \"" ^ shared_key_hex ^ "\""));
  assert_bool "authorized list uses ben binding"
    (includes source "authorized: [ben]");
  assert_bool "old raw ben literal is retired"
    (not (includes source "authorized: [\"ben\"]"));
  (match Syntax.parse source with
   | Ok
       ({ Syntax.node = Syntax.Binding ben_binding; _ }
        :: { Syntax.node = Syntax.Binding authorized_binding; _ } :: _) ->
       assert_equal ~printer:Fun.id "ben" ben_binding.Syntax.name.node;
       (match ben_binding.Syntax.value.node with
        | Syntax.String_literal value ->
            assert_equal ~printer:Fun.id shared_key_hex value
        | _ -> assert_failure "ben must bind the shared key string literal");
       (match authorized_binding.Syntax.value.node with
        | Syntax.Array_literal
            [ { Syntax.node = Syntax.Name name; _ } ] ->
            assert_equal ~printer:Fun.id "ben" name
        | _ -> assert_failure "authorized must contain the ben name")
   | Ok _ -> assert_failure "shared signer must start with ben and authorized"
   | Error error -> assert_failure (Syntax.string_of_parse_error error));
  let artifact =
    artifact_of "shared signer named binding"
      (Surface.compile_auto ~path source)
  in
  let context signer =
    Cabol_kernel.Sc_fixture.to_script_context_data ~signatories:[ signer ]
      (Cabol_kernel.Sc_fixture.Spending
         { tx_id = "shared-signer";
           out_index = 0;
           redeemer_int = 0;
           deadline_posix_ms = 0;
           lovelace_have = 0;
           lovelace_need = 0;
           datum_beneficiary = "" })
  in
  assert_bool "decoded 28-byte PaymentKeyHash accepts"
    (accepts artifact (context shared_key_bytes));
  assert_bool "ASCII hex spelling rejects"
    (rejects artifact (context shared_key_hex));
  assert_bool "old placeholder signer rejects"
    (rejects artifact (context "ben"))
let compile_auto_result ?fc05 src =
  try
    Ok
      (match fc05 with
       | None -> Surface.compile_auto src
       | Some spec ->
           Surface.compile_auto ~path:"ox-owned.karda" ~fc05_specialization:spec
             src)
  with Invalid_argument msg -> Error msg

let string_of_primary_span (loc : Diagnostic.loc) =
  Printf.sprintf "line %d, column %d-line %d, column %d" loc.line_start
    loc.col_start loc.line_end loc.col_end

let assert_owned_coherence ~label ~code ?located_code ~span ?fc05
    ?(cli_args = []) src =
  let located_code = Option.value located_code ~default:code in
  let auto_message =
    match compile_auto_result ?fc05 src with
    | Ok _ ->
        assert_failure (label ^ ": compile_auto must refuse with " ^ code)
    | Error message ->
        let auto_marker =
          if String.equal label "syntax" then "karda syntax" else code
        in
        assert_bool (label ^ ": compile_auto code")
          (includes message auto_marker);
        assert_bool (label ^ ": compile_auto span") (includes message span);
        assert_bool (label ^ ": compile_auto no vector fallback")
          (not (includes (String.lowercase_ascii message) "karda vector"));
        message
  in
  let located =
    match fc05 with
    | None -> Surface.compile_located ~path:("ox-owned-" ^ label ^ ".karda") src
    | Some spec ->
        Surface.compile_located ~path:("ox-owned-" ^ label ^ ".karda")
          ~fc05_specialization:spec src
  in
  assert_equal ~msg:(label ^ ": located no artifacts") None
    located.Compile.artifacts;
  (match
     List.filter
       (fun (d : Diagnostic.t) -> d.Diagnostic.severity = Diagnostic.Error)
       located.diagnostics
   with
   | [ diag ] ->
       assert_equal ~msg:(label ^ ": located code") located_code
         diag.Diagnostic.code;
       (match diag.Diagnostic.primary with
        | None -> assert_failure (label ^ ": located missing primary span")
        | Some loc ->
            assert_equal ~msg:(label ^ ": located primary span") span
              (string_of_primary_span loc))
   | [] -> assert_failure (label ^ ": located missing Error")
   | many ->
       assert_failure
         (label ^ ": located expected one Error, got "
         ^ string_of_int (List.length many)));
  let marker = Filename.temp_file "karda-ox-owned" ".dir" in
  let directory = marker ^ ".private" in
  Unix.mkdir directory 0o700;
  let source_path = Filename.concat directory "source.karda" in
  let stdout_path = Filename.concat directory "stdout" in
  let stderr_path = Filename.concat directory "stderr" in
  let uplc_path = Filename.concat directory "out.uplc" in
  let map_path = Filename.concat directory "out.map.json" in
  Fun.protect
    ~finally:(fun () ->
      List.iter remove
        [ source_path; stdout_path; stderr_path; uplc_path; map_path; marker ];
      (try Unix.rmdir directory with _ -> ()))
    (fun () ->
      write_file source_path src;
      let command =
        String.concat " "
          ([ Filename.quote karda_exe; "compile"; Filename.quote source_path;
             "-o"; Filename.quote uplc_path; "--map-output";
             Filename.quote map_path ]
           @ List.map Filename.quote cli_args
           @ [ ">"; Filename.quote stdout_path; "2>"; Filename.quote stderr_path ])
      in
      let status = Sys.command command in
      let stdout = read_file stdout_path in
      let stderr = read_file stderr_path in
      let cli_marker =
        if String.equal label "syntax" then "karda syntax" else code
      in
      assert_equal ~msg:(label ^ ": CLI exit") 1 status;
      assert_equal ~msg:(label ^ ": empty success stdout") "" stdout;
      assert_bool (label ^ ": CLI code") (includes stderr cli_marker);
      assert_bool (label ^ ": CLI span") (includes stderr span);
      assert_bool (label ^ ": no UPLC artifact") (not (Sys.file_exists uplc_path));
      assert_bool (label ^ ": no map artifact") (not (Sys.file_exists map_path));
      assert_bool (label ^ ": no vector fallback on CLI")
        (not (includes (String.lowercase_ascii stderr) "karda vector")));
  ignore auto_message

let syntax_error_source = "credentials: [[[\n"
let type_error_source = "xs: [1; 2]\nresult: f' xs"
let unsupported_source = "x: 1\nrequire[\"positive\"] x >= 1"
let shape_error_source =
  "require_always_accept[\"always accept\"]\nextra: 1\n"
let bad_bound_source =
  "authorized: [\"alice\"]\n\
   signed: authorized in tx`signatories\n\
   votes: int' signed\n\
   count: +/ votes\n\
   enough: count >= -1\n\
   require[\"bad\"] enough"
let malformed_fc05_action_source =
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
   claim_action: redeemer`action = \"CLAIMX\"\n\
   cancel_action: redeemer`action = \"CANCEL\"\n\
   claim_selected: claim_action & claim_ok\n\
   cancel_selected: cancel_action & custodian_signed\n\
   authorized: claim_selected | cancel_selected\n\
   require[\"vault action unauthorized\"] authorized"

let test_owned_errors_final_across_routes _ =
  assert_owned_coherence ~label:"syntax" ~code:"KARD-E2000"
    ~located_code:"KARD-E2001"
    ~span:"line 1, column 16-line 1, column 16" syntax_error_source;
  assert_owned_coherence ~label:"type" ~code:"KARD-E2213"
    ~span:"line 2, column 9-line 2, column 14" type_error_source;
  assert_owned_coherence ~label:"owned-lowering" ~code:"KARD-E2213"
    ~span:"line 1, column 1-line 1, column 5" unsupported_source;
  assert_owned_coherence ~label:"shape" ~code:"KARD-E2216"
    ~span:"line 1, column 1-line 1, column 37" shape_error_source;
  assert_owned_coherence ~label:"bad-bound" ~code:"KARD-E2212"
    ~span:"line 5, column 9-line 5, column 20" bad_bound_source;
  let spec =
    fc05_spec ~beneficiary:"ox-action-ben" ~custodian:"ox-action-cus"
      ~minimum:5 ~deadline:10
  in
  assert_owned_coherence ~label:"fc05-action" ~code:"KARD-E2400"
    ~span:"line 16, column 1-line 16, column 48" ~fc05:spec
    ~cli_args:
      [ "--flagship"; "fc05"; "--beneficiary"; "ox-action-ben";
        "--custodian"; "ox-action-cus"; "--minimum"; "5"; "--deadline"; "10" ]
    malformed_fc05_action_source

(* —— Retained requirement 6: wrong-purpose runtime negatives —— *)

let minting_context () =
  Cabol_kernel.Sc_fixture.to_script_context_data
    ~mint:(Cabol_kernel.Sc_fixture.data_mint_value [])
    ~input_refs:[]
    (Cabol_kernel.Sc_fixture.Minting
       { currency_symbol = String.make 28 '\x00';
         redeemer_int = 0; lovelace_have = 0; lovelace_need = 0 })

let test_wrong_purpose_runtime_negatives _ =
  let fc01 =
    artifact_of "FC01 purpose"
      (compile_fc01 ~path:"test/karda/ox-fc01-purpose.karda"
         (fc01_spec ~beneficiary:"ox-purpose-ben" ~minimum:5 ~deadline:10))
  in
  let fc05 =
    artifact_of "FC05 purpose"
      (compile_fc05 ~path:"test/karda/ox-fc05-purpose.karda"
         (fc05_spec ~beneficiary:"ox-purpose-ben" ~custodian:"ox-purpose-cus"
            ~minimum:5 ~deadline:10))
  in
  let mint = minting_context () in
  assert_bool "FC01 refuses Minting at runtime" (rejects fc01 mint);
  assert_bool "FC05 refuses Minting at runtime" (rejects fc05 mint)

(* —— Retained requirement 8: transactional publication rollback —— *)

let list_tmp_debris directory =
  let entries = Array.to_list (Sys.readdir directory) in
  List.filter
    (fun name ->
      includes name ".tmp-" || includes name ".stage" || includes name ".backup")
    entries

let test_publication_rollback_map_directory _ =
  let marker = Filename.temp_file "karda-ox-publish" ".dir" in
  let directory = marker ^ ".private" in
  Unix.mkdir directory 0o700;
  let source_path = Filename.concat directory "source.karda" in
  let uplc_path = Filename.concat directory "artifact.uplc" in
  let map_path = Filename.concat directory "artifact.map.json" in
  let stdout_path = Filename.concat directory "stdout" in
  let stderr_path = Filename.concat directory "stderr" in
  let sentinel = "existing-uplc-sentinel\n" in
  Fun.protect
    ~finally:(fun () ->
      List.iter remove
        [ source_path; uplc_path; stdout_path; stderr_path; marker ];
      (try Unix.rmdir map_path with _ -> ());
      (try Unix.rmdir directory with _ -> ()))
    (fun () ->
      write_file source_path fc01_source;
      write_file uplc_path sentinel;
      Unix.mkdir map_path 0o700;
      let command =
        String.concat " "
          [ Filename.quote karda_exe; "compile"; Filename.quote source_path;
            "-o"; Filename.quote uplc_path; "--map-output";
            Filename.quote map_path; "--beneficiary"; "ox-publish-ben";
            "--minimum"; "5"; "--deadline"; "10"; ">"; Filename.quote stdout_path;
            "2>"; Filename.quote stderr_path ]
      in
      let status = Sys.command command in
      assert_equal ~msg:"publication failure exits 1" 1 status;
      assert_equal ~msg:"publication failure empty stdout" ""
        (read_file stdout_path);
      assert_equal ~msg:"UPLC sentinel intact" sentinel (read_file uplc_path);
      assert_bool "map path remains a directory"
        ((Unix.lstat map_path).Unix.st_kind = Unix.S_DIR);
      assert_equal ~msg:"no stage/backup/tmp debris" []
        (list_tmp_debris directory))


(* —— Flagship Expected-route: legacy vector must not compile —— *)

let test_flagship_rejects_legacy_vector _ =
  let marker = Filename.temp_file "karda-ox-flagship-vector" ".dir" in
  let directory = marker ^ ".private" in
  Unix.mkdir directory 0o700;
  let source_path = Filename.concat directory "vector.karda" in
  let stdout_path = Filename.concat directory "stdout" in
  let stderr_path = Filename.concat directory "stderr" in
  let uplc_path = Filename.concat directory "out.uplc" in
  let map_path = Filename.concat directory "out.map.json" in
  Fun.protect
    ~finally:(fun () ->
      List.iter remove
        [ source_path; stdout_path; stderr_path; uplc_path; map_path; marker ];
      (try Unix.rmdir directory with _ -> ()))
    (fun () ->
      write_file source_path "ASSERT \"owner\" IN SIGNERS\n";
      let command =
        String.concat " "
          [ Filename.quote karda_exe; "compile"; Filename.quote source_path;
            "-o"; Filename.quote uplc_path; "--map-output";
            Filename.quote map_path; "--flagship"; "fc05";
            "--beneficiary"; "ox-flagship-ben"; "--custodian"; "ox-flagship-cus";
            "--minimum"; "5"; "--deadline"; "10"; ">"; Filename.quote stdout_path;
            "2>"; Filename.quote stderr_path ]
      in
      let status = Sys.command command in
      let stdout = read_file stdout_path in
      assert_equal ~msg:"flagship+vector exits 1" 1 status;
      assert_equal ~msg:"flagship+vector empty success stdout" "" stdout;
      assert_bool "flagship+vector no UPLC" (not (Sys.file_exists uplc_path));
      assert_bool "flagship+vector no map" (not (Sys.file_exists map_path)))

let suite =
  "ox-source-truth-p0"
  >::: [ "FC01 specialization-independent UPLC"
         >:: test_fc01_specialization_independent_uplc;
         "FC01 datum controls verdict" >:: test_fc01_datum_controls_verdict;
         "FC05 specialization-independent UPLC"
         >:: test_fc05_specialization_independent_uplc;
         "FC05 datum controls claim and cancel"
         >:: test_fc05_datum_controls_claim_and_cancel;
         "FC05 Cancel requires four-field datum envelope"
         >:: test_fc05_cancel_requires_four_field_datum;
         "checked source operand mutation"
         >:: test_checked_source_operand_mutation;
         "owned errors final across compile_auto/located/CLI"
         >:: test_owned_errors_final_across_routes;
         "shared signer uses a readable exact-key binding"
         >:: test_shared_signer_named_binding;
         "wrong-purpose Minting runtime negatives"
         >:: test_wrong_purpose_runtime_negatives;
         "publication rollback map-as-directory"
         >:: test_publication_rollback_map_directory;
         "flagship rejects legacy vector CLI"
         >:: test_flagship_rejects_legacy_vector ]

let () = run_test_tt_main suite
