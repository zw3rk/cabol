(* R-L (gap-closure 2026-10-03) — value-level tests for the constr_redeemer
   redeemer-payload clause schema.

   Each new form ships: check-positive tests per head shape (tag-only,
   tag+one Int field, tag+bytes field, ignore-variable fields), a semantic
   matrix evaluating the compiled residual against concrete Constr
   redeemers (bound fields reach body comparisons; tag mismatch is ordinary
   clause failure; wrong arity/type/non-Constr fail closed), located
   diagnostic tests (malformed schema, negative tag, unsupported body goal,
   unground comparison input, field-arity mismatch), and a regression that
   programs not using the marker compile exactly as before. *)

open OUnit2

module R = Cabol_cardalog.Constr_redeemer_head
module S = Cabol_cardalog.Syntax
module C = Cabol_cardalog.Checked
module B = Cabol_backend
module E = B.Eval_reference
module U = Cabol_uplc.Uplc_ast
module F = Cabol_kernel.Sc_fixture
module FP = Cabol_cardalog.Family_ports

let filename = "rl-constr-redeemer.clog"

let checked_program source =
  match S.parse ~filename source with
  | Error error -> assert_failure (S.format_error error)
  | Ok syntax -> (
      match C.check_declarative_program syntax with
      | Error error -> assert_failure (C.format_error error)
      | Ok checked -> checked)

let compile_source source =
  let program = checked_program source in
  R.compile ~filename ~source program

let compile_ok source =
  let outcome = compile_source source in
  match outcome.B.Compile.artifacts with
  | Some artifacts -> artifacts
  | None ->
      let diagnostics =
        String.concat "; "
          (List.map
             (fun (item : B.Diagnostic.t) ->
               Printf.sprintf "%s: %s" item.B.Diagnostic.code item.B.Diagnostic.message)
             outcome.B.Compile.diagnostics)
      in
      assert_failure ("expected artifacts, got: " ^ diagnostics)

let expect_refusal code source =
  let program =
    match S.parse ~filename source with
    | Error error -> assert_failure (S.format_error error)
    | Ok syntax -> (
        match C.check_declarative_program syntax with
        | Ok checked -> checked
        | Error error -> assert_failure ("checker refused first: " ^ C.format_error error))
  in
  match R.build_plan ~filename program with
  | Ok _plan -> assert_failure (Printf.sprintf "expected %s refusal, got a plan" code)
  | Error error ->
      assert_equal ~msg:"refusal code" code error.R.code;
      assert_equal ~msg:"refusal filename" filename
        error.R.span.S.start_pos.S.filename;
      error

let expect_checker_error ?(scheduled = false) code line column source =
  match S.parse ~filename source with
  | Error error -> assert_failure (S.format_error error)
  | Ok syntax -> (
      match
        if scheduled then C.check_program syntax
        else C.check_declarative_program syntax
      with
      | Ok _ -> assert_failure (Printf.sprintf "expected %s at check time" code)
      | Error error ->
          assert_equal ~msg:"checker code" code error.C.code;
          assert_equal ~msg:"checker line" line error.C.span.S.start_pos.S.line;
          assert_equal ~msg:"checker column" column
            error.C.span.S.start_pos.S.column)

let signatory_decl = "pred tx_signatory(payment_key_hash::out) is nondet."
let validity_decl = "pred tx_validity_lower(integer::out) is semidet."

(** {1 Contexts: a Spending ScriptContext with a caller-supplied redeemer} *)

let context ?(validity_lower = 0) ?(signatories = []) redeemer =
  match
    F.to_script_context_data ~signatories ~validity_lower
      (F.Spending
         { tx_id = "rl-lane"; out_index = 0; redeemer_int = 0;
           deadline_posix_ms = 0; lovelace_have = 0; lovelace_need = 0;
           datum_beneficiary = "ben" })
  with
  | U.Constr (tag, [ txinfo; _fixture_redeemer; script_info ]) ->
      U.Constr (tag, [ txinfo; redeemer; script_info ])
  | _ -> assert_failure "fixture is not a three-field ScriptContext"

