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

(* —— Retained requirement 3: checked source operand mutation —— *)

let test_checked_source_operand_mutation _ =
  let specialization =
    fc01_spec ~beneficiary:"ox-mutate-ben" ~minimum:5 ~deadline:10
  in
  let baseline =
    artifact_of "FC01 baseline"
      (compile_fc01 ~path:"test/karda/ox-fc01-mutate-base.karda" specialization)
  in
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
            assert_bool "unsupported mutation is located"
              (List.exists
                 (fun d ->
                   d.Diagnostic.severity = Diagnostic.Error
                   && String.length d.code >= 6
                   && String.sub d.code 0 6 = "KARD-E")
                 outcome.diagnostics))
   | Error message ->
       assert_bool "mutation fail-closed with owned code"
         (includes message "KARD-E");
       assert_bool "mutation has no vector fallback"
         (not (includes (String.lowercase_ascii message) "karda vector")));
  (* Name-only / comment / specialization mutations must not select semantics. *)
  let renamed =
    artifact_of "FC01 rename"
      (compile_fc01 ~path:"test/karda/ox-fc01-other-name.karda" specialization)
  in
  assert_equal ~msg:"path/name must not select FC01 semantics" baseline.uplc_text
    renamed.uplc_text;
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
  let executable =
    if Filename.is_relative Sys.executable_name then
      Filename.concat (Sys.getcwd ()) Sys.executable_name
    else Sys.executable_name
  in
  let rec find directory =
    let candidate = Filename.concat directory "src/karda/karda_main.exe" in
    if Sys.file_exists candidate then candidate
    else
      let parent = Filename.dirname directory in
      if parent = directory then
        failwith "ox-source-truth: could not find src/karda/karda_main.exe"
      else find parent
  in
  find (Filename.dirname executable)

let write_file path text =
  let oc = open_out_bin path in
  Fun.protect ~finally:(fun () -> close_out_noerr oc) (fun () ->
      output_string oc text)

let read_file path =
  let ic = open_in_bin path in
  Fun.protect ~finally:(fun () -> close_in_noerr ic) (fun () ->
      really_input_string ic (in_channel_length ic))

let remove path = try Sys.remove path with _ -> ()

let compile_auto_result src =
  try Ok (Surface.compile_auto src) with Invalid_argument msg -> Error msg

let assert_owned_auto ~label ~code src =
  match compile_auto_result src with
  | Ok _ -> assert_failure (label ^ ": owned error must not compile via compile_auto")
  | Error message ->
      assert_bool (label ^ ": compile_auto carries " ^ code)
        (includes message code);
      assert_bool (label ^ ": no vector fallback")
        (not (includes (String.lowercase_ascii message) "karda vector"));
      assert_bool (label ^ ": no surface fallback")
        (not (includes (String.lowercase_ascii message) "karda surface"));
      message

let assert_owned_located ~label ~code src =
  let out = Surface.compile_located ~path:("ox-owned-" ^ label ^ ".karda") src in
  assert_equal ~msg:(label ^ ": no artifacts") None out.Compile.artifacts;
  let errors =
    List.filter
      (fun (d : Diagnostic.t) -> d.Diagnostic.severity = Diagnostic.Error)
      out.diagnostics
  in
  (match errors with
   | [ diag ] ->
       assert_equal ~msg:(label ^ ": located code") code diag.Diagnostic.code;
       assert_bool (label ^ ": primary span")
         (match diag.Diagnostic.primary with Some _ -> true | None -> false)
   | [] -> assert_failure (label ^ ": missing Error diagnostic")
   | many ->
       assert_failure
         (label ^ ": expected one Error, got "
         ^ string_of_int (List.length many)));
  out

