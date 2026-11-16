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

let fc01_spec ~beneficiary ~minimum ~deadline =
  { Fc01_live.beneficiary = pkh beneficiary;
    minimum = Z.of_int minimum;
    deadline = Z.of_int deadline }

let fc05_spec ~beneficiary ~custodian ~minimum ~deadline =
  { Fc05_live.beneficiary = pkh beneficiary;
    custodian = pkh custodian;
    minimum = Z.of_int minimum;
    deadline = Z.of_int deadline }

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

(* FAM-1: the canonical array route is retired. Surface.compile_auto refuses
   these sources with KARD-SURFACE-RETIRED (naming the retired canonical
   array route) before the old specialization / mutation diagnostics run.
   The specialization codes stay pinned by the Fc01_live / Fc05_live legs
   and the live suites (test_fc01_live, test_fc03_live, test_fc05_live). *)
(* Retirement OFF: the older canonical route runs — compile must succeed
   with non-empty deterministic UPLC. UPLC lengths measured on the lane
   (r7 probe): fc01 29673 bytes, fc05 35881 bytes. *)
let legacy_canonical_text ~label ~path ?name ?fc01_specialization
    ?fc05_specialization src =
  match
    try
      Ok
        (Surface.compile_auto ?name ~path ?fc01_specialization
           ?fc05_specialization src)
    with Invalid_argument message -> Error message
  with
  | Error message ->
      assert_failure
        (label ^ ": legacy canonical route must compile, got: " ^ message)
  | Ok outcome ->
      let arts = artifact_of label outcome in
      let text = arts.Backend_artifacts.uplc_text in
      assert_bool
        (label ^ ": legacy UPLC text present")
        (String.length text > 0);
      text

(* Retirement OFF: the older checked-source route runs — the mutation must
   refuse with the legacy diagnostic, never retire. *)
let assert_legacy_refusal ~label ~code ~path ?fc01_specialization
    ?fc05_specialization src =
  match
    try
      Ok
        (Surface.compile_auto ~path ?fc01_specialization ?fc05_specialization
           src)
    with Invalid_argument message -> Error message
  with
  | Ok _ ->
      assert_failure (label ^ ": legacy route must refuse, but compiled")
  | Error message ->
      assert_bool
        (label ^ ": legacy refusal must not retire")
        (not (includes message "KARD-SURFACE-RETIRED"));
      assert_bool
        (label ^ ": expected " ^ code ^ ", got: " ^ message)
        (includes message code)

let assert_canonical_retired ~label ~path ?name ?fc01_specialization
    ?fc05_specialization src =
  if !Surface.retirement_enabled then (
    match
      try
        Ok
          (Surface.compile_auto ?name ~path ?fc01_specialization
             ?fc05_specialization src)
      with Invalid_argument message -> Error message
    with
    | Ok _ ->
        assert_failure (label ^ ": retired canonical route must not compile")
    | Error message ->
        assert_bool
          (label ^ ": expected KARD-SURFACE-RETIRED, got: " ^ message)
          (includes message "KARD-SURFACE-RETIRED");
        assert_bool
          (label ^ ": expected canonical-array shape, got: " ^ message)
          (includes message "canonical array route"))
  else
    ignore
      (legacy_canonical_text ~label ~path ?name ?fc01_specialization
         ?fc05_specialization src)

let test_fc01_specialization_independent_uplc _ =
  (* FAM-1: the retired canonical route refuses before specialization runs. *)
  let spec_a =
    fc01_spec ~beneficiary:"ox-fc01-alice" ~minimum:5 ~deadline:10
  in
  let spec_b =
    fc01_spec ~beneficiary:"ox-fc01-bob" ~minimum:99 ~deadline:1000
  in
  if !Surface.retirement_enabled then (
    assert_canonical_retired ~label:"FC01 A" ~path:"test/karda/ox-fc01-a.karda"
      ~fc01_specialization:spec_a fc01_source;
    assert_canonical_retired ~label:"FC01 B" ~path:"test/karda/ox-fc01-b.karda"
      ~fc01_specialization:spec_b fc01_source)
  else
    (* Retirement OFF: the older route compiles; the source reads its
       operands from datum, so specialization must not change the UPLC. *)
    let ta =
      legacy_canonical_text ~label:"FC01 A" ~path:"test/karda/ox-fc01-a.karda"
        ~fc01_specialization:spec_a fc01_source
    in
    let tb =
      legacy_canonical_text ~label:"FC01 B" ~path:"test/karda/ox-fc01-b.karda"
        ~fc01_specialization:spec_b fc01_source
    in
    assert_equal ~msg:"FC01 specialization-independent UPLC length"
      ~printer:string_of_int (String.length ta) (String.length tb);
    assert_bool "FC01 specialization-independent UPLC" (String.equal ta tb)