let bytes value = U.B (Bytes.of_string value)
let int value = U.I (Z.of_int value)
let constr tag fields = U.Constr (Z.of_int tag, fields)

let evaluate artifacts data =
  E.is_unit_success (E.evaluate_validator_with_data artifacts data)

(** {1 Check-positive tests per head shape} *)

let test_tag_only_head_shape _ =
  let source =
    String.concat "\n"
      [ signatory_decl;
        "pred constr_redeemer(integer::in) is semidet.";
        "pred claim() is semidet.";
        "claim() :- constr_redeemer(1)." ]
  in
  let artifacts = compile_ok source in
  let accept = context (constr 1 []) in
  let wrong_tag = context (constr 2 []) in
  let payload = context (constr 1 [ int 9 ]) in
  assert_bool "tag-only exact Constr 1 [] accepts" (evaluate artifacts accept);
  assert_bool "tag-only wrong tag rejects" (not (evaluate artifacts wrong_tag));
  assert_bool "tag-only surplus payload field rejects (exact arity)"
    (not (evaluate artifacts payload))

let test_tag_plus_int_field_shape _ =
  let source =
    String.concat "\n"
      [ signatory_decl;
        validity_decl;
        "pred constr_redeemer(integer::in, integer::out) is semidet.";
        "pred claim(integer::out) is semidet.";
        "claim(L) :- constr_redeemer(3, D), tx_validity_lower(L), L >= D." ]
  in
  let artifacts = compile_ok source in
  let accept = context ~validity_lower:100 (constr 3 [ int 100 ]) in
  let below = context ~validity_lower:99 (constr 3 [ int 100 ]) in
  let type_mismatch = context ~validity_lower:100 (constr 3 [ bytes "ben" ]) in
  assert_bool "int field as validity deadline accepts at the bound"
    (evaluate artifacts accept);
  assert_bool "int field deadline below validity rejects"
    (not (evaluate artifacts below));
  assert_bool "int field holding bytes rejects (decode, fail-closed)"
    (not (evaluate artifacts type_mismatch))

let test_tag_plus_bytes_field_shape _ =
  let source =
    String.concat "\n"
      [ signatory_decl;
        "pred constr_redeemer(integer::in, payment_key_hash::out) is semidet.";
        "pred claim(payment_key_hash::out) is semidet.";
        "claim(Who) :- constr_redeemer(7, Who), tx_signatory(Who)." ]
  in
  let artifacts = compile_ok source in
  let signed = context ~signatories:[ "ben" ] (constr 7 [ bytes "ben" ]) in
  let unsigned = context ~signatories:[ "eve" ] (constr 7 [ bytes "ben" ]) in
  let type_mismatch = context ~signatories:[ "ben" ] (constr 7 [ int 5 ]) in
  assert_bool "bytes field as signer key accepts when signed"
    (evaluate artifacts signed);
  assert_bool "bytes field signer membership rejects a non-signer"
    (not (evaluate artifacts unsigned));
  assert_bool "bytes field holding an integer rejects (decode, fail-closed)"
    (not (evaluate artifacts type_mismatch))

let test_ignore_variable_fields_shape _ =
  (* CLG-05 named ignores + LD-D1: an ignored field is still schema-checked. *)
  let source =
    String.concat "\n"
      [ signatory_decl;
        "pred constr_redeemer(integer::in, payment_key_hash::out, \
         payment_key_hash::out) is semidet.";
        "pred claim(payment_key_hash::out) is semidet.";
        "claim(Who) :- constr_redeemer(2, Who, _Memo), tx_signatory(Who)." ]
  in
  let artifacts = compile_ok source in
  let accept = context ~signatories:[ "ben" ] (constr 2 [ bytes "ben"; bytes "memo" ]) in
  let short = context ~signatories:[ "ben" ] (constr 2 [ bytes "ben" ]) in
  let bad_ignore = context ~signatories:[ "ben" ] (constr 2 [ bytes "ben"; int 1 ]) in
  assert_bool "ignored _Memo field accepts when it decodes at its schema type"
    (evaluate artifacts accept);
  assert_bool "missing ignored field rejects (exact arity)"
    (not (evaluate artifacts short));
  assert_bool "ignored field of the wrong type rejects (still checked)"
    (not (evaluate artifacts bad_ignore))

