open OUnit2

module S = Cabol_pascard.Surface_ast
module P = Cabol_pascard.Pascore
module R = Cabol_pascard.Surface_resolve
module B = Cabol_pascard.Surface_bridge
module E = Cabol_pascard.Flagship_envelope
module Ast = Cabol_pascard.Ast
module L = Cabol_pascard.Lower
module Smoke = Cabol_pascard.Smoke
module Arts = Cabol_backend.Backend_artifacts
module Eval = Cabol_backend.Eval_reference
module Fixture = Cabol_kernel.Sc_fixture

let ok_result label = function
  | Ok value -> value
  | Error ds ->
      assert_failure
        (label ^ ": " ^ String.concat " | " (List.map S.diagnostic_to_string ds))

let position ?(offset = 0) line column = { S.offset; line; column }

let span ?(filename = "surface.pas") line column width =
  {
    S.filename;
    start_pos = position ~offset:0 line column;
    end_pos = position ~offset:width line (column + width);
  }

let id ?(filename = "surface.pas") line column spelling =
  { S.spelling; span = span ~filename line column (String.length spelling) }

let int ?(filename = "surface.pas") line column value =
  S.Integer_literal
    { value = Z.of_int value; span = span ~filename line column (string_of_int value |> String.length) }

let named line column spelling = S.Named (id line column spelling)

let parameter line column spelling typ : S.parameter =
  { name = id line column spelling; typ; span = span line column (String.length spelling) }

let declaration ?(mutable_ = true) line column spelling typ : S.declaration =
  { name = id line column spelling; typ; mutable_; span = span line column (String.length spelling) }

let accept line column = S.Accept (span line column 6)

let program ?(parameters = []) ?(types = []) ?(declarations = []) body : S.program =
  let pspan = span 1 1 1 in
  { name = id 1 1 "P"; parameters; types; declarations; body;
    purpose = None; span = pspan }

let has_code code diagnostics = List.exists (fun (d : S.diagnostic) -> d.code = code) diagnostics

let contains ~needle haystack =
  let needle_length = String.length needle in
  let haystack_length = String.length haystack in
  let rec search index =
    if index + needle_length > haystack_length then false
    else if String.sub haystack index needle_length = needle then true
    else search (index + 1)
  in
  needle_length = 0 || search 0

let parsed_program label source =
  match Cabol_pascard.Parse.of_string source with
  | Ok program -> program
  | Error message -> assert_failure (label ^ " parse: " ^ message)

let artifact_equal label expected actual =
  assert_equal ~msg:(label ^ ": UPLC program") expected.Arts.uplc_program
    actual.Arts.uplc_program;
  assert_equal ~msg:(label ^ ": UPLC text") expected.uplc_text actual.uplc_text;
  assert_equal ~msg:(label ^ ": compact UPLC") expected.uplc_compact_text
    actual.uplc_compact_text;
  assert_equal ~msg:(label ^ ": source map") expected.source_map_v3
    actual.source_map_v3;
  assert_equal ~msg:(label ^ ": structural report") expected.structural_report
    actual.structural_report;
  assert_equal ~msg:(label ^ ": fingerprint") expected.build_fingerprint
    actual.build_fingerprint;
  assert_equal ~msg:(label ^ ": residual mode") expected.residual_mode
    actual.residual_mode

let artifact_of_outcome label outcome =
  assert_bool (label ^ ": no error diagnostics")
    (not
       (Cabol_backend.Diagnostic.has_error
          outcome.Cabol_backend.Compile.diagnostics));
  match outcome.Cabol_backend.Compile.artifacts with
  | Some artifact -> artifact
  | None -> assert_failure (label ^ ": no artifact")

let fixture_data ~signatories ~validity_lower ~outputs =
  Fixture.to_script_context_data ~signatories ~validity_lower ~output_addrs:outputs
    (Fixture.c01_accept_fixture ())

let test_public_fc01_typed_artifact_identity _ =
  let public = artifact_of_outcome "public FC01" (Smoke.compile_source E.fc01_source) in
  let legacy =
    artifact_of_outcome "legacy FC01 oracle"
      (Smoke.compile_program (parsed_program "FC01" E.fc01_source))
  in
  artifact_equal "public FC01 equals direct parsed-program baseline" legacy public

