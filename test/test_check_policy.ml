(** Parsing, precedence, unknown class, warning text, and the map record. *)

open OUnit2
module P = Cabol_common.Check_policy

let src klass file line column = { P.klass; file; line; column }

let extract ~value_options args =
  match P.extract ~value_options args with
  | Ok pair -> pair
  | Error (code, message) ->
      assert_failure (Printf.sprintf "extract failed %d: %s" code message)

let extract_err ~value_options args =
  match P.extract ~value_options args with
  | Ok _ -> assert_failure "expected an extract error"
  | Error pair -> pair

let names policy = P.unchecked_names policy

let test_parse_forms _ =
  let cli, rest =
    extract ~value_options:[]
      [ "--unchecked=ledger-context,fault-guards"; "--unchecked"; "purpose";
        "file.cabol" ]
  in
  assert_equal ~printer:(String.concat ",") [ "file.cabol" ] rest;
  let policy = P.merge ~cli ~source:[] in
  assert_equal ~printer:(String.concat ",")
    [ "ledger-context"; "fault-guards"; "purpose" ]
    (names policy);
  assert_bool "ledger off" (not (P.class_on policy P.Ledger_context));
  assert_bool "purpose off" (not (P.class_on policy P.Purpose))

let test_checked_beats_unchecked_either_order _ =
  let left, _ =
    extract ~value_options:[]
      [ "--unchecked=purpose"; "--checked=purpose" ]
  in
  let right, _ =
    extract ~value_options:[]
      [ "--checked"; "purpose"; "--unchecked"; "purpose,ledger-context" ]
  in
  assert_equal [] (names (P.merge ~cli:left ~source:[]));
  assert_equal [ "ledger-context" ] (names (P.merge ~cli:right ~source:[]))

let test_checked_beats_source _ =
  let cli, _ = extract ~value_options:[] [ "--checked=purpose" ] in
  let source = [ src P.Purpose "vest.cabol" 4 1 ] in
  let policy = P.merge ~cli ~source in
  assert_bool "purpose stays on" (P.class_on policy P.Purpose);
  assert_equal [] (P.warning_lines policy)

let test_checked_all_beats_both _ =
  let cli, _ =
    extract ~value_options:[]
      [ "--unchecked=ledger-context,fault-guards,purpose"; "--checked=all" ]
  in
  let source =
    [ src P.Ledger_context "a.cabol" 1 1; src P.Purpose "a.cabol" 2 1 ]
  in
  let policy = P.merge ~cli ~source in
  assert_bool "all on" (not (P.any_off policy));
  assert_bool "ledger on" (P.class_on policy P.Ledger_context);
  assert_equal "{}" (P.annotate_json "{}" policy)

let test_source_location_beats_command_line _ =
  let cli, _ = extract ~value_options:[] [ "--unchecked=purpose" ] in
  let source =
    [ src P.Purpose "b.cabol" 9 2; src P.Purpose "later.cabol" 3 1;
      src P.Fault_guards "b.cabol" 10 4 ]
  in
  let policy = P.merge ~cli ~source in
  (* D4 (lane 36 R3): stored columns are 0-based, printed 1-based. *)
  assert_equal
    [ "warning: check class fault-guards is off (b.cabol:10:5)";
      "warning: check class purpose is off (b.cabol:9:3)" ]
    (P.warning_lines policy)

let test_command_line_origin _ =
  let cli, _ = extract ~value_options:[] [ "--unchecked=ledger-context" ] in
  let policy = P.merge ~cli ~source:[] in
  assert_equal
    [ "warning: check class ledger-context is off (command line)" ]
    (P.warning_lines policy)

let test_unknown_class_lists_known _ =
  (* [--unchecked=all] is valid (every class off); a bogus class on
     [--checked] still errors and lists the known classes. *)
  let cli, _ = extract ~value_options:[] [ "--unchecked=all" ] in
  assert_equal ~printer:(String.concat ",")
    (List.map P.name P.all) (names (P.merge ~cli ~source:[]));
  let code2, message2 =
    extract_err ~value_options:[] [ "--checked"; "nope" ]
  in
  assert_equal 1 code2;
  assert_equal
    "unknown check class \"nope\" (known: ledger-context, fault-guards, purpose, payload-shape, purpose-tag, scriptinfo-payload, txinfo-arity, txoutref-walk, field-kinds)"
    message2;
  let code3, message3 =
    extract_err ~value_options:[] [ "--unchecked=nope" ]
  in
  assert_equal 1 code3;
  assert_equal
    "unknown check class \"nope\" (known: ledger-context, fault-guards, purpose, payload-shape, purpose-tag, scriptinfo-payload, txinfo-arity, txoutref-walk, field-kinds)"
    message3