let test_multi_clause_dispatch _ =
  (* CLG-03: tag mismatch is ordinary clause failure; the next clause tries. *)
  let source =
    String.concat "\n"
      [ signatory_decl;
        validity_decl;
        "pred constr_redeemer(integer::in, payment_key_hash::out, \
         payment_key_hash::out) is semidet.";
        "pred claim(payment_key_hash::out) is semidet.";
        "claim(Who) :- constr_redeemer(1, Who, _Peer), tx_signatory(Who).";
        "claim(Key) :- constr_redeemer(0, Key, _Proof), tx_signatory(Key)." ]
  in
  let artifacts = compile_ok source in
  let claim_arm = context ~signatories:[ "ben" ] (constr 1 [ bytes "ben"; bytes "peer" ]) in
  let refund_arm = context ~signatories:[ "cust" ] (constr 0 [ bytes "cust"; bytes "proof" ]) in
  let refund_unsigned = context ~signatories:[ "eve" ] (constr 0 [ bytes "cust"; bytes "proof" ]) in
  let unknown = context ~signatories:[ "ben" ] (constr 9 [ bytes "ben"; bytes "peer" ]) in
  assert_bool "clause 1 (tag 1) dispatches on its own policy"
    (evaluate artifacts claim_arm);
  assert_bool "clause 2 (tag 0) dispatches on its own policy"
    (evaluate artifacts refund_arm);
  assert_bool "clause 2 still enforces its own signer policy"
    (not (evaluate artifacts refund_unsigned));
  assert_bool "no matching clause rejects" (not (evaluate artifacts unknown))

(** {1 Semantic test: a bound field reaches a body comparison} *)

let test_bound_field_reaches_comparison _ =
  let source =
    String.concat "\n"
      [ signatory_decl;
        validity_decl;
        "pred constr_redeemer(integer::in, payment_key_hash::out, \
         integer::out) is semidet.";
        "pred claim(payment_key_hash::out) is semidet.";
        "claim(Who) :- constr_redeemer(1, Who, Deadline), tx_signatory(Who), \
         tx_validity_lower(L), L >= Deadline." ]
  in
  let artifacts = compile_ok source in
  let at_bound = context ~signatories:[ "ben" ] ~validity_lower:100 (constr 1 [ bytes "ben"; int 100 ]) in
  let below = context ~signatories:[ "ben" ] ~validity_lower:99 (constr 1 [ bytes "ben"; int 100 ]) in
  let above = context ~signatories:[ "ben" ] ~validity_lower:101 (constr 1 [ bytes "ben"; int 100 ]) in
  assert_bool "validity >= redeemer field accepts at the bound"
    (evaluate artifacts at_bound);
  assert_bool "validity < redeemer field rejects (the bound field decided)"
    (not (evaluate artifacts below));
  assert_bool "validity > redeemer field accepts" (evaluate artifacts above);
  (* The same comparison spelled with the field on the left of <=. *)
  let mirrored =
    String.concat "\n"
      [ signatory_decl;
        validity_decl;
        "pred constr_redeemer(integer::in, integer::out) is semidet.";
        "pred claim(integer::out) is semidet.";
        "claim(L) :- constr_redeemer(1, Deadline), tx_validity_lower(L), \
         Deadline <= L." ]
  in
  let mirrored_artifacts = compile_ok mirrored in
  assert_bool
    "mirrored spelling (Deadline <= L) accepts on the same context"
    (evaluate mirrored_artifacts (context ~validity_lower:100 (constr 1 [ int 100 ])));
  assert_bool
    "mirrored spelling rejects below the bound"
    (not (evaluate mirrored_artifacts (context ~validity_lower:99 (constr 1 [ int 100 ]))))