let test_fc01_datum_controls_verdict _ =
  (* FAM-1: the retired canonical route refuses before datum verdicts run. *)
  let baked =
    fc01_spec ~beneficiary:"ox-fc01-baked" ~minimum:5 ~deadline:10
  in
  assert_canonical_retired ~label:"FC01 datum"
    ~path:"test/karda/ox-fc01-datum.karda" ~fc01_specialization:baked
    fc01_source

let test_fc05_specialization_independent_uplc _ =
  (* FAM-1: the retired canonical route refuses before specialization runs. *)
  let spec_a =
    fc05_spec ~beneficiary:"ox-fc05-ben-a" ~custodian:"ox-fc05-cus-a"
      ~minimum:5 ~deadline:10
  in
  let spec_b =
    fc05_spec ~beneficiary:"ox-fc05-ben-b" ~custodian:"ox-fc05-cus-b"
      ~minimum:50 ~deadline:999
  in
  if !Surface.retirement_enabled then (
    assert_canonical_retired ~label:"FC05 A" ~path:"test/karda/ox-fc05-a.karda"
      ~fc05_specialization:spec_a fc05_source;
    assert_canonical_retired ~label:"FC05 B" ~path:"test/karda/ox-fc05-b.karda"
      ~fc05_specialization:spec_b fc05_source)
  else
    (* Retirement OFF: the older route compiles; the source reads its
       operands from datum, so specialization must not change the UPLC. *)
    let ta =
      legacy_canonical_text ~label:"FC05 A" ~path:"test/karda/ox-fc05-a.karda"
        ~fc05_specialization:spec_a fc05_source
    in
    let tb =
      legacy_canonical_text ~label:"FC05 B" ~path:"test/karda/ox-fc05-b.karda"
        ~fc05_specialization:spec_b fc05_source
    in
    assert_equal ~msg:"FC05 specialization-independent UPLC length"
      ~printer:string_of_int (String.length ta) (String.length tb);
    assert_bool "FC05 specialization-independent UPLC" (String.equal ta tb)

