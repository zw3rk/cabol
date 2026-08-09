open OUnit2

module V2 = Cabol_pascard.Canonical_v2
module S = Cabol_pascard.Surface_ast
module P = Cabol_pascard.Pascore

let source =
  {|program CanonicalRecoveryVaultV2;
params Context
type RecoveryAction = (Claim, Cancel);
begin
  case Context.Redeemer of
  Claim: begin
    require Context.Tx.SignedBy(beneficiary);
    require Context.Validity.StartsAtOrAfter(1000);
    require Context.Tx.ValuePaidToAtLeast(beneficiary, 40);
    accept
  end;
  Cancel: begin
    require Context.Tx.SignedBy(custodian);
    accept
  end
  end
end.|}

let parsed source =
  match V2.parse ~filename:"recovery-v2.pascard" source with
  | Ok parsed -> parsed
  | Error error ->
      assert_failure (Cabol_pascard.Surface_bridge.error_to_string error)

let diagnostics source =
  match V2.parse ~filename:"recovery-v2.pascard" source with
  | Ok _ -> assert_failure "source unexpectedly parsed"
  | Error (Cabol_pascard.Surface_bridge.Diagnostics diagnostics) -> diagnostics
  | Error error ->
      assert_failure
        ("expected located diagnostics, got "
        ^ Cabol_pascard.Surface_bridge.error_to_string error)

let has_code code diagnostics =
  List.exists (fun (d : S.diagnostic) -> String.equal d.code code) diagnostics

let diagnostic code diagnostics =
  match List.find_opt (fun (d : S.diagnostic) -> d.S.code = code) diagnostics with
  | Some diagnostic -> diagnostic
  | None -> assert_failure ("missing diagnostic " ^ code)

let test_typed_action_case _ =
  let value = parsed source in
  assert_equal 1 (List.length value.surface.S.actions);
  let action = List.hd value.surface.S.actions in
  assert_equal "RecoveryAction" action.S.name.S.spelling;
  assert_equal 3 action.S.span.S.start_pos.line;
  assert_equal [ "Claim"; "Cancel" ]
    (List.map (fun (constructor : S.ident) -> constructor.S.spelling)
       action.S.constructors);
  assert_equal 1 (List.length value.typed.P.actions);
  let typed_action = List.hd value.typed.P.actions in
  assert_equal "RecoveryAction" typed_action.P.spelling;
  assert_equal [ ("Claim", 0); ("Cancel", 1) ]
    (List.map
       (fun (constructor : P.v2_action_constructor) ->
         constructor.P.spelling, constructor.P.tag)
       typed_action.P.constructors);
  match value.surface.S.body, value.typed.P.body with
  | [ S.V2_case { scrutinee; arms; _ } ],
    [ P.V2_case
        { scrutinee = typed_scrutinee; action = case_action; arms = typed_arms; _ } ] ->
      assert_equal 2 (List.length arms);
      assert_equal 2 (List.length typed_arms);
      (match scrutinee with
       | S.Context_redeemer { context; projection; action_type; span } ->
           assert_equal "Context" context.S.spelling;
           assert_equal "Redeemer" projection.S.spelling;
           assert_equal "RecoveryAction" action_type.S.spelling;
           assert_equal 5 span.S.start_pos.line
       | _ -> assert_failure "surface case scrutinee is not Context.Redeemer");
      (match typed_scrutinee with
       | P.Context_redeemer { context; action_type; _ } ->
           assert_bool "Context binding is immutable" context.P.immutable;
           assert_equal "Context" context.P.spelling;
           assert_equal P.ScriptContext
             (match context.P.typ with P.Scalar typ -> typ | P.Nominal _ -> P.Integer);
           assert_equal "RecoveryAction" action_type.P.spelling
       | _ -> assert_failure "typed case scrutinee is not Context.Redeemer");
      assert_equal [ "Claim"; "Cancel" ]
        (List.map (fun (arm : P.v2_case_arm) -> arm.P.constructor.P.spelling)
           typed_arms);
      assert_bool "typed case retains the unique action identity"
        (case_action.P.id = typed_action.P.id);
      assert_bool "typed scrutinee retains the unique action identity"
        (match typed_scrutinee with
         | P.Context_redeemer { action_type; _ } ->
             action_type.P.id = typed_action.P.id
         | _ -> false);
      List.iter
        (fun (arm : P.v2_case_arm) ->
          assert_equal typed_action.P.id arm.P.constructor.P.owner.P.id)
        typed_arms;
      let first_arm = List.hd arms in
      assert_equal 6 first_arm.S.span.S.start_pos.line;
      (match first_arm.S.body with
       | S.V2_require { span; _ } :: _ ->
           assert_equal 7 span.S.start_pos.line
       | _ -> assert_failure "Claim arm lost its first requirement span")
  | _ -> assert_failure "recovery source did not produce one typed case"