let assert_owned_cli ~label ~code src =
  let marker = Filename.temp_file "karda-ox-owned" ".dir" in
  let directory = marker ^ ".private" in
  Unix.mkdir directory 0o700;
  let source_path = Filename.concat directory "source.karda" in
  let stdout_path = Filename.concat directory "stdout" in
  let stderr_path = Filename.concat directory "stderr" in
  let uplc_path = Filename.concat directory "out.uplc" in
  Fun.protect
    ~finally:(fun () ->
      List.iter remove
        [ source_path; stdout_path; stderr_path; uplc_path; marker ];
      (try Unix.rmdir directory with _ -> ()))
    (fun () ->
      write_file source_path src;
      let command =
        Printf.sprintf "%s compile %s -o %s >%s 2>%s"
          (Filename.quote karda_exe) (Filename.quote source_path)
          (Filename.quote uplc_path) (Filename.quote stdout_path)
          (Filename.quote stderr_path)
      in
      let status = Sys.command command in
      let stdout = read_file stdout_path in
      let stderr = read_file stderr_path in
      assert_equal ~msg:(label ^ ": CLI exit") 1 status;
      assert_equal ~msg:(label ^ ": empty success stdout") "" stdout;
      assert_bool (label ^ ": CLI stderr carries " ^ code) (includes stderr code);
      assert_bool (label ^ ": no CLI artifact") (not (Sys.file_exists uplc_path));
      assert_bool (label ^ ": no vector fallback on CLI")
        (not (includes (String.lowercase_ascii stderr) "karda vector")))

let syntax_error_source = "credentials: [[[\n"
let type_error_source = "xs: [1; 2]\nresult: f' xs"
let unsupported_source = "x: 1\nrequire[\"positive\"] x >= 1"
let bad_bound_source =
  (* Negative dynamic bound expression is rejected on the owned FC03 route. *)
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
   claim_action: redeemer`action = 1\n\
   cancel_action: redeemer`action = \"CANCEL\"\n\
   claim_selected: claim_action & claim_ok\n\
   cancel_selected: cancel_action & custodian_signed\n\
   authorized: claim_selected | cancel_selected\n\
   require[\"vault action unauthorized\"] authorized"

let extract_kard_code message =
  let rec scan i =
    if i + 8 > String.length message then "KARD-E0000"
    else if String.sub message i 6 = "KARD-E" then
      let j = ref (i + 6) in
      while
        !j < String.length message
        && message.[!j] >= '0'
        && message.[!j] <= '9'
      do
        incr j
      done;
      String.sub message i (!j - i)
    else scan (i + 1)
  in
  scan 0