let test_fc05_datum_controls_claim_and_cancel _ =
  (* FAM-1: the retired canonical route refuses before datum verdicts run. *)
  let baked =
    fc05_spec ~beneficiary:"ox-fc05-baked-ben" ~custodian:"ox-fc05-baked-cus"
      ~minimum:5 ~deadline:10
  in
  assert_canonical_retired ~label:"FC05 datum"
    ~path:"test/karda/ox-fc05-datum.karda" ~fc05_specialization:baked
    fc05_source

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
  (* FAM-1: every source below drives the retired canonical route, so the
     retirement fires before the old KARD-E2213 / KARD-E2001 / KARD-E2400
     mutation checks run. *)
  let specialization =
    fc01_spec ~beneficiary:"ox-mutate-ben" ~minimum:5 ~deadline:10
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
  if !Surface.retirement_enabled then begin
    assert_canonical_retired ~label:"FC01 baseline"
      ~path:"test/karda/ox-fc01-mutate-base.karda"
      ~fc01_specialization:specialization fc01_source;
    assert_canonical_retired ~label:"FC01 mutated operand"
      ~path:"test/karda/ox-fc01-mutate.karda"
      ~fc01_specialization:specialization mutated_source;
    (* Path-only mutation must not select semantics: still the retired route. *)
    assert_canonical_retired ~label:"FC01 rename"
      ~path:"test/karda/ox-fc01-other-name.karda"
      ~fc01_specialization:specialization fc01_source;
    (* compile_auto ~name-only mutation must not select semantics either. *)
    assert_canonical_retired ~label:"FC01 name"
      ~name:"ox-fc01-alt-surface-name"
      ~path:"test/karda/ox-fc01-mutate-base.karda"
      ~fc01_specialization:specialization fc01_source;
    assert_canonical_retired ~label:"FC01 binding rename"
      ~path:"test/karda/ox-fc01-bind-rename.karda"
      ~fc01_specialization:specialization binding_renamed_source;
    assert_canonical_retired ~label:"FC01 comment"
      ~path:"test/karda/ox-fc01-comment.karda"
      ~fc01_specialization:specialization
      ("% comment only\n" ^ fc01_source)
  end else begin
    (* Retirement OFF: the older route runs — the baseline compiles, the
       operand/binding mutations fail the old KARD-E2213 checked-source
       check, and path/name/comment mutations must not change the UPLC. *)
    let base =
      legacy_canonical_text ~label:"FC01 baseline"
        ~path:"test/karda/ox-fc01-mutate-base.karda"
        ~fc01_specialization:specialization fc01_source
    in
    assert_legacy_refusal ~label:"FC01 mutated operand" ~code:"KARD-E2213"
      ~path:"test/karda/ox-fc01-mutate.karda"
      ~fc01_specialization:specialization mutated_source;
    let renamed =
      legacy_canonical_text ~label:"FC01 rename"
        ~path:"test/karda/ox-fc01-other-name.karda"
        ~fc01_specialization:specialization fc01_source
    in
    let named =
      legacy_canonical_text ~label:"FC01 name"
        ~name:"ox-fc01-alt-surface-name"
        ~path:"test/karda/ox-fc01-mutate-base.karda"
        ~fc01_specialization:specialization fc01_source
    in
    assert_legacy_refusal ~label:"FC01 binding rename" ~code:"KARD-E2213"
      ~path:"test/karda/ox-fc01-bind-rename.karda"
      ~fc01_specialization:specialization binding_renamed_source;
    let commented =
      legacy_canonical_text ~label:"FC01 comment"
        ~path:"test/karda/ox-fc01-comment.karda"
        ~fc01_specialization:specialization
        ("% comment only\n" ^ fc01_source)
    in
    assert_equal ~msg:"FC01 rename must not select semantics"
      ~printer:string_of_int (String.length base) (String.length renamed);
    assert_bool "FC01 rename must not select semantics"
      (String.equal base renamed);
    assert_equal ~msg:"FC01 name must not select semantics"
      ~printer:string_of_int (String.length base) (String.length named);
    assert_bool "FC01 name must not select semantics"
      (String.equal base named);
    assert_equal ~msg:"FC01 comment must not change UPLC"
      ~printer:string_of_int (String.length base) (String.length commented);
    assert_bool "FC01 comment must not change UPLC"
      (String.equal base commented)
  end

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

let test_shared_signer_key_literal _ =
  (* Portfolio fc03_a1 is decode_hex_exact → 28 bytes. Authorizing the
     56-character ASCII spelling of the hex is a false-positive exact-key
     gate. The locked source keeps the readable 0x hex key literal
     (FAM-2: never a bare string key) and binds the Spending narrow;
     lowering must embed the PaymentKeyHash bytes. *)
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
  assert_bool "shared key has readable hex key literal"
    (includes source ("0x" ^ shared_key_hex));
  assert_bool "shared key is never a bare string key"
    (not (includes source ("\"" ^ shared_key_hex ^ "\"")));
  assert_bool "old raw ben literal is retired"
    (not (includes source "authorized: [\"ben\"]"));
  assert_bool "locked source binds the Spending purpose narrow"
    (includes source "Spending $ ctx`scriptInfo");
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
(* FAM-1: every source below drives a retired route, so KARD-SURFACE-RETIRED
   fires before the old owned diagnostics. Each coherence leg pins the
   retirement (naming the retired shape) across compile_auto,
   compile_located, and the CLI. *)