(** {1 Non-Constr and malformed redeemers fail the pattern} *)

let test_non_constr_redeemer_fails _ =
  let source =
    String.concat "\n"
      [ "pred constr_redeemer(integer::in) is semidet.";
        "pred claim() is semidet.";
        "claim() :- constr_redeemer(1)." ]
  in
  let artifacts = compile_ok source in
  assert_bool "bare integer redeemer is not a Constr: rejects"
    (not (evaluate artifacts (context (int 1))));
  assert_bool "bare bytes redeemer is not a Constr: rejects"
    (not (evaluate artifacts (context (bytes "x"))))

(** {1 Located diagnostics} *)

let test_schema_must_carry_the_tag_in _ =
  let error =
    expect_refusal R.code_schema
      (String.concat "\n"
         [ "pred constr_redeemer(integer::out, integer::out) is semidet.";
           "pred claim(integer::out) is semidet.";
           "claim(N) :- constr_redeemer(1, N)." ])
  in
  assert_bool "diagnostic names the tag pattern position"
    (try ignore (Str.search_forward (Str.regexp "tag") error.R.message 0); true
     with Not_found -> false)

let test_field_schema_terms_are_typed _ =
  (* An unsupported schema type term is refused by the route itself (the
     checker only sees a Named type, which is legal at check time). *)
  let (_ : R.error) =
    expect_refusal R.code_schema
      (String.concat "\n"
         [ "pred constr_redeemer(integer::in, some_blob::out) is semidet.";
           "pred claim() is semidet.";
           "claim() :- constr_redeemer(1, _Blob)." ])
  in
  ()

let test_negative_tag_is_refused _ =
  let error =
    expect_refusal R.code_tag
      (String.concat "\n"
         [ "pred constr_redeemer(integer::in, integer::out) is semidet.";
           "pred claim(integer::out) is semidet.";
           "claim(N) :- constr_redeemer(-1, N)." ])
  in
  assert_equal ~msg:"negative tag reported at its literal span" 3
    error.R.span.S.start_pos.S.line

let test_unsupported_body_goal_is_refused _ =
  let (_ : R.error) =
    expect_refusal R.code_body
    (String.concat "\n"
       [ signatory_decl;
         "pred helper(payment_key_hash::in) is semidet.";
         "pred constr_redeemer(integer::in, payment_key_hash::out) is semidet.";
         "pred claim(payment_key_hash::out) is semidet.";
         "claim(Who) :- constr_redeemer(1, Who), helper(Who)." ])
  in
  ()

let test_mixed_entry_heads_are_refused _ =
  let (_ : R.error) =
    expect_refusal R.code_entry
    (String.concat "\n"
       [ validity_decl;
         "pred constr_redeemer(integer::in) is semidet.";
         "pred claim() is semidet.";
         "claim() :- constr_redeemer(1).";
         "claim() :- tx_validity_lower(L)." ])
  in
  ()

let test_clause_must_open_with_the_schema_goal _ =
  let (_ : R.error) =
    expect_refusal R.code_first_goal
    (String.concat "\n"
       [ validity_decl;
         "pred constr_redeemer(integer::in, integer::out) is semidet.";
         "pred claim(integer::out) is semidet.";
         "claim(L) :- tx_validity_lower(L), L >= 0, constr_redeemer(1, D)." ])
  in
  ()

let test_unground_comparison_is_located_at_the_operand _ =
  (* CLG-07 law: a comparison consumes a variable only after it is ground.
     The declarative check passes the goal (it does not schedule), so the
     route owns the located grounding refusal, at the offending operand. *)
  let error =
    expect_refusal R.code_validity_shape
      (String.concat "\n"
         [ signatory_decl;
           validity_decl;
           "pred constr_redeemer(integer::in, integer::out) is semidet.";
           "pred claim(integer::out) is semidet.";
           "claim(L) :- constr_redeemer(1, _D), tx_validity_lower(L), L >= D." ])
  in
  assert_bool "diagnostic names the unground variable"
    (try
       ignore (Str.search_forward (Str.regexp_string "`D`") error.R.message 0);
       true
     with Not_found -> false);
  assert_equal ~msg:"unground operand line" 5 error.R.span.S.start_pos.S.line