let test_public_fc01_same_artifact_differential _ =
  let artifact =
    artifact_of_outcome "public FC01 differential"
      (Smoke.compile_source E.fc01_source)
  in
  let evaluate label data =
    let outcome = Eval.evaluate_validator_with_data artifact data in
    assert_bool (label ^ " rejects evaluation error")
      (not (Eval.is_unsupported outcome));
    outcome
  in
  assert_bool "FC01 positive accepts"
    (Eval.is_unit_success
       (evaluate "positive"
          (fixture_data ~signatories:[ "ben" ] ~validity_lower:1000
             ~outputs:[ ("ben", 40) ])));
  List.iter
    (fun (label, data) ->
      assert_bool (label ^ " rejects") (Eval.is_failure (evaluate label data)))
    [ ( "bad signer",
        fixture_data ~signatories:[ "other" ] ~validity_lower:1000
          ~outputs:[ ("ben", 40) ] );
      ( "early validity",
        fixture_data ~signatories:[ "ben" ] ~validity_lower:999
          ~outputs:[ ("ben", 40) ] );
      ( "underpayment",
        fixture_data ~signatories:[ "ben" ] ~validity_lower:1000
          ~outputs:[ ("ben", 39) ] ) ]

let test_public_fc01_typed_authority_fail_closed _ =
  (* adv0821 S3: this test used to pin the typed fast-path's exact-shape
     refusal — a reordered FC01 (same legs, different order) was rejected
     with PASC-P3-E900 because the fixture recognizer demanded one token
     order. That recognizer no longer dispatches; the general compiler
     route owns the shape, and a reordered FC01 is the same [Lower.Scalar]
     plan ("legacy order-insensitive plan remains an artifact" below), so
     the public route now compiles it — byte-identical to the
     parsed-program baseline. Nothing is baked: whatever literals the
     source states are the literals compiled. *)
  let reordered =
    "program CanonicalClaim;\n"
    ^ "begin\n"
    ^ "  require Context.Validity.StartsAtOrAfter(1000);\n"
    ^ "  require Context.Tx.SignedBy(ben);\n"
    ^ "  require Context.Tx.ValuePaidToAtLeast(ben, 40);\n"
    ^ "  accept\n"
    ^ "end.\n"
  in
  let parsed = parsed_program "reordered FC01" reordered in
  let legacy = Smoke.compile_program parsed in
  assert_equal ~msg:"legacy order-insensitive plan remains an artifact" true
    (Option.is_some legacy.Cabol_backend.Compile.artifacts);
  let public = Smoke.compile_source reordered in
  assert_equal ~msg:"reordered FC01 compiles through the general route" true
    (Option.is_some public.Cabol_backend.Compile.artifacts);
  let public_artifact =
    artifact_of_outcome "public reordered FC01" public
  in
  let legacy_artifact =
    artifact_of_outcome "legacy reordered FC01" legacy
  in
  artifact_equal "public reordered FC01 equals parsed-program baseline"
    legacy_artifact public_artifact

let test_public_fc03_typed_artifact_identity_and_differential _ =
  (* Keep one public artifact for both identity and semantic evaluation. *)
  let public = artifact_of_outcome "public FC03" (Smoke.compile_source E.fc03_source) in
  let baseline =
    artifact_of_outcome "legacy FC03 oracle"
      (Smoke.compile_program (parsed_program "FC03" E.fc03_source))
  in
  artifact_equal "public FC03 equals direct parsed-program baseline" baseline public;
  let evaluate label data =
    let outcome = Eval.evaluate_validator_with_data public data in
    assert_bool (label ^ " is not Unsupported") (not (Eval.is_unsupported outcome));
    outcome
  in
  assert_bool "FC03 two authorized signers accept"
    (Eval.is_unit_success
       (evaluate "FC03 positive"
          (fixture_data ~signatories:[ "a1"; "a3" ] ~validity_lower:1000
             ~outputs:[ ("a1", 40) ])));
  assert_bool "FC03 one authorized signer rejects"
    (Eval.is_failure
       (evaluate "FC03 negative"
          (fixture_data ~signatories:[ "a1" ] ~validity_lower:1000
             ~outputs:[ ("a1", 40) ])))

let test_public_fc03_typed_authority_fail_closed _ =
  (* adv0821 S3: as above — the doubled header separator used to be a
     near-miss the typed token-alignment recognizer rejected (PASC-P3-E901)
     even though Menhir parses it to the exact Threshold plan. With the
     general route owning dispatch it compiles, identical to the
     parsed-program baseline. *)
  let near_miss =
    "program CanonicalThreshold;;\n"
    ^ "begin\n"
    ^ "  require Context.Tx.SignerCountAtLeast(2, a1, a2, a3);\n"
    ^ "  accept\n"
    ^ "end.\n"
  in
  let parsed =
    match Cabol_pascard.Parse.menhir_of_string near_miss with
    | Ok program -> program
    | Error message -> assert_failure ("near-miss FC03 Menhir parse: " ^ message)
  in
  (match L.lower_program parsed with
   | Ok
       (L.Cardano
         (L.Threshold { threshold = 2; authorized = [ "a1"; "a2"; "a3" ] })) ->
       ()
   | _ -> assert_failure "near-miss FC03 did not retain the exact legacy threshold plan");
  let legacy = Smoke.compile_program parsed in
  assert_equal ~msg:"legacy FC03 threshold plan remains an artifact" true
    (Option.is_some legacy.Cabol_backend.Compile.artifacts);
  let public = Smoke.compile_source near_miss in
  assert_equal ~msg:"doubled-header FC03 compiles through the general route"
    true
    (Option.is_some public.Cabol_backend.Compile.artifacts);
  artifact_equal "public near-miss FC03 equals parsed-program baseline"
    (artifact_of_outcome "legacy near-miss FC03" legacy)
    (artifact_of_outcome "public near-miss FC03" public)