let test_pretty_roundtrip _ =
  let value = parsed source in
  let formatted = V2.pretty value.surface in
  assert_bool "pretty output retains action declaration"
    (String.contains formatted '(' && String.contains formatted ',');
  assert_bool "pretty output retains redeemer case"
    (String.length formatted > 0 &&
     let lower = String.lowercase_ascii formatted in
     try ignore (Str.search_forward (Str.regexp "case context.redeemer") lower 0); true
     with Not_found -> false);
  let reparsed = parsed formatted in
  assert_bool "pretty/reparse preserves typed semantics"
    (P.equal_v2_semantic value.typed reparsed.typed)

let test_mixed_keyword_case _ =
  let mixed =
    List.fold_left
      (fun text (lower, mixed) ->
        Str.global_replace (Str.regexp lower) mixed text)
      source
      [ ("program", "PrOgRaM"); ("params", "PaRaMs");
        ("type", "TyPe"); ("begin", "BeGiN"); ("case", "CaSe");
        ("of", "Of"); ("require", "ReQuIrE"); ("accept", "AcCePt");
        ("end", "EnD") ]
  in
  let value = parsed mixed in
  let constructors = (List.hd value.surface.S.actions).S.constructors in
  assert_equal "Claim" (List.hd constructors).S.spelling;
  assert_equal "Cancel" (List.hd (List.tl constructors)).S.spelling

let test_diagnostics _ =
  let check label replacement code line column =
    let changed =
      let needle, replacement = replacement in
      let index =
        try Some (Str.search_forward (Str.regexp_string needle) source 0)
        with Not_found -> None
      in
      match index with
      | None -> assert_failure (label ^ ": source needle missing")
      | Some index ->
          String.sub source 0 index ^ replacement
          ^ String.sub source (index + String.length needle)
              (String.length source - index - String.length needle)
    in
    let ds = diagnostics changed in
    assert_bool (label ^ ": diagnostic code") (has_code code ds);
    let diagnostic = List.find (fun (d : S.diagnostic) -> d.code = code) ds in
    assert_equal ~msg:(label ^ ": line") ~printer:string_of_int line
      diagnostic.S.primary.S.start_pos.line;
    assert_equal ~msg:(label ^ ": column") ~printer:string_of_int column
      diagnostic.S.primary.S.start_pos.column
  in
  check "unknown constructor" ("Claim:", "Unknown:") "PASC-P5-E017" 6 3;
  check "duplicate constructor" ("Claim, Cancel", "Claim, Claim") "PASC-P5-E015" 3 31;
  check "wrong projection" ("Context.Redeemer", "Context.Tx") "PASC-P5-E018" 5 16;
  check "wrong branch shape" ("    accept\n  end;\n  Cancel:", "  end;\n  Cancel:")
    "PASC-P5-E019" 6 3;
  let check_code label changed code =
    assert_bool (label ^ ": diagnostic code") (has_code code (diagnostics changed))
  in
  check_code "unknown action" (Str.global_replace
    (Str.regexp "type RecoveryAction = (Claim, Cancel);\n") "" source) "PASC-P5-E016";
  check_code "missing Claim arm" (Str.global_replace
    (Str.regexp
       "  Claim: begin\n    require Context.Tx.SignedBy(beneficiary);\n    require Context.Validity.StartsAtOrAfter(1000);\n    require Context.Tx.ValuePaidToAtLeast(beneficiary, 40);\n    accept\n  end;\n") "" source) "PASC-P5-E016";
  check_code "duplicate arm" (Str.global_replace
    (Str.regexp "  Cancel: begin") "  Claim: begin" source) "PASC-P5-E021";
  check_code "extra constructor" (Str.global_replace
    (Str.regexp "(Claim, Cancel)") "(Claim, Cancel, Other)" source) "PASC-P5-E020";
  check_code "extra arm" (Str.global_replace
    (Str.regexp "  Cancel: begin") "  Other: begin" source) "PASC-P5-E017"

let test_declaration_order_is_typed _ =
  let swapped = Str.global_replace (Str.regexp "(Claim, Cancel)") "(Cancel, Claim)" source in
  let value = parsed swapped in
  let typed_action = List.hd value.typed.P.actions in
  assert_equal [ ("Cancel", 0); ("Claim", 1) ]
    (List.map
       (fun (constructor : P.v2_action_constructor) ->
         constructor.P.spelling, constructor.P.tag)
       typed_action.P.constructors);
  match value.typed.P.body with
  | [ P.V2_case
        { scrutinee = P.Context_redeemer { action_type; _ }; action; arms; _ } ] ->
      assert_equal ~printer:string_of_int typed_action.P.id action.P.id;
      assert_equal ~printer:string_of_int typed_action.P.id action_type.P.id;
      assert_equal
        ~printer:(fun values ->
          String.concat ";"
            (List.map
               (fun (name, tag, owner) ->
                 Printf.sprintf "%s/%d/%d" name tag owner)
               values))
        [ ("Claim", 1, typed_action.P.id); ("Cancel", 0, typed_action.P.id) ]
        (List.map
           (fun (arm : P.v2_case_arm) ->
             arm.P.constructor.P.spelling, arm.P.constructor.P.tag,
             arm.P.constructor.P.owner.P.id)
           arms)
  | _ -> assert_failure "swapped declaration did not produce one typed case"

