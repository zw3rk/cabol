(* Source operands carry identities before lowering. None of these checks
   infers an origin from a binding-name queue or generated traversal order. *)
open OUnit2
module S = Adabasic_cps_spans_test_private.Cps_spans
module C = Cabol_cps.Cps_ast
module Input = Cabol_backend.Backend_input
module Config = Cabol_backend.Backend_config
module Compile = Cabol_backend.Compile
module Map = Cabol_backend.Source_map_v3_reader
module Opt = Cabol_common.Optimization_level

let filename = "operands.abas"
let span line column : Cabol_adabasic.Syntax.span =
  { start = { filename; line; column };
    stop = { filename; line; column = column + 1 } }
let operand role binding line column =
  S.operand ~role ~binding ~span:(span line column)
let located use = C.located use.S.origin (C.TVar use.binding_name)
let raw use = C.TVar use.S.use_name
let unit = C.THalt (C.TValue C.VUnit)

let test_two_uses_and_sibling_isolation _ =
  let first = operand "first" "x" 3 9
  and second = operand "second" "x" 8 17 in
  let original = C.TIf (raw second, C.THalt (raw first), C.THalt (C.TVar "unlocated")) in
  let expected = C.TIf (located second, C.THalt (located first), C.THalt (C.TVar "unlocated")) in
  assert_equal ~msg:"semantic operand identity survives reverse traversal and leaves its sibling raw"
    expected (S.replace_operands [first; second] original);
  assert_equal ~msg:"reversing the operand table cannot change provenance"
    expected (S.replace_operands [second; first] original)

let test_shadowed_binding_identity _ =
  let outer = operand "name-use" "outer_x" 4 6
  and inner = operand "name-use" "inner_x" 9 14 in
  let original = C.TLet ("inner_x", C.TValue (C.VInt 1),
      C.TIf (raw inner, C.THalt (raw outer), unit)) in
  let expected = C.TLet ("inner_x", C.TValue (C.VInt 1),
      C.TIf (located inner, C.THalt (located outer), unit)) in
  assert_equal ~msg:"two checked bindings for the same source spelling stay distinct"
    expected (S.replace_operands [outer; inner] original)

let test_nested_origin_override _ =
  let use = operand "nested" "x" 7 13 in
  let enclosing = S.loc_of_span (span 2 1) in
  assert_equal
    (C.TLocated (enclosing, C.THalt (located use)))
    (S.replace_operands [use] (C.TLocated (enclosing, C.THalt (raw use))));
  assert_equal ~msg:"no-origin paths remain unchanged" (C.THalt (C.TVar "x"))
    (S.replace_operands [use] (C.THalt (C.TVar "x")))

let test_identifier_namespace _ =
  let left = operand "b:c" "a" 1 1 and right = operand "c" "a:b" 1 1 in
  assert_bool "operand identities are injective even for separator-containing inputs"
    (left.use_name <> right.use_name);
  assert_bool "operand namespace is outside source identifiers"
    (String.starts_with ~prefix:"$adabasic-operand:" left.use_name)

let artifacts program level =
  let config = { (Config.default ()) with optimization = level;
    emit_source_map = true; language_id = "adabasic" } in
  let explicit = { Input.loc_map = ["x", S.loc_of_span (span 1 1)];
    use_locs = []; use_site_names = []; output_file = "out.uplc" } in
  let program, locs = S.attach_program ~explicit ~filename ~source:"" program in
  let input = { Input.program; source_files = [{path = filename; content = Some ""}];
    field_strategy = Input.No_fields; language_id = "adabasic"; language_version = "test";
    purpose = None; source_map_locs = Some locs } in
  let result = Compile.compile_from_cps config input in
  match result.artifacts with
  | Some artifacts -> artifacts
  | None -> assert_failure (String.concat "\n"
      (List.map Cabol_backend.Diagnostic.to_string result.diagnostics))