let test_public_fc03_same_name_non_candidates _ =
  let assert_matches label source =
    let public = artifact_of_outcome (label ^ " public") (Smoke.compile_source source) in
    let baseline =
      artifact_of_outcome (label ^ " baseline")
        (Smoke.compile_program (parsed_program (label ^ " parse") source))
    in
    artifact_equal (label ^ " public equals baseline") baseline public
  in
  assert_matches "Wirth scalar CanonicalThreshold"
    ("program CanonicalThreshold;\n"
     ^ "begin\n"
     ^ "  require (1 = 1);\n"
     ^ "  accept\n"
     ^ "end.\n");
  assert_matches "line-form CanonicalThreshold"
    ("program CanonicalThreshold\n"
     ^ "require-eq 1 1\n"
     ^ "accept\n");
  assert_matches "legacy FC01 alias"
    ("program LegacyClaim\n"
     ^ "require-tx-signed-by ben\n"
     ^ "require-tx-lower-bound 1000\n"
     ^ "require-tx-value-paid-to ben 40\n"
     ^ "accept\n")

let test_public_line_form_canonical_claim_non_regression _ =
  let source =
    "program CanonicalClaim\n"
    ^ "require-tx-signed-by ben\n"
    ^ "require-tx-lower-bound 1000\n"
    ^ "require-tx-value-paid-to ben 40\n"
    ^ "accept\n"
  in
  let public = artifact_of_outcome "line-form CanonicalClaim public"
      (Smoke.compile_source source)
  in
  let baseline = artifact_of_outcome "line-form CanonicalClaim baseline"
      (Smoke.compile_program (parsed_program "line-form CanonicalClaim" source))
  in
  artifact_equal "line-form CanonicalClaim public equals baseline" baseline public

let test_public_wirth_scalar_canonical_claim_non_regression _ =
  let source =
    "program CanonicalClaim;\n"
    ^ "begin\n"
    ^ "  require (1 = 1);\n"
    ^ "  accept\n"
    ^ "end.\n"
  in
  let public = artifact_of_outcome "Wirth scalar CanonicalClaim public"
      (Smoke.compile_source source)
  in
  let baseline = artifact_of_outcome "Wirth scalar CanonicalClaim baseline"
      (Smoke.compile_program (parsed_program "Wirth scalar CanonicalClaim" source))
  in
  artifact_equal "Wirth scalar CanonicalClaim public equals baseline" baseline public

let test_exact_spans_and_z _ =
  let filename = "examples/p3.pas" in
  let source_span = span ~filename 4 9 4 in
  let e = S.Integer_literal { value = Z.of_string "12345678901234567890"; span = source_span } in
  assert_equal filename source_span.filename;
  assert_equal 4 source_span.start_pos.line;
  assert_equal 9 source_span.start_pos.column;
  assert_equal 4 source_span.end_pos.line;
  assert_equal 13 source_span.end_pos.column;
  assert_equal (Z.of_string "12345678901234567890")
    (match e with S.Integer_literal { value; _ } -> value | _ -> Z.zero)

let test_mixed_case_nested_and_unknown _ =
  let variable = declaration 2 3 "Amount" (S.Scalar S.Integer) in
  let body =
    [ S.Assign
        {
          target = id 5 5 "aMoUnT";
          value = int 5 14 7;
          span = span 5 5 16;
        } ]
  in
  let resolved = ok_result "mixed case" (R.resolve (program ~declarations:[ variable ] body)) in
  (match resolved.body with
  | [ P.Assign { target; value = P.Integer_literal (n, _); _ } ] ->
      assert_equal "Amount" target.spelling;
      assert_equal (Z.of_int 7) n
  | _ -> assert_failure "mixed-case assignment did not resolve");
  let outer = declaration 2 3 "X" (S.Scalar S.Integer) in
  let inner = declaration 4 5 "x" (S.Scalar S.Integer) in
  let nested =
    S.Block
      {
        declarations = [ inner ];
        body =
          [ S.Assign
              {
                target = id 6 7 "X";
                value = int 6 9 2;
                span = span 6 7 4;
              } ];
        span = span 4 1 20;
      }
  in
  let nested_result = ok_result "nested scope" (R.resolve (program ~declarations:[ outer ] [ nested ])) in
  (match nested_result.body with
  | [ P.Block { body = [ P.Assign { target = inner_target; _ } ]; _ } ] ->
      assert_equal "x" inner_target.spelling
  | _ -> assert_failure "nested scope did not select inner declaration");
  let unknown =
    S.Assign
      {
        target = id 8 4 "missing";
        value = int 8 14 1;
        span = span 8 4 11;
      }
  in
  match R.resolve (program [ unknown ]) with
  | Error diagnostics -> assert_bool "unknown name" (has_code "PASC-P3-E002" diagnostics)
  | Ok _ -> assert_failure "unknown name was accepted"