let test_scheduled_checker_still_locates_unground_arithmetic _ =
  (* The scheduling checker (check_program) keeps the CLG-07 law itself:
     CLOG-E2003 at the exact operand position. *)
  expect_checker_error ~scheduled:true "CLOG-E2003" 5 64
    (String.concat "\n"
       [ signatory_decl;
         validity_decl;
         "pred constr_redeemer(integer::in, integer::out) is semidet.";
         "pred claim(integer::out) is semidet.";
         "claim(L) :- constr_redeemer(1, _D), tx_validity_lower(L), L >= D." ])

let test_field_arity_mismatch_is_located_at_parse _ =
  (* Schema arity 1, clause enumerates 2 fields: the declaration IS the
     schema, and the grammar's arity-consistency law refuses the clause at
     its constr_redeemer position. *)
  match
    S.parse ~filename
      (String.concat "\n"
         [ "pred constr_redeemer(integer::in, integer::out) is semidet.";
           "pred claim(integer::out) is semidet.";
           "claim(N) :- constr_redeemer(1, N, Extra)." ])
  with
  | Ok _ -> assert_failure "expected the arity-consistency refusal"
  | Error error ->
      assert_bool "diagnostic names the arity conflict"
        (try
           ignore
             (Str.search_forward
                (Str.regexp_string "conflicting with previously observed arity 2")
                error.S.message 0);
           true
         with Not_found -> false);
      assert_equal ~msg:"clause position" 3 error.S.span.S.start_pos.S.line;
      assert_equal ~msg:"constr_redeemer column" 13
        error.S.span.S.start_pos.S.column

let test_malformed_redeemer_field_is_located_at_check _ =
  (* A string literal in an integer field position: the schema type rejects
     it at the exact token (CLOG-E2002, the checked type law). *)
  let (_ : unit) =
    expect_checker_error "CLOG-E2002" 3 32
    (String.concat "\n"
       [ "pred constr_redeemer(integer::in, integer::out) is semidet.";
         "pred claim(integer::out) is semidet.";
         "claim(N) :- constr_redeemer(1, \"nine\")." ])
  in
  ()

(** {1 Artifact discipline} *)

let test_artifacts_carry_a_source_map_named_by_the_input _ =
  let source =
    String.concat "\n"
      [ "pred constr_redeemer(integer::in) is semidet.";
        "pred claim() is semidet.";
        "claim() :- constr_redeemer(1)." ]
  in
  let outcome = compile_source source in
  let artifacts =
    match outcome.B.Compile.artifacts with
    | Some artifacts -> artifacts
    | None -> assert_failure "expected artifacts"
  in
  let source_map =
    match artifacts.B.Backend_artifacts.source_map_v3 with
    | Some source_map -> source_map
    | None -> assert_failure "the residual must ship its source map"
  in
  assert_bool "the source map names the input file"
    (try ignore (Str.search_forward (Str.regexp_string filename) source_map 0); true
     with Not_found -> false);
  (* Deterministic: the same source compiles to the same residual bytes. *)
  let again = compile_ok source in
  assert_equal ~msg:"deterministic residual" artifacts.B.Backend_artifacts.source_map_v3
    again.B.Backend_artifacts.source_map_v3

(** {1 Regression: non-marked programs are untouched} *)