let test_optimization_retains_operand_origins _ =
  let first = operand "condition" "x" 3 9
  and second = operand "result" "x" 8 17 in
  let body = C.TIf (raw first, C.THalt (raw second), C.TError "reject") in
  let rewritten = S.replace_operands [second; first] body in
  let expected = C.TIf (located first, C.THalt (located second), C.TError "reject") in
  let program body = { C.name = "origins"; params = ["x"]; body; var_encodings = [] } in
  List.iter (fun level ->
    let actual = artifacts (program rewritten) level
    and reference = artifacts (program expected) level
    and unlocated = artifacts (program body |> fun p ->
      {p with body = C.TIf (C.TVar "x", C.THalt (C.TVar "x"), C.TError "reject")}) level in
    assert_equal ~msg:"operand replacement does not change pretty UPLC"
      unlocated.uplc_text actual.uplc_text;
    assert_equal ~msg:"operand replacement does not change compact UPLC"
      unlocated.uplc_compact_text actual.uplc_compact_text;
    assert_equal ~msg:"origins match the independently constructed located tree"
      reference.source_map_v3 actual.source_map_v3;
    let decoded = match Map.decode ~empty_policy:Require_nonempty (Option.get actual.source_map_v3) with
      | Ok decoded -> decoded | Error error -> assert_failure error.message in
    let coordinates = List.filter_map (fun (mapping : Map.named_mapping) ->
      if mapping.name = "x" then Some (mapping.original_line, mapping.original_column) else None)
      decoded.named_mappings in
    assert_equal ~msg:"declaration and two real source uses remain distinct at O0-O3"
      [0,1; 2,9; 7,17] coordinates)
    [Opt.O0; Opt.O1; Opt.O2; Opt.O3]

let test_context_repeated_source_operand _ =
  let source = String.concat "\n"
    [ "CONTRACT RepeatedOrigin"; "TARGET Cardano.PlutusV3";
      "TYPE OwnerDatum AS RECORD"; "  owner AS PaymentKeyHash"; "END TYPE";
      "VALIDATOR Check SPENDING"; "CONTEXT Ctx AS SCRIPTCONTEXT";
      "WITH Ctx.SCRIPT AS SPENDING"; "  WITH DATUM AS OwnerDatum";
      "    REQUIRE TRANSACTION_SIGNED_BY(owner)";
      "    REQUIRE TRANSACTION_SIGNED_BY( owner)";
      "    ACCEPT"; "  END WITH"; "END WITH"; "END VALIDATOR"; "END CONTRACT" ] in
  (* Ruling 25: repeated-operand fidelity pins the O1 lowering. *)
  let result = Cabol_adabasic.Adabasic_canonical_cli.compile_source_for_output_with
      ~requested_optimization:Opt.O1
      ~output_file:"out.uplc" ~filename source in
  let artifact = match result.Compile.artifacts with
    | Some artifact -> artifact
    | None -> assert_failure (String.concat "\n"
        (List.map Cabol_backend.Diagnostic.to_string result.diagnostics)) in
  let decoded = match Map.decode ~empty_policy:Require_nonempty
      (Option.get artifact.source_map_v3) with
    | Ok decoded -> decoded | Error error -> assert_failure error.message in
  let names_at line column = List.filter_map (fun (mapping : Map.named_mapping) ->
    if mapping.original_line = line && mapping.original_column = column
    then Some mapping.name else None) decoded.named_mappings |> List.sort_uniq compare in
  (* The same datum binding occurs at physical 10:35 and 11:36. An
     independently shifted operand distinguishes expression origins from
     REQUIRE, declaration, and generated phase coordinates. *)
  let first = names_at 9 35 and second = names_at 10 36 in
  assert_bool "first source operand has a mapped binding" (first <> []);
  assert_equal ~msg:"both source occurrences refer to the same checked binding" first second;
  List.iter (fun name ->
    let uses = List.filter_map (fun (mapping : Map.named_mapping) ->
      if mapping.name = name && mapping.original_line >= 9
      then Some (mapping.original_line, mapping.original_column) else None)
      decoded.named_mappings |> List.sort_uniq compare in
    assert_equal ~msg:"repeated datum use does not collapse to either declaration or first occurrence"
      [9,35; 10,36] uses) first

let test_raw_folded_outcomes_have_no_origin _ =
  List.iter (fun x ->
    let raw = Cabol_adabasic.Basic_ir.require_positive ~name:"Raw" ~x in
    let program = match Cabol_adabasic.Basic_ir.to_cps raw with
      | Ok program -> program | Error error -> assert_failure error in
    assert_equal ~msg:"raw folded outcome has no primary origin" None (C.nearest_loc program.body);
    assert_bool "raw folded outcome has no nested invented origin" (not (S.is_located program.body));
    match x, program.body with
    | 1, C.THalt (C.TValue C.VUnit) | -1, C.TError _ -> ()
    | _ -> assert_failure "raw folded accept/reject semantics changed") [1; -1]

let () = run_test_tt_main ("adabasic-operand-origins" >:::
  ["two uses and sibling isolation" >:: test_two_uses_and_sibling_isolation;
   "shadowed checked bindings" >:: test_shadowed_binding_identity;
   "nested override and raw path" >:: test_nested_origin_override;
   "collision-free identifiers" >:: test_identifier_namespace;
   "O0-O3 provenance and byte identity" >:: test_optimization_retains_operand_origins;
   "public CONTEXT repeated operand" >:: test_context_repeated_source_operand;
   "raw folded accept and reject" >:: test_raw_folded_outcomes_have_no_origin])
