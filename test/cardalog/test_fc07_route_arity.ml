open OUnit2

module Backend = Cabol_backend
module Tooling = Cabol_cardalog.Cardalog_tooling
module U = Cabol_uplc.Uplc_ast

let read path = In_channel.with_open_bin path In_channel.input_all

let project_root =
  let rec find directory =
    if Sys.file_exists (Filename.concat directory "dune-project") then directory
    else
      let parent = Filename.dirname directory in
      if String.equal parent directory then failwith "project root not found"
      else find parent
  in
  find (Filename.dirname Sys.executable_name)

let source_path =
  match Sys.getenv_opt "CARDALOG_FC07_PORT" with
  | Some path -> path
  | None ->
      Filename.concat project_root
        "examples/family/contracts/FC07-gift-simple/cardalog/port.clog"

(** Pre-rewrite FC07 port (m8 narrowing). The shipped port.clog is a locked
    module since the FAM-1 rewrite. Lane 94 r25 (ADDENDUM 12(3)(7)): the
    narrowing route is retired — [legacy_port_source] now refuses with
    CLOG-SURFACE-RETIRED at the CLI; only the [Surface.compile]
    library entry below still lowers it as an internal test helper
    (ADDENDUM 15). *)
let legacy_port_source =
  "% FC07 gift \xe2\x80\x94 m8 narrowing: one-field gift_datum, then member of signers.\n"
  ^ ":- plutus(v3).\n" ^ ":- context(Ctx).\n" ^ "\n"
  ^ "script(Ctx, spending(_Ref, just(D))),\n"
  ^ "datum(D, gift_datum(Beneficiary)),\n" ^ "tx(Ctx, Tx),\n"
  ^ "signatories(Tx, Signers), member(Beneficiary, Signers).\n"

let source =
  match Sys.getenv_opt "CARDALOG_FC07_PORT" with
  | Some path -> read path
  | None -> legacy_port_source

let replace_once ~needle ~replacement text =
  let needle_length = String.length needle in
  let rec find index =
    if index + needle_length > String.length text then
      assert_failure ("mutation target is absent: " ^ needle)
    else if String.sub text index needle_length = needle then index
    else find (index + 1)
  in
  let index = find 0 in
  String.sub text 0 index ^ replacement
  ^ String.sub text (index + needle_length)
      (String.length text - index - needle_length)

let with_temp_output f =
  let output = Filename.temp_file "cardalog-fc07-route-" ".uplc" in
  Sys.remove output;
  Fun.protect
    ~finally:(fun () -> if Sys.file_exists output then Sys.remove output)
    (fun () -> f output)

let test_exact_source_uses_canonical_parser_checker_and_lowerer _ =
  let syntax =
    match Cabol_cardalog.Syntax.parse ~filename:source_path source with
    | Ok syntax -> syntax
    | Error error ->
        assert_failure
          ("canonical Syntax.parse rejected FC07: "
          ^ Cabol_cardalog.Syntax.format_error error)
  in
  (match Cabol_cardalog.Checked.check_declarative_program syntax with
  | Ok _ -> ()
  | Error error ->
      assert_failure
        ("canonical Checked rejected FC07: "
        ^ Cabol_cardalog.Checked.format_error error));
  with_temp_output (fun output_file ->
      match
        Tooling.compile_public_structured ~input_file:source_path ~output_file
      with
      | Ok artifact ->
          assert_bool "canonical lowerer emitted UPLC"
            (String.length artifact.uplc_text > 0);
          assert_bool "canonical lowerer emitted a Source Map v3"
            (String.length artifact.source_map > 0)
      | Error failure ->
          assert_failure
            ("canonical public route rejected FC07: "
            ^ Tooling.format_compile_failure failure))

let test_canonical_grammar_failure_is_terminal _ =
  (* Lane 94 r25 (ADDENDUM 12(3)(7)): the narrowing route is retired, so
     the case-mutant moves to the locked port: an uppercase predicate in
     a locked module refuses with the located locked parse diagnostic on
     the public route — terminal (no artifact). The locked lowerer maps
     its errors to Phase_surface on this entry (as on every compile
     entry); the code and exact span are unchanged in strength. *)
  let port_source = read source_path in
  let mutant =
    replace_once ~needle:"tx_signer(TxInfo, Beneficiary)"
      ~replacement:"Tx_signer(TxInfo, Beneficiary)" port_source
  in
  let input = Filename.temp_file "cardalog-fc07-case-" ".clog" in
  let output = Filename.temp_file "cardalog-fc07-case-" ".uplc" in
  Sys.remove output;
  Fun.protect
    ~finally:(fun () ->
      if Sys.file_exists input then Sys.remove input;
      if Sys.file_exists output then Sys.remove output)
    (fun () ->
      Out_channel.with_open_bin input (fun channel -> output_string channel mutant);
      match Tooling.compile_public_structured ~input_file:input ~output_file:output with
      | Ok _ ->
          assert_failure
            "uppercase predicate bypassed locked grammar on public route"
      | Error failure ->
          assert_equal ~msg:"terminal route phase" Tooling.Phase_surface
            failure.phase;
          assert_equal ~msg:"terminal route code" "CLOG-LC2-E-PARSE"
            failure.code;
          assert_equal ~msg:"uppercase predicate span line" 19
            failure.span.start_pos.line;
          assert_equal ~msg:"uppercase predicate span column" 5
            failure.span.start_pos.column;
          assert_bool "terminal failure publishes no UPLC"
            (not (Sys.file_exists output)))