let test_unmarked_programs_still_route_as_before _ =
  
  let fc01_claim =
    String.concat "\n"
      [ signatory_decl;
        validity_decl;
        "pred beneficiary(payment_key_hash::in) is semidet.";
        "pred fc01_claim(integer::out) is semidet.";
        "beneficiary(\"82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b\").";
        "fc01_claim(Lower) :- beneficiary(Key), tx_signatory(Key), \
         tx_validity_lower(Lower), Lower >= 1000." ]
  in
  let program = checked_program fc01_claim in
  assert_bool "fc01-shaped program is not a constr_redeemer port"
    (not (R.is_constr_redeemer_port program));
  let artifacts =
    match FP.try_compile ~filename fc01_claim with
    | Some outcome -> (
        match outcome.B.Compile.artifacts with
        | Some artifacts -> artifacts
        | None -> assert_failure "fc01-shaped program lost its pre-existing route")
    | None -> assert_failure "fc01-shaped program must still compile"
  in
  let decoded_hex value =
    Bytes.to_string (Option.get (Cabol_common.Hex.decode value))
  in
  let signed =
    context
      ~signatories:[ decoded_hex "82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b" ]
      ~validity_lower:1000 (constr 1 [])
  in
  let unsigned = context ~signatories:[] ~validity_lower:1000 (constr 1 []) in
  assert_bool "fc01 claim policy unchanged (signed at bound accepts)"
    (evaluate artifacts signed);
  assert_bool "fc01 claim policy unchanged (unsigned rejects)"
    (not (evaluate artifacts unsigned));
  (* A declaration without a use is not the marker: the recognizer falls
     through, leaving the program to the pre-existing routes. *)
  let declared_not_used =
    String.concat "\n"
      [ "pred constr_redeemer(integer::in) is semidet.";
        validity_decl;
        "pred other(integer::out) is semidet.";
        "other(L) :- tx_validity_lower(L), L >= 0." ]
  in
  let program = checked_program declared_not_used in
  assert_bool "declaration without a clause use is not the marker"
    (not (R.is_constr_redeemer_port program));
  assert_bool "the recognizer falls through on a declaration without a use"
    (R.try_compile ~filename ~source:declared_not_used program = None)

let test_canonical_plan_shapes _ =
  (* The plan is inspectable: tags, arities, and legs match the clauses. *)
  let source =
    String.concat "\n"
      [ signatory_decl;
        "pred constr_redeemer(integer::in, payment_key_hash::out, \
         payment_key_hash::out) is semidet.";
        "pred claim(payment_key_hash::out) is semidet.";
        "claim(Who) :- constr_redeemer(1, Who, _Peer), tx_signatory(Who).";
        "claim(Key) :- constr_redeemer(0, Key, _Proof), tx_signatory(Key)." ]
  in
  let program = checked_program source in
  match R.build_plan ~filename program with
  | Error error -> assert_failure (R.format_error error)
  | Ok plan ->
      assert_equal ~msg:"entry predicate" "claim" plan.R.entry;
      assert_equal ~msg:"clause count" 2 (List.length plan.R.clauses);
      let tags = List.map (fun (clause : R.clause) -> clause.R.tag) plan.R.clauses in
      assert_equal ~msg:"dispatch tags" [ 1; 0 ] tags;
      List.iter
        (fun (clause : R.clause) ->
          assert_equal ~msg:"exact field arity" 2
            (List.length clause.R.fields))
        plan.R.clauses

(** {1 CLI: the located route refusal reaches the default compile route}

    The route's diagnostics must surface through the product CLI, not only
    at [build_plan] level: [cardalog compile FILE] on a marked-but-malformed
    program must report the located CLOG-E29xx refusal (the
    bounded-auth miss falls through to the family route, whose located
    code is the failure — review F2, gap-closure 2026-10-03). *)

let project_root =
  let rec loop directory =
    if Sys.file_exists (Filename.concat directory "dune-project") then directory
    else
      let parent = Filename.dirname directory in
      if parent = directory then failwith "could not find project root"
      else loop parent
  in
  loop (Filename.dirname Sys.executable_name)

let cardalog_exe =
  Filename.concat project_root "_build/default/src/cardalog/cardalog_main.exe"

let contains_substring needle text =
  let needle_length = String.length needle in
  let rec loop index =
    index + needle_length <= String.length text
    && (String.sub text index needle_length = needle || loop (index + 1))
  in
  needle_length = 0 || loop 0