let test_duplicates_immutable_and_nominal_mismatch _ =
  let duplicate =
    program
      ~parameters:[ parameter 2 3 "Value" (S.Scalar S.Integer);
                    parameter 3 3 "vALue" (S.Scalar S.Integer) ]
      [ accept 5 1 ]
  in
  (match R.resolve duplicate with
  | Error diagnostics ->
      assert_bool "duplicate diagnostic" (has_code "PASC-P3-E001" diagnostics);
      let duplicate = List.find (fun (d : S.diagnostic) -> d.code = "PASC-P3-E001") diagnostics in
      assert_equal (Some (span 2 3 5)) duplicate.related
  | Ok _ -> assert_failure "case-only duplicate was accepted");
  let parameter = parameter 2 3 "Amount" (S.Scalar S.Integer) in
  let assignment =
    S.Assign
      {
        target = id 7 2 "AMOUNT";
        value = int 7 11 4;
        span = span 7 2 13;
      }
  in
  (match R.resolve (program ~parameters:[ parameter ] [ assignment ]) with
  | Error diagnostics ->
      let d = List.find (fun (d : S.diagnostic) -> d.code = "PASC-P3-E003") diagnostics in
      assert_equal (span 7 2 6) d.primary;
      assert_equal (Some (span 2 3 6)) d.related;
      assert_bool "immutable assignment says binding"
        (contains ~needle:"immutable binding" d.message);
      assert_bool "immutable assignment does not claim parameter"
        (not (contains ~needle:"immutable parameter" d.message))
  | Ok _ -> assert_failure "parameter assignment was accepted");
  let immutable_declaration = declaration ~mutable_:false 2 1 "fee" (S.Scalar S.Lovelace) in
  let immutable_assignment =
    S.Assign
      {
        target = id 7 2 "FEE";
        value = S.Lovelace_literal { value = Z.of_int 4; span = span 7 6 1 };
        span = span 7 2 7;
      }
  in
  (match R.resolve (program ~declarations:[ immutable_declaration ] [ immutable_assignment ]) with
  | Error diagnostics ->
      let d = List.find (fun (d : S.diagnostic) -> d.code = "PASC-P3-E003") diagnostics in
      assert_bool "immutable declaration says binding"
        (contains ~needle:"immutable binding" d.message)
  | Ok _ -> assert_failure "immutable declaration assignment was accepted");
  let mismatch =
    S.Assign
      {
        target = id 6 2 "fee";
        value = int 6 8 4;
        span = span 6 2 10;
      }
  in
  match R.resolve (program ~declarations:[ declaration 2 1 "fee" (S.Scalar S.Lovelace) ] [ mismatch ]) with
  | Error diagnostics -> assert_bool "ledger nominal mismatch" (has_code "PASC-P3-E004" diagnostics)
  | Ok _ -> assert_failure "Integer was implicitly accepted as Lovelace"

let variant_type line column name labels : S.type_decl =
  let constructors =
    List.map
      (fun (label, fields) : S.constructor ->
        { label = id line column label; fields; span = span line column (String.length label) })
      labels
  in
  { name = id line column name; kind = S.Variant constructors; span = span line column (String.length name) }

let case_arm line column label body : S.case_arm =
  { label = id line column label; bindings = []; body; span = span line column (String.length label) }