let artifact () =
  let outcome = Cabol_cardalog.Surface.compile ~name:source_path source in
  match outcome.Backend.Compile.artifacts with
  | Some artifact -> artifact
  | None ->
      assert_failure
        (String.concat "; "
           (List.map Backend.Diagnostic.to_string outcome.diagnostics))

let beneficiary = Bytes.of_string "beneficiary-payment-key-hash"

let replace_spending_datum datum context =
  match context with
  | U.Constr
      ( context_tag,
        [ tx_info; redeemer;
          U.Constr (script_tag, [ reference; U.Constr (just_tag, [ _old ]) ]) ] ) ->
      U.Constr
        ( context_tag,
          [ tx_info; redeemer;
            U.Constr
              (script_tag, [ reference; U.Constr (just_tag, [ datum ]) ]) ] )
  | _ -> assert_failure "expected a Spending ScriptContext with Just datum"

let without_spending_datum context =
  match context with
  | U.Constr
      ( context_tag,
        [ tx_info; redeemer;
          U.Constr (script_tag, [ reference; U.Constr (nothing_tag, _) ]) ] ) ->
      U.Constr
        ( context_tag,
          [ tx_info; redeemer;
            U.Constr (script_tag, [ reference; U.Constr (nothing_tag, []) ]) ] )
  | _ -> assert_failure "expected a Spending ScriptContext"

let spending_context ~signatories datum =
  Cabol_kernel.Sc_fixture.to_script_context_data ~signatories
    (Cabol_kernel.Sc_fixture.Spending
       { tx_id = String.make 32 't'; out_index = 0; redeemer_int = 0;
         deadline_posix_ms = 0; lovelace_have = 0; lovelace_need = 0;
         datum_beneficiary = Bytes.to_string beneficiary })
  |> replace_spending_datum datum

let evaluate artifact context =
  Backend.Eval_reference.evaluate_validator_with_data artifact context

let assert_accept artifact label context =
  let outcome = evaluate artifact context in
  assert_bool
    (label ^ ": " ^ Backend.Eval_reference.string_of_outcome outcome)
    (Backend.Eval_reference.is_unit_success outcome)

let assert_reject artifact label context =
  let outcome = evaluate artifact context in
  assert_bool
    (label ^ ": " ^ Backend.Eval_reference.string_of_outcome outcome)
    (Backend.Eval_reference.is_failure outcome)

let test_one_artifact_enforces_gift_datum_shape_purpose_and_max8 _ =
  let artifact = artifact () in
  let key = U.B beneficiary in
  let correct = U.Constr (Z.zero, [ key ]) in
  let base = spending_context ~signatories:[ Bytes.to_string beneficiary ] correct in
  assert_accept artifact "Constr 0 / one field" base;
  assert_reject artifact "missing field"
    (spending_context ~signatories:[ Bytes.to_string beneficiary ]
       (U.Constr (Z.zero, [])));
  assert_reject artifact "extra field"
    (spending_context ~signatories:[ Bytes.to_string beneficiary ]
       (U.Constr (Z.zero, [ key; U.I Z.zero ])));
  assert_reject artifact "four-field datum"
    (spending_context ~signatories:[ Bytes.to_string beneficiary ]
       (U.Constr
          (Z.zero, [ key; U.B (Bytes.of_string "x"); U.B (Bytes.of_string "y");
                     U.I Z.zero ])));
  assert_reject artifact "wrong constructor tag"
    (spending_context ~signatories:[ Bytes.to_string beneficiary ]
       (U.Constr (Z.one, [ key ])));
  assert_reject artifact "absent datum" (without_spending_datum base);
  assert_reject artifact "wrong purpose"
    (Cabol_kernel.Sc_fixture.to_script_context_data
       (Cabol_kernel.Sc_fixture.Minting
          { currency_symbol = "policy"; redeemer_int = 0; lovelace_have = 0;
            lovelace_need = 0 }));
  let eight =
    Bytes.to_string beneficiary
    :: List.init 7 (fun index -> Printf.sprintf "other-%d" index)
  in
  let nine = eight @ [ "overflow" ] in
  assert_accept artifact "MAX8 boundary" (spending_context ~signatories:eight correct);
  (* Limit removal, 2026-10-14: nine signers are not a length reject. *)
  assert_accept artifact "nine signers"
    (spending_context ~signatories:nine correct)

let suite =
  "cardalog-fc07-route-arity"
  >::: [
         "exact source uses canonical parser/checker/lowerer"
         >:: test_exact_source_uses_canonical_parser_checker_and_lowerer;
         "canonical grammar failure is terminal"
         >:: test_canonical_grammar_failure_is_terminal;
         "one artifact enforces GiftDatum shape, purpose, and MAX8"
         >:: test_one_artifact_enforces_gift_datum_shape_purpose_and_max8;
       ]

let () = run_test_tt_main suite