let test_action_declaration_identity _ =
  let check label changed expected_line expected_column =
    let ds = diagnostics changed in
    assert_bool (label ^ ": action diagnostic") (has_code "PASC-P5-E016" ds);
    let found = diagnostic "PASC-P5-E016" ds in
    assert_equal ~msg:(label ^ ": precise declaration location")
      ~printer:string_of_int expected_line found.S.primary.S.start_pos.line;
    assert_equal ~msg:(label ^ ": declaration column") ~printer:string_of_int expected_column
      found.S.primary.S.start_pos.column
  in
  check "wrong action name"
    (Str.global_replace (Str.regexp "type RecoveryAction") "type WrongAction" source)
    3 6;
  check "duplicate same-name declarations"
    (Str.global_replace (Str.regexp "type RecoveryAction = (Claim, Cancel);\n")
       "type RecoveryAction = (Claim, Cancel);\ntype recoveryaction = (Claim, Cancel);\n"
       source)
    4 6;
  check "multiple distinct declarations"
    (Str.global_replace (Str.regexp "type RecoveryAction = (Claim, Cancel);\n")
       "type RecoveryAction = (Claim, Cancel);\ntype OtherAction = (Claim, Cancel);\n"
       source)
    4 6;
  check "missing action declaration"
    (Str.global_replace
       (Str.regexp "type RecoveryAction = (Claim, Cancel);\n") "" source)
    4 3

let test_case_separators _ =
  let missing =
    Str.global_replace (Str.regexp "  end;\n  Cancel:") "  end\n  Cancel:" source
  in
  let missing_diagnostic = diagnostic "PASC-P5-E010" (diagnostics missing) in
  assert_equal ~printer:string_of_int 12 missing_diagnostic.S.primary.S.start_pos.line;
  assert_equal ~printer:string_of_int 3 missing_diagnostic.S.primary.S.start_pos.column;
  let trailing =
    Str.global_replace (Str.regexp "  end\n  end\nend.")
      "  end;\n  end\nend." source
  in
  let trailing_diagnostic = diagnostic "PASC-P5-E010" (diagnostics trailing) in
  assert_equal ~printer:string_of_int 15 trailing_diagnostic.S.primary.S.start_pos.line;
  assert_equal ~printer:string_of_int 6 trailing_diagnostic.S.primary.S.start_pos.column;
  ignore (parsed source)

let test_eof_diagnostic_retains_filename _ =
  let truncated = String.sub source 0 (String.length source - 1) in
  let ds =
    match V2.parse ~filename:"caller-recovery.pascard" truncated with
    | Ok _ -> assert_failure "truncated source unexpectedly parsed"
    | Error (Cabol_pascard.Surface_bridge.Diagnostics diagnostics) -> diagnostics
    | Error error ->
        assert_failure (Cabol_pascard.Surface_bridge.error_to_string error)
  in
  let found = diagnostic "PASC-P5-E010" ds in
  assert_equal "caller-recovery.pascard" found.S.primary.S.filename;
  assert_equal ~printer:string_of_int 17 found.S.primary.S.start_pos.line;
  assert_equal ~printer:string_of_int 4 found.S.primary.S.start_pos.column

let test_missing_arm_location _ =
  let changed =
    Str.global_replace
      (Str.regexp
         "  Claim: begin\n    require Context.Tx.SignedBy(beneficiary);\n    require Context.Validity.StartsAtOrAfter(1000);\n    require Context.Tx.ValuePaidToAtLeast(beneficiary, 40);\n    accept\n  end;\n")
      "" source
  in
  let found = diagnostic "PASC-P5-E016" (diagnostics changed) in
  assert_equal 3 found.S.primary.S.start_pos.line;
  assert_equal 1 found.S.primary.S.start_pos.column

let test_backend_is_explicitly_unsupported _ =
  let outcome = V2.compile_source ~filename:"recovery-v2.pascard" source in
  assert_equal None outcome.Cabol_backend.Compile.artifacts;
  match outcome.Cabol_backend.Compile.diagnostics with
  | diagnostic :: _ ->
      assert_equal "PASC-P5-E022" diagnostic.Cabol_backend.Diagnostic.code
  | [] -> assert_failure "FC05 admission unexpectedly produced no diagnostic"

let suite =
  "recovery-vault-v2" >:::
  [ "typed action case" >:: test_typed_action_case;
    "pretty roundtrip" >:: test_pretty_roundtrip;
    "mixed keyword case" >:: test_mixed_keyword_case;
    "located diagnostics" >:: test_diagnostics;
    "declaration order tags" >:: test_declaration_order_is_typed;
    "action declaration identity" >:: test_action_declaration_identity;
    "case separators" >:: test_case_separators;
    "eof filename" >:: test_eof_diagnostic_retains_filename;
    "missing arm location" >:: test_missing_arm_location;
    "unsupported lowering is explicit" >:: test_backend_is_explicitly_unsupported ]

let () = run_test_tt_main suite