let test_scrutinee_scoped_constructors _ =
  let left = variant_type 2 1 "Left" [ ("Ready", []); ("Done", []) ] in
  let right = variant_type 3 1 "Right" [ ("Ready", []); ("Other", []) ] in
  let item = parameter 5 1 "item" (named 5 8 "LEFT") in
  let scrutinee = S.Identifier (id 8 3 "ITEM") in
  let case =
    S.Case
      {
        scrutinee;
        arms = [ case_arm 9 5 "READY" [ accept 9 14 ] ];
        default = [ accept 10 5 ];
        span = span 8 1 35;
      }
  in
  (match left with
  | { S.name; _ } ->
      assert_equal (2, 1) (name.S.span.start_pos.line, name.S.span.start_pos.column));
  (match case with
  | S.Case { arms = [ arm ]; _ } ->
      assert_equal (9, 5) (arm.S.label.span.start_pos.line, arm.S.label.span.start_pos.column)
  | _ -> assert_failure "case construction failed");
  let resolved = ok_result "scoped constructor" (R.resolve (program ~parameters:[ item ] ~types:[ left; right ] [ case ])) in
  (match resolved.body with
  | [ P.Case { arms = [ { constructor; _ } ]; _ } ] ->
      assert_equal "Ready" constructor.spelling;
      assert_equal 0 constructor.owner.id;
      assert_equal "Left" constructor.owner.spelling
  | _ -> assert_failure "scoped constructor did not resolve");
  let wrong =
    match case with
    | S.Case fields ->
        S.Case { fields with arms = [ case_arm 9 5 "Other" [ accept 9 14 ] ] }
    | _ -> assert_failure "case construction failed"
  in
  (match R.resolve (program ~parameters:[ item ] ~types:[ left; right ] [ wrong ]) with
  | Error diagnostics -> assert_bool "wrong constructor type" (has_code "PASC-P3-E008" diagnostics)
  | Ok _ -> assert_failure "wrong-type constructor was accepted");
  let duplicate =
    match case with
    | S.Case fields ->
        S.Case
          { fields with
            arms =
              [ case_arm 9 5 "Ready" [ accept 9 14 ];
                case_arm 10 5 "ready" [ accept 10 14 ] ] }
    | _ -> assert_failure "case construction failed"
  in
  (match R.resolve (program ~parameters:[ item ] ~types:[ left; right ] [ duplicate ]) with
  | Error diagnostics -> assert_bool "duplicate case label" (has_code "PASC-P3-E009" diagnostics)
  | Ok _ -> assert_failure "duplicate case label was accepted");
  let unknown =
    match case with
    | S.Case fields ->
        S.Case { fields with arms = [ case_arm 9 5 "Missing" [ accept 9 14 ] ] }
    | _ -> assert_failure "case construction failed"
  in
  (match R.resolve (program ~parameters:[ item ] ~types:[ left; right ] [ unknown ]) with
  | Error diagnostics -> assert_bool "unknown constructor" (has_code "PASC-P3-E007" diagnostics)
  | Ok _ -> assert_failure "unknown constructor was accepted");
  let duplicate_type = variant_type 12 1 "Duplicate" [ ("Ready", []); ("ready", []) ] in
  match R.resolve (program ~types:[ duplicate_type ] [ accept 14 1 ]) with
  | Error diagnostics -> assert_bool "duplicate constructor" (has_code "PASC-P3-E006" diagnostics)
  | Ok _ -> assert_failure "duplicate constructor was accepted"

let parallel_fixture () =
  let variable = declaration 2 1 "n" (S.Scalar S.Integer) in
  program ~declarations:[ variable ]
    [ S.Assign
        {
          target = id 4 1 "N";
          value = int 4 5 42;
          span = span 4 1 5;
        } ]

let test_parallel_determinism _ =
  let source = parallel_fixture () in
  let jobs = Array.init 16 (fun _ -> Domain.spawn (fun () -> R.resolve source)) in
  let results = Array.map Domain.join jobs |> Array.to_list in
  match results with
  | [] -> assert_failure "no parallel results"
  | first :: rest -> List.iter (fun result -> assert_equal first result) rest

let test_public_flagship_parallel_determinism _ =
  let fc01_baseline_outcome = Smoke.compile_source E.fc01_source in
  let fc03_baseline_outcome = Smoke.compile_source E.fc03_source in
  let jobs =
    Array.init 32 (fun slot ->
        let kind, index, source =
          if slot < 16 then "FC01", slot + 1, E.fc01_source
          else "FC03", slot - 15, E.fc03_source
        in
        (kind, index,
         Domain.spawn (fun () ->
             try Ok (Smoke.compile_source source)
             with exn -> Error (Printexc.to_string exn))))
  in
  let joined =
    Array.to_list jobs
    |> List.map (fun (kind, index, domain) ->
           let result =
             try Domain.join domain
             with exn -> Error (Printexc.to_string exn)
           in
           (kind, index, result))
  in
  let failures = ref [] in
  let attempt label f =
    try f () with exn -> failures := (label ^ ": " ^ Printexc.to_string exn) :: !failures
  in
  let artifact label outcome =
    try Some (artifact_of_outcome label outcome)
    with exn ->
      failures := (label ^ ": " ^ Printexc.to_string exn) :: !failures;
      None
  in
  let fc01_baseline = artifact "FC01 sequential baseline" fc01_baseline_outcome in
  let fc03_baseline = artifact "FC03 sequential baseline" fc03_baseline_outcome in
  List.iter
    (fun (label, baseline) ->
      match baseline with
      | Some artifact ->
          attempt (label ^ ": source_map_v3") (fun () ->
              assert_equal ~msg:(label ^ ": source_map_v3 must be None") None
                artifact.Arts.source_map_v3)
      | None -> ())
    [ ("FC01 sequential baseline", fc01_baseline);
      ("FC03 sequential baseline", fc03_baseline) ];
  List.iter
    (fun (kind, index, result) ->
      let label = Printf.sprintf "%s worker %d" kind index in
      match result with
      | Error message -> failures := (label ^ ": " ^ message) :: !failures
      | Ok outcome -> (
          match artifact label outcome with
          | None -> ()
          | Some artifact ->
              attempt (label ^ ": source_map_v3") (fun () ->
                  assert_equal ~msg:(label ^ ": source_map_v3 must be None") None
                    artifact.Arts.source_map_v3);
              (match if kind = "FC01" then fc01_baseline else fc03_baseline with
              | Some baseline ->
                  attempt (label ^ ": artifact mismatch") (fun () ->
                      artifact_equal label baseline artifact)
              | None -> ())))
    joined;
  match List.rev !failures with
  | [] -> ()
  | failures -> assert_failure (String.concat "\n" failures)