let assert_owned_coherence ~label ~code ?located_code
    ~span:_span ?fc05 ?(cli_args = []) src =
  let retired = !Surface.retirement_enabled in
  (* Probe-measured (lane r7): the legacy syntax auto/CLI rendering carries
     "karda syntax" in the code slot, not KARD-E2000; KARD-E2001 stays the
     located code. *)
  let legacy_code =
    if String.equal code "KARD-E2000" then "karda syntax" else code
  in
  let located_expect =
    if retired then "KARD-SURFACE-RETIRED"
    else match located_code with Some c -> c | None -> code
  in
  let shape =
    if String.equal label "syntax" then "not the locked module form"
    else "canonical array route"
  in
  let auto_message =
    match
      (try
         Ok
           (match fc05 with
            | None -> Surface.compile_auto src
            | Some spec ->
                Surface.compile_auto ~path:"ox-owned.karda"
                  ~fc05_specialization:spec src)
       with Invalid_argument message -> Error message)
    with
    | Ok _ ->
        assert_failure
          (label ^ ": "
          ^ (if retired then "retired route must refuse"
            else "legacy owned route must refuse"))
    | Error message ->
        if retired then (
          assert_bool (label ^ ": compile_auto retired")
            (includes message "KARD-SURFACE-RETIRED");
          assert_bool (label ^ ": compile_auto shape")
            (includes message shape);
          assert_bool (label ^ ": compile_auto no vector fallback")
            (not (includes (String.lowercase_ascii message) "karda vector")))
        else (
          assert_bool (label ^ ": compile_auto legacy " ^ legacy_code)
            (includes message legacy_code);
          assert_bool (label ^ ": compile_auto legacy must not retire")
            (not (includes message "KARD-SURFACE-RETIRED")));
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
       if retired then (
         assert_equal ~msg:(label ^ ": located retired")
           "KARD-SURFACE-RETIRED" diag.Diagnostic.code;
         assert_bool (label ^ ": located shape")
           (includes diag.Diagnostic.message shape))
       else
         assert_equal
           ~msg:(label ^ ": located legacy " ^ located_expect)
           located_expect diag.Diagnostic.code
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
      assert_equal ~msg:(label ^ ": CLI exit") 1 status;
      assert_equal ~msg:(label ^ ": empty success stdout") "" stdout;
      if retired then (
        assert_bool (label ^ ": CLI retired")
          (includes stderr "KARD-SURFACE-RETIRED");
        assert_bool (label ^ ": CLI shape") (includes stderr shape);
        assert_bool (label ^ ": no vector fallback on CLI")
          (not (includes (String.lowercase_ascii stderr) "karda vector")))
      else
        assert_bool (label ^ ": CLI legacy " ^ legacy_code)
          (includes stderr legacy_code);
      assert_bool (label ^ ": no UPLC artifact") (not (Sys.file_exists uplc_path));
      assert_bool (label ^ ": no map artifact") (not (Sys.file_exists map_path)));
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

let test_wrong_purpose_runtime_negatives _ =
  (* FAM-1: the retired canonical route refuses at compile time, before any
     runtime purpose check runs. *)
  assert_canonical_retired ~label:"FC01 purpose"
    ~path:"test/karda/ox-fc01-purpose.karda"
    ~fc01_specialization:
      (fc01_spec ~beneficiary:"ox-purpose-ben" ~minimum:5 ~deadline:10)
    fc01_source;
  assert_canonical_retired ~label:"FC05 purpose"
    ~path:"test/karda/ox-fc05-purpose.karda"
    ~fc05_specialization:
      (fc05_spec ~beneficiary:"ox-purpose-ben" ~custodian:"ox-purpose-cus"
         ~minimum:5 ~deadline:10)
    fc05_source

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
         "shared signer uses a readable exact-key literal"
         >:: test_shared_signer_key_literal;
         "wrong-purpose Minting runtime negatives"
         >:: test_wrong_purpose_runtime_negatives;
         "publication rollback map-as-directory"
         >:: test_publication_rollback_map_directory;
         "flagship rejects legacy vector CLI"
         >:: test_flagship_rejects_legacy_vector ]

let () = run_test_tt_main suite