let status_code = function
  | Unix.WEXITED code -> code
  | Unix.WSIGNALED signal -> 128 + signal
  | Unix.WSTOPPED signal -> 128 + signal

type cli_result = { cli_stdout : string; cli_stderr : string; cli_status : int }

let run_cardalog_cli args =
  let argv = Array.of_list (cardalog_exe :: args) in
  let stdout_channel, stdin_channel, stderr_channel =
    Unix.open_process_args_full cardalog_exe argv (Unix.environment ())
  in
  close_out stdin_channel;
  let read_all channel =
    let buffer = Buffer.create 1024 in
    (try while true do Buffer.add_channel buffer channel 4096 done
     with End_of_file -> ());
    Buffer.contents buffer
  in
  let cli_stdout = read_all stdout_channel in
  let cli_stderr = read_all stderr_channel in
  let cli_status =
    status_code (Unix.close_process_full (stdout_channel, stdin_channel, stderr_channel))
  in
  { cli_stdout; cli_stderr; cli_status }

let test_cli_compile_surfaces_located_route_refusal _ =
  skip_if (not (Sys.file_exists cardalog_exe)) "cardalog_main.exe not built";
  let source =
    String.concat "\n"
      [ "pred constr_redeemer(integer::in, integer::out) is semidet.";
        "pred claim(integer::out) is semidet.";
        "claim(N) :- constr_redeemer(-1, N)." ]
  in
  let input_file = Filename.temp_file "rl_cli_negtag_" ".clog" in
  Fun.protect
    ~finally:(fun () -> try Sys.remove input_file with _ -> ())
    (fun () ->
      let channel = open_out_bin input_file in
      output_string channel source;
      close_out channel;
      let out_uplc = Filename.temp_file "rl_cli_negtag_out_" ".uplc" in
      Fun.protect
        ~finally:(fun () -> try Sys.remove out_uplc with _ -> ())
        (fun () ->
           let result =
             run_cardalog_cli
               [ "compile"; input_file; "-o"; out_uplc; "--source-map" ]
           in
           assert_equal ~msg:"CLI compile exit" 1 result.cli_status;
           (* Lane 94 r25 (ADDENDUM 12(3)(7)): the CLI no longer reaches
              the Constr_redeemer_head route, so the CLOG-E2902
              negative-tag refusal never surfaces; the skeleton gate
              refuses first with the single located retired-surface
              diagnostic. CLOG-E2902 stays pinned at build_plan level. *)
           assert_bool
             "stderr surfaces the retired-surface refusal"
             (contains_substring "CLOG-SURFACE-RETIRED" result.cli_stderr);
           assert_bool
             "the refusal is located at the offending file start"
             (contains_substring
                (Filename.basename input_file ^ ":1:1") result.cli_stderr);
           assert_bool
             "the stale unlocated bounded-auth envelope is replaced"
             (not (contains_substring "CLOG-LC2-E-SIGNATORY" result.cli_stderr));
           (* The temp output pre-exists as an empty file; a refusal
              must leave it empty. *)
           assert_bool "no UPLC artifact"
             ((try (Unix.stat out_uplc).Unix.st_size with Unix.Unix_error _ -> 0)
             = 0)))

(** {1 Diagnostic location/quality (round-2 review F5, F6, F8)} *)

let test_inventory_refusals_locate_the_offender _ =
  (* The unrelated-declaration refusal points at that declaration (F5). *)
  let error =
    expect_refusal R.code_inventory
      (String.concat "\n"
         [ "pred helper(integer::out) is semidet.";
           validity_decl;
           "pred constr_redeemer(integer::in) is semidet.";
           "pred claim() is semidet.";
           "claim() :- constr_redeemer(1), tx_validity_lower(L), L >= 5." ])
  in
  assert_equal ~msg:"unrelated declaration located at its own line" 1
    error.R.span.S.start_pos.S.line;
  (* The facts/queries refusal points at the offending statement (F5). *)
  let error =
    expect_refusal R.code_inventory
      (String.concat "\n"
         [ signatory_decl;
           "pred constr_redeemer(integer::in, payment_key_hash::out) is \
            semidet.";
           "pred claim(payment_key_hash::out) is semidet.";
           "claim(Who) :- constr_redeemer(1, Who), tx_signatory(Who).";
           "tx_signatory(\"82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b\")."
         ])
  in
  assert_equal ~msg:"fact located at its own line" 5
    error.R.span.S.start_pos.S.line