let bridge_ok label filename source =
  match B.of_string ~filename source with
  | Ok program -> program
  | Error error -> assert_failure (label ^ ": " ^ B.error_to_string error)

let test_bridge_fc01_fc03_and_formatter _ =
  let fc01 = bridge_ok "FC01" "fixtures/fc01.pascard" E.fc01_source in
  let fc03 = bridge_ok "FC03" "fixtures/fc03.pascard" E.fc03_source in
  assert_equal "fixtures/fc01.pascard" fc01.name_span.filename;
  assert_equal 1 fc01.name_span.start_pos.line;
  assert_equal 9 fc01.name_span.start_pos.column;
  (match fc01.parameters with
  | [binding] ->
      assert_equal "Context" binding.spelling;
      assert_bool "bridge context parameter is immutable" binding.immutable;
      (match binding.typ with
      | P.Scalar P.ScriptContext -> ()
      | _ -> assert_failure "bridge context parameter is not ScriptContext");
      assert_equal "fixtures/fc01.pascard" binding.declaration_span.filename;
      assert_equal (3, 11)
        (binding.declaration_span.start_pos.line, binding.declaration_span.start_pos.column);
      assert_equal (3, 18)
        (binding.declaration_span.end_pos.line, binding.declaration_span.end_pos.column)
  | _ -> assert_failure "FC01 context parameter shape changed");
  (match fc03.parameters with
  | [ binding ] ->
      assert_equal "Context" binding.spelling;
      assert_bool "FC03 bridge context parameter is immutable" binding.immutable;
      (match binding.typ with
      | P.Scalar P.ScriptContext -> ()
      | _ -> assert_failure "FC03 context parameter is not ScriptContext");
      assert_equal "fixtures/fc03.pascard" binding.declaration_span.filename;
      assert_equal 3 binding.declaration_span.start_pos.line;
      assert_bool "FC03 context declaration span is useful"
        (binding.declaration_span.start_pos.column
        < binding.declaration_span.end_pos.column)
  | _ -> assert_failure "FC03 context parameter shape changed");
  (match fc01.body with
  | P.Require (P.Signed_by (P.Payment_key_hash_literal (_, pkh_span)), span) :: _ ->
      assert_equal 3 span.start_pos.line;
      assert_equal 3 span.start_pos.column;
      assert_equal 35 span.end_pos.column;
      assert_equal (3, 31) (pkh_span.start_pos.line, pkh_span.start_pos.column);
      assert_equal 34 pkh_span.end_pos.column
  | _ -> assert_failure "FC01 requirement span missing");
  (match fc01.body with
  | [ P.Require (P.Signed_by (P.Payment_key_hash_literal ("ben", _)), _);
      P.Require (P.Validity_starts_at_or_after (P.Posix_time_literal (n, time_span)), _);
      P.Require (P.Value_paid_to_at_least
          (P.Payment_key_hash_literal ("ben", pkh_span), P.Lovelace_literal (amount, amount_span)),
        value_span);
      P.Accept accept_span ] ->
      assert_equal (Z.of_int 1000) n;
      assert_equal (Z.of_int 40) amount;
      assert_equal (4, 44) (time_span.start_pos.line, time_span.start_pos.column);
      assert_equal 48 time_span.end_pos.column;
      assert_equal (5, 41) (pkh_span.start_pos.line, pkh_span.start_pos.column);
      assert_equal 44 pkh_span.end_pos.column;
      assert_equal (5, 46) (amount_span.start_pos.line, amount_span.start_pos.column);
      assert_equal 48 amount_span.end_pos.column;
      assert_equal (5, 3) (value_span.start_pos.line, value_span.start_pos.column);
      assert_equal 49 value_span.end_pos.column;
      assert_equal (6, 3) (accept_span.start_pos.line, accept_span.start_pos.column);
      assert_equal 9 accept_span.end_pos.column
  | _ -> assert_failure "FC01 typed scalar shape changed");
  assert_equal (7, 5) (fc01.span.end_pos.line, fc01.span.end_pos.column);
  (match fc03.body with
  | [ P.Require (P.Signer_count_at_least
          (P.Integer_literal (threshold, threshold_span), signers), requirement_span);
      P.Accept accept_span ] ->
      assert_equal (Z.of_int 2) threshold;
      assert_equal [ "a1"; "a2"; "a3" ]
        (List.map
           (function
             | P.Payment_key_hash_literal (name, _) -> name
             | _ -> "bad")
           signers);
      List.iter
        (function
          | P.Payment_key_hash_literal (_, signer_span) ->
              assert_equal "fixtures/fc03.pascard" signer_span.filename;
              assert_equal 3 signer_span.start_pos.line;
              assert_bool "FC03 signer span is useful"
                (signer_span.start_pos.column < signer_span.end_pos.column)
          | _ -> assert_failure "FC03 authorized signer is not a literal")
        signers;
      assert_equal "fixtures/fc03.pascard" threshold_span.filename;
      assert_equal 3 threshold_span.start_pos.line;
      assert_bool "FC03 threshold span is useful"
        (threshold_span.start_pos.column < threshold_span.end_pos.column);
      assert_equal "fixtures/fc03.pascard" requirement_span.filename;
      assert_equal 3 requirement_span.start_pos.line;
      assert_bool "FC03 requirement span is useful"
        (requirement_span.start_pos.column < requirement_span.end_pos.column);
      assert_equal "fixtures/fc03.pascard" accept_span.filename;
      assert_equal 4 accept_span.start_pos.line
  | _ -> assert_failure "FC03 typed scalar shape changed");
  let parsed =
    match Cabol_pascard.Parse.menhir_of_string E.fc01_source with
    | Ok p -> p
    | Error message -> assert_failure message
  in
  let formatted =
    match Cabol_pascard.Pretty.wirth_program parsed with
    | Ok source -> source
    | Error message -> assert_failure message
  in
  let reparsed =
    match Cabol_pascard.Parse.menhir_of_string formatted with
    | Ok p -> p
    | Error message -> assert_failure message
  in
  assert_equal parsed reparsed;
  let formatted_again =
    match Cabol_pascard.Pretty.wirth_program reparsed with
    | Ok source -> source
    | Error message -> assert_failure message
  in
  assert_equal formatted formatted_again;
  let bridged_again = bridge_ok "formatted FC01" "formatted/fc01.pascard" formatted in
  assert_bool "formatted bridge preserves semantics" (P.equal_semantic fc01 bridged_again)