let test_fine_classes_parse_and_merge _ =
  let cli, _ =
    extract ~value_options:[]
      [ "--unchecked=purpose-tag,scriptinfo-payload,txinfo-arity,txoutref-walk,field-kinds" ]
  in
  let policy = P.merge ~cli ~source:[] in
  assert_equal ~printer:(String.concat ",")
    [ "purpose-tag"; "scriptinfo-payload"; "txinfo-arity"; "txoutref-walk";
      "field-kinds" ]
    (names policy);
  assert_bool "purpose-tag off" (not (P.class_on policy P.Purpose_tag));
  assert_bool "txinfo-arity off" (not (P.class_on policy P.Txinfo_arity));
  assert_bool "coarse ledger stays on"
    (P.class_on policy P.Ledger_context);
  assert_bool "coarse purpose stays on" (P.class_on policy P.Purpose);
  assert_bool "payload-shape stays on"
    (P.class_on policy P.Payload_shape)

let test_fine_checked_beats_unchecked _ =
  let cli, _ =
    extract ~value_options:[]
      [ "--unchecked=field-kinds"; "--checked=field-kinds" ]
  in
  assert_equal [] (names (P.merge ~cli ~source:[]))

let test_all_on_enables_fine_classes _ =
  assert_bool "purpose-tag on" (P.class_on P.all_on P.Purpose_tag);
  assert_bool "scriptinfo-payload on"
    (P.class_on P.all_on P.Scriptinfo_payload);
  assert_bool "txinfo-arity on" (P.class_on P.all_on P.Txinfo_arity);
  assert_bool "txoutref-walk on" (P.class_on P.all_on P.Txoutref_walk);
  assert_bool "field-kinds on" (P.class_on P.all_on P.Field_kinds);
  assert_equal [] (P.warning_lines P.all_on)

let test_missing_and_empty _ =
  (* Bare [--unchecked] erases every class (family parity); a bare
     [--checked] still needs its argument. *)
  let cli, rest = extract ~value_options:[] [ "--unchecked" ] in
  assert_equal [] rest;
  assert_equal ~printer:(String.concat ",")
    (List.map P.name P.all) (names (P.merge ~cli ~source:[]));
  let cli2, rest2 =
    extract ~value_options:[] [ "--unchecked"; "vesting.cabol"; "-o"; "out" ]
  in
  assert_equal [ "vesting.cabol"; "-o"; "out" ] rest2;
  assert_equal ~printer:(String.concat ",")
    (List.map P.name P.all) (names (P.merge ~cli:cli2 ~source:[]));
  let code, message = extract_err ~value_options:[] [ "--checked" ] in
  assert_equal 2 code;
  assert_equal "option '--checked' needs an argument." message;
  let code2, message2 =
    extract_err ~value_options:[] [ "--checked=ledger-context," ]
  in
  assert_equal 1 code2;
  assert_equal "empty check class name" message2

let test_value_option_and_double_dash _ =
  let cli, rest =
    extract ~value_options:[ "--out"; "-O" ]
      [ "-O"; "2"; "--out"; "--unchecked=purpose"; "file" ]
  in
  assert_bool "value is not a flag" (not (P.cli_requested cli));
  assert_equal [ "-O"; "2"; "--out"; "--unchecked=purpose"; "file" ] rest;
  let cli2, rest2 =
    extract ~value_options:[ "-o" ]
      [ "file"; "--"; "--unchecked"; "purpose" ]
  in
  assert_bool "after --" (not (P.cli_requested cli2));
  assert_equal [ "file"; "--"; "--unchecked"; "purpose" ] rest2