let test_duplicate_tag_locates_the_second_occurrence _ =
  let error =
    expect_refusal R.code_tag
      (String.concat "\n"
         [ signatory_decl;
           "pred constr_redeemer(integer::in, payment_key_hash::out) is \
            semidet.";
           "pred claim(payment_key_hash::out) is semidet.";
           "claim(Who) :- constr_redeemer(1, Who), tx_signatory(Who).";
           "claim(Key) :- constr_redeemer(1, Key), tx_signatory(Key)." ])
  in
  assert_equal ~msg:"duplicate tag located at its second occurrence" 5
    error.R.span.S.start_pos.S.line

let test_bytes_field_deadline_is_refused_by_the_checker_first _ =
  (* Review F8 disposition probe: `L >= Who` with Who a payment_key_hash
     field never reaches the route's validity diagnostic — the checked type
     law refuses it first, located at the operand (so the route's generic
     shape message cannot surface for a bytes-field deadline). *)
  expect_checker_error "CLOG-E2004" 4 64
    (String.concat "\n"
       [ validity_decl;
         "pred constr_redeemer(integer::in, payment_key_hash::out) is \
          semidet.";
         "pred claim() is semidet.";
         "claim() :- constr_redeemer(1, Who), tx_validity_lower(L), L >= Who." ])

let suite =
  "constr_redeemer payload clause schema (R-L)"
  >::: [
         "tag-only head shape" >:: test_tag_only_head_shape;
         "tag+one Int field head shape" >:: test_tag_plus_int_field_shape;
         "tag+bytes field head shape" >:: test_tag_plus_bytes_field_shape;
         "ignore-variable fields head shape" >:: test_ignore_variable_fields_shape;
         "multi-clause tag dispatch" >:: test_multi_clause_dispatch;
         "bound field reaches a body comparison" >::
         test_bound_field_reaches_comparison;
         "non-Constr redeemer fails the pattern" >:: test_non_constr_redeemer_fails;
         "schema tag must be integer::in" >:: test_schema_must_carry_the_tag_in;
         "field schema terms are typed" >:: test_field_schema_terms_are_typed;
         "negative tag refused at its literal" >:: test_negative_tag_is_refused;
         "unsupported body goal refused" >:: test_unsupported_body_goal_is_refused;
         "mixed entry heads refused" >:: test_mixed_entry_heads_are_refused;
         "clause must open with the schema goal" >::
         test_clause_must_open_with_the_schema_goal;
         "unground comparison input located by the route" >::
         test_unground_comparison_is_located_at_the_operand;
         "scheduling checker locates unground arithmetic (CLG-07)" >::
         test_scheduled_checker_still_locates_unground_arithmetic;
         "field arity mismatch located at the clause" >::
         test_field_arity_mismatch_is_located_at_parse;
         "malformed redeemer field located at check" >::
         test_malformed_redeemer_field_is_located_at_check;
         "artifacts carry a source map named by the input" >::
         test_artifacts_carry_a_source_map_named_by_the_input;
         "unmarked programs still route as before" >::
         test_unmarked_programs_still_route_as_before;
         "CLI compile surfaces the located route refusal" >::
         test_cli_compile_surfaces_located_route_refusal;
         "inventory refusals locate the offender" >::
         test_inventory_refusals_locate_the_offender;
         "duplicate tag located at its second occurrence" >::
         test_duplicate_tag_locates_the_second_occurrence;
         "bytes-field deadline refused by the checker first" >::
         test_bytes_field_deadline_is_refused_by_the_checker_first;
         "canonical plan shapes" >:: test_canonical_plan_shapes;
       ]

let () = run_test_tt_main suite