let test_bridge_mixed_case_fc01 _ =
  let source =
    "PROGRAM   cAnOnIcAlClAiM ;\n"
    ^ "BeGiN\n"
    ^ "  ReQuIrE cOnTeXt . tX . sIgNeDbY ( ben ) ;\n"
    ^ "\tReQuIrE   CONTEXT . Validity . startsAtOrAfter ( 1000 ) ;\n"
    ^ "ReQuIrE Context . TX . VALUEPAIDTOATLEAST ( ben , 40 ) ;\n"
    ^ " AcCePt\n"
    ^ "EnD .\n"
  in
  let parsed =
    match Cabol_pascard.Parse.menhir_of_string source with
    | Ok parsed -> parsed
    | Error message -> assert_failure ("mixed-case normal parse failed: " ^ message)
  in
  assert_equal "cAnOnIcAlClAiM" parsed.name;
  let program = bridge_ok "mixed-case FC01" "mixed/fc01.pascard" source in
  assert_equal "cAnOnIcAlClAiM" program.name;
  (match program.parameters with
  | [binding] ->
      (match binding.typ with
      | P.Scalar P.ScriptContext -> ()
      | _ -> assert_failure "mixed-case context parameter is not ScriptContext");
      assert_equal "cOnTeXt" binding.spelling;
      assert_bool "mixed-case context parameter is immutable" binding.immutable;
      assert_equal "mixed/fc01.pascard" binding.declaration_span.filename;
      assert_equal (3, 11)
        (binding.declaration_span.start_pos.line, binding.declaration_span.start_pos.column);
      assert_equal (3, 18)
        (binding.declaration_span.end_pos.line, binding.declaration_span.end_pos.column)
  | _ -> assert_failure "mixed-case context parameter shape changed");
  (match program.body with
  | [ P.Require (P.Signed_by (P.Payment_key_hash_literal ("ben", _)), _);
      P.Require (P.Validity_starts_at_or_after (P.Posix_time_literal (time, _)), _);
      P.Require
        (P.Value_paid_to_at_least
           (P.Payment_key_hash_literal ("ben", _), P.Lovelace_literal (amount, _)), _);
      P.Accept _ ] ->
      assert_equal (Z.of_int 1000) time;
      assert_equal (Z.of_int 40) amount
  | _ -> assert_failure "mixed-case FC01 typed scalar shape changed")