let test_consume_compile_selects_public_values _ =
  match
    P.consume_compile ~tool:"pascard compile" ~legacy_values:[ "-o"; "--params" ]
      [ "--source"; "in.pascard"; "--blueprint"; "b.json"; "--unchecked";
        "fault-guards" ]
  with
  | Error code -> assert_failure (Printf.sprintf "consume failed %d" code)
  | Ok (cli, rest) ->
      let policy = P.merge ~cli ~source:[] in
      assert_equal [ "fault-guards" ] (names policy);
      assert_equal
        [ "--source"; "in.pascard"; "--blueprint"; "b.json" ] rest

let test_annotate_record _ =
  let cli, _ =
    extract ~value_options:[]
      [ "--unchecked=purpose,ledger-context" ]
  in
  let policy = P.merge ~cli ~source:[] in
  let json = "{\n  \"version\": 3,\n  \"mappings\": \"AAAA\"\n}\n" in
  assert_equal json (P.annotate_json json P.all_on);
  let annotated = P.annotate_json json policy in
  assert_bool "keeps the mapping" (annotated <> json);
  let parsed = Yojson.Safe.from_string annotated in
  match parsed with
  | `Assoc fields ->
      assert_equal
        (`List [ `String "ledger-context"; `String "purpose" ])
        (List.assoc "unchecked" fields);
      assert_equal (`String "AAAA") (List.assoc "mappings" fields)
  | _ -> assert_failure "annotated map is not an object"

let test_refusal _ =
  assert_equal None (P.refusal ~route:"locked" P.all_on);
  let policy =
    P.merge ~cli:P.empty_cli
      ~source:[ src P.Ledger_context "a.karda" 2 1 ]
  in
  (* D4 (lane 36 R3): the stored column 1 is 0-based, printed 1-based. *)
  assert_equal
    (Some
       "route canonical refuses unchecked check classes: ledger-context (a.karda:2:2)")
    (P.refusal ~route:"canonical" policy)

let test_d2_for_level _ =
  let module O = Cabol_common.Optimization_level in
  (* D2 (user decision 2026-11-05): the bit defaults off and keys
     off the effective level only. *)
  assert_bool "all_on d2 off" (not (P.d2_on P.all_on));
  assert_bool "merge d2 off"
    (not (P.d2_on (P.merge ~cli:P.empty_cli ~source:[])));
  assert_bool "O3 sets d2"
    (P.d2_on (P.with_d2_for_level O.O3 P.all_on));
  assert_bool "O2 keeps checks"
    (not (P.d2_on (P.with_d2_for_level O.O2 P.all_on)));
  assert_bool "O1 keeps checks"
    (not (P.d2_on (P.with_d2_for_level O.O1 P.all_on)));
  assert_bool "O0 keeps checks"
    (not (P.d2_on (P.with_d2_for_level O.O0 P.all_on)));
  (* The bit is not a class: merge/refusal/report never see it. *)
  let policy = P.with_d2_for_level O.O3 P.all_on in
  assert_bool "fault stays on" (P.class_on policy P.Fault_guards);
  assert_equal [] (P.unchecked_names policy);
  assert_equal [] (P.warning_lines policy);
  assert_equal None (P.refusal ~route:"canonical" policy);
  (* Level-authoritative: re-keying at O1 clears a stale O3 bit. *)
  assert_bool "rekey clears"
    (not (P.d2_on (P.with_d2_for_level O.O1 policy)))

let suite =
  "check_policy" >::: [
    "parse forms" >:: test_parse_forms;
    "d2 for level" >:: test_d2_for_level;
    "checked beats unchecked" >:: test_checked_beats_unchecked_either_order;
    "checked beats source" >:: test_checked_beats_source;
    "checked all" >:: test_checked_all_beats_both;
    "source location" >:: test_source_location_beats_command_line;
    "command line origin" >:: test_command_line_origin;
    "unknown class" >:: test_unknown_class_lists_known;
    "fine classes" >:: test_fine_classes_parse_and_merge;
    "fine checked beats unchecked" >:: test_fine_checked_beats_unchecked;
    "all on enables fine" >:: test_all_on_enables_fine_classes;
    "missing and empty" >:: test_missing_and_empty;
    "value option and --" >:: test_value_option_and_double_dash;
    "consume compile" >:: test_consume_compile_selects_public_values;
    "annotate" >:: test_annotate_record;
    "refusal" >:: test_refusal;
  ]

let () = run_test_tt_main suite