let test_owned_errors_final_across_routes _ =
  (* Type error — exact owned code across compile_auto / located / CLI. *)
  let type_msg =
    assert_owned_auto ~label:"type" ~code:"KARD-E2213" type_error_source
  in
  ignore type_msg;
  ignore (assert_owned_located ~label:"type" ~code:"KARD-E2213" type_error_source);
  assert_owned_cli ~label:"type" ~code:"KARD-E2213" type_error_source;
  (* Unsupported checked operation. *)
  ignore
    (assert_owned_auto ~label:"unsupported" ~code:"KARD-E2213" unsupported_source);
  ignore
    (assert_owned_located ~label:"unsupported" ~code:"KARD-E2213"
       unsupported_source);
  assert_owned_cli ~label:"unsupported" ~code:"KARD-E2213" unsupported_source;
  (* Syntax error — owned parse diagnostic (karda syntax …), no vector fallback. *)
  let syntax_msg =
    match compile_auto_result syntax_error_source with
    | Ok _ -> assert_failure "syntax: owned error must not compile via compile_auto"
    | Error message ->
        assert_bool "syntax: compile_auto carries karda syntax"
          (includes message "karda syntax");
        assert_bool "syntax: located" (includes message "line ");
        assert_bool "syntax: no vector fallback"
          (not (includes (String.lowercase_ascii message) "karda vector"));
        message
  in
  ignore syntax_msg;
  let syntax_located =
    Surface.compile_located ~path:"ox-syntax.karda" syntax_error_source
  in
  assert_equal None syntax_located.Compile.artifacts;
  assert_bool "syntax located has Error"
    (List.exists
       (fun d -> d.Diagnostic.severity = Diagnostic.Error)
       syntax_located.diagnostics);
  assert_owned_cli ~label:"syntax" ~code:"karda syntax" syntax_error_source;
  (* Bad bound — pin the first owned code through all three routes. *)
  let bound_msg =
    assert_owned_auto ~label:"bad-bound" ~code:"KARD-E" bad_bound_source
  in
  let bound_code = extract_kard_code bound_msg in
  ignore (assert_owned_located ~label:"bad-bound" ~code:bound_code bad_bound_source);
  assert_owned_cli ~label:"bad-bound" ~code:bound_code bad_bound_source;
  (* Malformed FC05 action expression on the owned FC05 route. *)
  let spec =
    fc05_spec ~beneficiary:"ox-action-ben" ~custodian:"ox-action-cus"
      ~minimum:5 ~deadline:10
  in
  let action_msg =
    match
      try
        Ok
          (Surface.compile_auto ~path:"ox-malformed-action.karda"
             ~fc05_specialization:spec malformed_fc05_action_source)
      with Invalid_argument msg -> Error msg
    with
    | Ok _ -> assert_failure "malformed FC05 action must not compile"
    | Error message ->
        assert_bool "malformed action owned code" (includes message "KARD-E");
        assert_bool "malformed action no vector fallback"
          (not (includes (String.lowercase_ascii message) "karda vector"));
        message
  in
  let action_code = extract_kard_code action_msg in
  let located_action =
    Surface.compile_located ~path:"ox-malformed-action.karda"
      ~fc05_specialization:spec malformed_fc05_action_source
  in
  assert_equal None located_action.Compile.artifacts;
  (match
     List.filter
       (fun d -> d.Diagnostic.severity = Diagnostic.Error)
       located_action.diagnostics
   with
   | [ diag ] ->
       assert_equal ~msg:"malformed action located code" action_code
         diag.Diagnostic.code
   | _ -> assert_failure "malformed action located: expected one Error");
  (* CLI with FC05 specialization flags. *)
  let marker = Filename.temp_file "karda-ox-action" ".dir" in
  let directory = marker ^ ".private" in
  Unix.mkdir directory 0o700;
  let source_path = Filename.concat directory "source.karda" in
  let stdout_path = Filename.concat directory "stdout" in
  let stderr_path = Filename.concat directory "stderr" in
  let uplc_path = Filename.concat directory "out.uplc" in
  Fun.protect
    ~finally:(fun () ->
      List.iter remove
        [ source_path; stdout_path; stderr_path; uplc_path; marker ];
      (try Unix.rmdir directory with _ -> ()))
    (fun () ->
      write_file source_path malformed_fc05_action_source;
      let command =
        String.concat " "
          [ Filename.quote karda_exe; "compile"; Filename.quote source_path;
            "-o"; Filename.quote uplc_path; "--flagship"; "fc05";
            "--beneficiary"; "ox-action-ben"; "--custodian"; "ox-action-cus";
            "--minimum"; "5"; "--deadline"; "10"; ">"; Filename.quote stdout_path;
            "2>"; Filename.quote stderr_path ]
      in
      let status = Sys.command command in
      assert_equal ~msg:"malformed action CLI exit" 1 status;
      assert_equal ~msg:"malformed action empty stdout" ""
        (read_file stdout_path);
      assert_bool "malformed action CLI code"
        (includes (read_file stderr_path) "KARD-E");
      assert_bool "malformed action no CLI artifact"
        (not (Sys.file_exists uplc_path)))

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

let suite =
  "ox-source-truth-p0"
  >::: [ "FC01 specialization-independent UPLC"
         >:: test_fc01_specialization_independent_uplc;
         "FC01 datum controls verdict" >:: test_fc01_datum_controls_verdict;
         "FC05 specialization-independent UPLC"
         >:: test_fc05_specialization_independent_uplc;
         "FC05 datum controls claim and cancel"
         >:: test_fc05_datum_controls_claim_and_cancel;
         "checked source operand mutation"
         >:: test_checked_source_operand_mutation;
         "owned errors final across compile_auto/located/CLI"
         >:: test_owned_errors_final_across_routes;
         "wrong-purpose Minting runtime negatives"
         >:: test_wrong_purpose_runtime_negatives;
         "publication rollback map-as-directory"
         >:: test_publication_rollback_map_directory ]

let () = run_test_tt_main suite