let assert_bridge_diag label source code =
  match B.of_string ~filename:(label ^ ".pas") source with
  | Error (B.Diagnostics diagnostics) ->
      assert_equal [ code ] (List.map (fun (d : S.diagnostic) -> d.code) diagnostics);
      let rendered = B.error_to_string (B.Diagnostics diagnostics) in
      List.iter
        (fun forbidden ->
          assert_bool (label ^ " diagnostic contains no " ^ forbidden)
            (not (contains ~needle:forbidden rendered)))
        [ "residual SC surface"; "Residual_sc_surface"; "residual-scanner";
          "residual scanner"; "scanner route"; "residual route";
          "scanner stamp"; "residual stamp" ]
  | Error error ->
      assert_failure (label ^ ": expected P3 diagnostics, got " ^ B.error_to_string error)
  | Ok _ -> assert_failure (label ^ ": unsupported source was admitted")

let test_bridge_fail_closed _ =
  assert_bridge_diag "legacy" "program CanonicalClaim;\nbegin\nrequire-tx-signed-by ben;\naccept\nend.\n" "PASC-P3-E900";
  assert_bridge_diag "bound" "program Bounds\nbound xs 3\naccept\n" "PASC-P3-E900";
  assert_bridge_diag "list" "program Lists\nbound xs 3\nlist xs 1 2\naccept\n" "PASC-P3-E900";
  assert_bridge_diag "threshold" "program ThresholdCase\nparams ctx\nthreshold 1 of 2\naccept\n" "PASC-P3-E900";
  assert_bridge_diag "scalar" "program Scalar\nrequire-eq 1 1\naccept\n" "PASC-P3-E900";
  let malformed = "program Broken;\nbegin\n  require Context.Tx.SignedBy(ben)\n" in
  let normal_message =
    match Cabol_pascard.Parse.menhir_of_string malformed with
    | Error message -> message
    | Ok _ -> assert_failure "malformed source unexpectedly parsed"
  in
  match B.of_string ~filename:"malformed.pas" malformed with
  | Error (B.Parse_error { filename; message }) ->
      assert_equal "malformed.pas" filename;
      assert_equal normal_message message;
      assert_bool "normal parser error code" (contains ~needle:"PASC-E" message);
      assert_bool "normal parser error line" (contains ~needle:"line" message);
      assert_bool "normal parser error column" (contains ~needle:"column" message);
      assert_bool "rendered parse error includes caller filename"
        (contains ~needle:"malformed.pas" (B.error_to_string (B.Parse_error { filename; message })))
  | Error error -> assert_failure ("malformed source was not parser error: " ^ B.error_to_string error)
  | Ok _ -> assert_failure "malformed source was accepted"

let suite =
  "p3-surface-core"
  >::: [
         "exact spans and Z" >:: test_exact_spans_and_z;
         "mixed case nested unknown" >:: test_mixed_case_nested_and_unknown;
         "duplicates immutable nominal" >:: test_duplicates_immutable_and_nominal_mismatch;
         "scoped constructors" >:: test_scrutinee_scoped_constructors;
         "parallel determinism" >:: test_parallel_determinism;
         "public flagship parallel determinism" >:: test_public_flagship_parallel_determinism;
         "canonical bridge and formatter" >:: test_bridge_fc01_fc03_and_formatter;
         "mixed-case canonical bridge" >:: test_bridge_mixed_case_fc01;
         "bridge fail closed" >:: test_bridge_fail_closed;
         "public FC01 typed artifact identity" >:: test_public_fc01_typed_artifact_identity;
         "public FC01 same-artifact differential" >:: test_public_fc01_same_artifact_differential;
         "public FC01 typed authority fail-closed" >:: test_public_fc01_typed_authority_fail_closed;
         "public FC03 typed artifact identity and differential"
         >:: test_public_fc03_typed_artifact_identity_and_differential;
         "public FC03 typed authority fail-closed"
         >:: test_public_fc03_typed_authority_fail_closed;
         "public FC03 same-name non-candidates"
         >:: test_public_fc03_same_name_non_candidates;
         "public line-form CanonicalClaim non-regression"
         >:: test_public_line_form_canonical_claim_non_regression;
         "public Wirth scalar CanonicalClaim non-regression"
         >:: test_public_wirth_scalar_canonical_claim_non_regression;
       ]

let () = run_test_tt_main suite
