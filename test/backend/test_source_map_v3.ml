open OUnit2

module Source_map = Cabol_backend.Source_map_v3_reader

let json ?(sources = [ "source.cbl" ]) ?(names = []) mappings =
  let strings values =
    "[" ^ String.concat "," (List.map (fun value -> "\"" ^ value ^ "\"") values)
    ^ "]"
  in
  Printf.sprintf
    "{\"version\":3,\"sources\":%s,\"names\":%s,\"mappings\":\"%s\"}"
    (strings sources) (strings names) mappings

let assert_error ?contains expected_code source_map =
  match Source_map.decode source_map with
  | Ok _ -> assert_failure ("expected " ^ expected_code ^ ", got Ok")
  | Error error ->
      assert_equal ~msg:"stable source-map error code" expected_code error.code;
      (match contains with
      | None -> ()
      | Some fragment ->
          assert_bool
            (Printf.sprintf "error message should contain %S: %s" fragment
               error.message)
            (let fragment_length = String.length fragment in
             let message_length = String.length error.message in
             let rec search index =
               if index + fragment_length > message_length then false
               else if String.sub error.message index fragment_length = fragment then true
               else search (index + 1)
             in
             fragment_length = 0 || search 0))

let decoded source_map =
  match Source_map.decode source_map with
  | Ok value -> value
  | Error error -> assert_failure (Source_map.error_to_string error)

let named_mapping ~name ~source ~original_line ~original_column :
    Source_map.named_mapping =
  { name; source; original_line; original_column }

let mapped_name_projection value =
  value.Source_map.named_mappings
  |> List.map (fun mapping -> mapping.Source_map.name)
  |> List.sort_uniq String.compare

let test_one_field_segment _ =
  let value = decoded (json "A") in
  assert_equal 1 value.stats.segment_count;
  assert_equal 0 value.stats.located_segment_count;
  assert_equal 0 value.stats.named_segment_count;
  assert_equal [] value.mapped_names

let test_four_field_located_segment _ =
  let value = decoded (json "AAAA") in
  assert_equal 1 value.stats.segment_count;
  assert_equal 1 value.stats.located_segment_count;
  assert_equal 0 value.stats.named_segment_count

let test_five_field_named_segment _ =
  let value = decoded (json ~names:[ "mapped" ] "AAAAA") in
  assert_equal 1 value.stats.segment_count;
  assert_equal 1 value.stats.located_segment_count;
  assert_equal 1 value.stats.named_segment_count;
  assert_equal 1 value.stats.distinct_mapped_name_count;
  assert_equal [ "mapped" ] value.mapped_names

let test_exact_named_tuple_from_aaaaa _ =
  let value = decoded (json ~names:[ "mapped" ] "AAAAA") in
  assert_equal
    [ named_mapping ~name:"mapped" ~source:"source.cbl" ~original_line:0
        ~original_column:0 ]
    value.named_mappings;
  assert_equal (mapped_name_projection value) value.mapped_names

let test_named_tuple_tracks_source_delta _ =
  let value =
    decoded
      (json ~sources:[ "source-0.cbl"; "source-1.cbl" ] ~names:[ "mapped" ]
         "ACAAA")
  in
  assert_equal
    [ named_mapping ~name:"mapped" ~source:"source-1.cbl" ~original_line:0
        ~original_column:0 ]
    value.named_mappings;
  assert_equal [ "mapped" ] value.mapped_names

let test_named_tuple_tracks_original_line_delta _ =
  let value = decoded (json ~names:[ "mapped" ] "AACAA") in
  assert_equal
    [ named_mapping ~name:"mapped" ~source:"source.cbl" ~original_line:1
        ~original_column:0 ]
    value.named_mappings;
  assert_equal [ "mapped" ] value.mapped_names

let test_named_tuple_tracks_original_column_delta _ =
  let value = decoded (json ~names:[ "mapped" ] "AAACA") in
  assert_equal
    [ named_mapping ~name:"mapped" ~source:"source.cbl" ~original_line:0
        ~original_column:1 ]
    value.named_mappings;
  assert_equal [ "mapped" ] value.mapped_names

let test_unmapped_name_is_not_reported _ =
  let value = decoded (json ~names:[ "mapped"; "retained-only" ] "AAAAA") in
  assert_equal [ "mapped" ] value.mapped_names

let test_mapped_names_are_sorted_and_deduplicated _ =
  let value = decoded (json ~names:[ "z"; "a" ] "AAAAA,AAAAC,AAAAD") in
  assert_equal 3 value.stats.named_segment_count;
  assert_equal 2 value.stats.distinct_mapped_name_count;
  assert_equal
    [ named_mapping ~name:"z" ~source:"source.cbl" ~original_line:0
        ~original_column:0;
      named_mapping ~name:"a" ~source:"source.cbl" ~original_line:0
        ~original_column:0;
      named_mapping ~name:"z" ~source:"source.cbl" ~original_line:0
        ~original_column:0 ]
    value.named_mappings;
  assert_equal (mapped_name_projection value) value.mapped_names;
  assert_equal [ "a"; "z" ] value.mapped_names

let test_empty_map_allowed _ =
  let source_map = json ~sources:[] "" in
  let value = decoded source_map in
  assert_equal (String.length source_map) value.stats.byte_count;
  assert_equal 0 value.stats.segment_count;
  assert_equal 0 value.stats.source_count;
  assert_equal 0 value.stats.name_count

let test_empty_map_rejected_when_required _ =
  match Source_map.decode ~empty_policy:Source_map.Require_nonempty (json ~sources:[] "") with
  | Ok _ -> assert_failure "Require_nonempty should reject an empty map"
  | Error error -> assert_equal "SMAP-E018" error.code

let test_empty_generated_lines_are_valid _ =
  let value = decoded (json ~sources:[] ";;A;") in
  assert_equal 1 value.stats.segment_count

let test_empty_comma_segment_is_invalid _ =
  assert_error ~contains:"segment 2" "SMAP-E010" (json "A,,A")

let test_invalid_base64_alphabet _ =
  assert_error ~contains:"generated line 1, segment 1" "SMAP-E006" (json "!")

let test_unterminated_vlq _ =
  assert_error ~contains:"VLQ continuation" "SMAP-E007" (json "g")

let test_two_field_segment_is_invalid _ =
  assert_error "SMAP-E009" (json "AA")

let test_three_field_segment_is_invalid _ =
  assert_error "SMAP-E009" (json "AAA")

let test_six_field_segment_is_invalid _ =
  assert_error "SMAP-E009" (json "AAAAAA")

let test_negative_source_index _ =
  assert_error ~contains:"source index became negative" "SMAP-E012"
    (json "ADAA")

let test_out_of_bounds_source_index _ =
  assert_error ~contains:"source index" "SMAP-E013" (json "ACAA")

let test_negative_name_index _ =
  assert_error ~contains:"name index became negative" "SMAP-E014"
    (json ~names:[ "name" ] "AAAAD")

let test_out_of_bounds_name_index _ =
  assert_error ~contains:"name index" "SMAP-E015"
    (json ~names:[ "name" ] "AAAAC")

let test_negative_generated_column_after_line_reset _ =
  assert_error ~contains:"generated line 2" "SMAP-E011" (json ~sources:[] "C;D")

let test_negative_original_line _ =
  assert_error ~contains:"original line became negative" "SMAP-E016"
    (json "AADA")

let test_multibyte_negative_original_line _ =
  assert_error ~contains:"original line became negative" "SMAP-E016"
    (json "AAhCA")

let test_negative_original_column _ =
  assert_error ~contains:"original column became negative" "SMAP-E017"
    (json "AAAD")

let test_vlq_overflow _ =
  assert_error ~contains:"overflows bounded integer" "SMAP-E008"
    (json (String.make 13 '/'))

let test_invalid_json _ =
  assert_error "SMAP-E001" "{"

let test_non_object_root _ =
  assert_error "SMAP-E002" "[]"

let test_wrong_version _ =
  assert_error "SMAP-E003"
    "{\"version\":2,\"sources\":[],\"names\":[],\"mappings\":\"\"}"

let test_duplicate_version _ =
  assert_error ~contains:"version" "SMAP-E019"
    "{\"version\":3,\"version\":2,\"sources\":[],\"names\":[],\"mappings\":\"\"}"

let test_duplicate_mappings _ =
  assert_error ~contains:"mappings" "SMAP-E019"
    "{\"version\":3,\"sources\":[],\"names\":[],\"mappings\":\"\",\"mappings\":\"A\"}"

let test_missing_required_field _ =
  assert_error ~contains:"mappings" "SMAP-E004"
    "{\"version\":3,\"sources\":[],\"names\":[]}"

let test_wrong_required_field_types _ =
  assert_error "SMAP-E005"
    "{\"version\":3,\"sources\":\"source\",\"names\":[],\"mappings\":\"\"}";
  assert_error "SMAP-E005"
    "{\"version\":3,\"sources\":[],\"names\":[1],\"mappings\":\"\"}";
  assert_error "SMAP-E005"
    "{\"version\":3,\"sources\":[],\"names\":[],\"mappings\":1}"

let test_invalid_map_has_no_partial_result _ =
  match Source_map.decode (json ~sources:[] "A,!") with
  | Ok value ->
      assert_failure
        (Printf.sprintf "invalid map unexpectedly returned %d segments"
           value.stats.segment_count)
  | Error error ->
      assert_equal "SMAP-E006" error.code;
      assert_bool "later invalid segment has context"
        (String.length error.message > 0)

let test_cross_line_accumulators _ =
  let value =
    decoded
      (json ~sources:[ "s0"; "s1" ] ~names:[ "n0"; "n1" ] "ACAAC;ADAAA")
  in
  assert_equal 2 value.stats.segment_count;
  assert_equal 2 value.stats.located_segment_count;
  assert_equal 2 value.stats.named_segment_count;
  assert_equal
    [ named_mapping ~name:"n1" ~source:"s1" ~original_line:0
        ~original_column:0;
      named_mapping ~name:"n1" ~source:"s0" ~original_line:0
        ~original_column:0 ]
    value.named_mappings;
  assert_equal (mapped_name_projection value) value.mapped_names;
  assert_equal [ "n1" ] value.mapped_names

let generated_mappings_field source_map =
  match Yojson.Safe.from_string source_map with
  | `Assoc fields -> (
      match List.assoc_opt "mappings" fields with
      | Some (`String mappings) -> mappings
      | _ -> assert_failure "writer output has no string mappings field")
  | _ -> assert_failure "writer output root is not an object"

let writer_mapping ~line ~column : Cabol_uplc.Position_tracker.mapping =
  {
    generated_pos = { line; column };
    source_loc =
      {
        Cabol_common.Ast.filename = "source.clog";
        line_start = 1;
        line_end = 1;
        col_start = 0;
        col_end = 1;
      };
    name = None;
  }

let test_writer_preserves_ascending_columns_on_completed_and_final_lines _ =
  let mappings =
    [ writer_mapping ~line:1 ~column:2;
      writer_mapping ~line:1 ~column:8;
      writer_mapping ~line:2 ~column:1;
      writer_mapping ~line:2 ~column:7 ]
  in
  let actual =
    Cabol_uplc.Source_map_v3_writer.generate ~input_file:"source.clog"
      ~output_file:"out.uplc" ~mappings
    |> generated_mappings_field
  in
  let expected =
    Cabol_uplc.Vlq_encoder.encode_mappings
      [ [ [ 2; 0; 0; 0 ]; [ 6; 0; 0; 0 ] ];
        [ [ 1; 0; 0; 0 ]; [ 6; 0; 0; 0 ] ] ]
  in
  assert_equal ~msg:"writer must delta-encode each generated line left-to-right"
    ~printer:(fun value -> value) expected actual

let assert_generated_text_error ~code ~contains ~generated_text source_map =
  match Source_map.validate_generated_text ~generated_text source_map with
  | Ok _ -> assert_failure ("expected " ^ code ^ ", got Ok")
  | Error error ->
      assert_equal ~msg:"stable generated-text error code" code error.code;
      assert_bool
        (Printf.sprintf "error message should contain %S: %s" contains
           error.message)
        (let fragment_length = String.length contains in
         let message_length = String.length error.message in
         let rec search index =
           if index + fragment_length > message_length then false
           else if String.sub error.message index fragment_length = contains then
             true
           else search (index + 1)
         in
         fragment_length = 0 || search 0)

let many_names_json ~count ~extra_segments =
  let names = List.init count (fun index -> "n" ^ string_of_int index) in
  let buffer = Buffer.create (count * 6) in
  Buffer.add_string buffer "AAAAA";
  for _ = 1 to count - 1 + extra_segments do
    Buffer.add_string buffer ",AAAAC"
  done;
  (names, json ~names (Buffer.contents buffer))

let test_last_of_many_names_resolved _ =
  let count = 3000 in
  let _, source_map = many_names_json ~count ~extra_segments:0 in
  let value = decoded source_map in
  assert_equal count value.stats.name_count;
  assert_equal count value.stats.named_segment_count;
  assert_equal
    (named_mapping ~name:("n" ^ string_of_int (count - 1)) ~source:"source.cbl"
       ~original_line:0 ~original_column:0)
    (List.hd (List.rev value.named_mappings))

let test_name_index_past_many_names_is_bounds_error _ =
  let count = 3000 in
  let _, source_map = many_names_json ~count ~extra_segments:1 in
  assert_error
    ~contains:
      (Printf.sprintf "name index %d is outside 0..%d" count (count - 1))
    "SMAP-E015" source_map

let test_generated_line_must_exist_in_emitted_text _ =
  assert_generated_text_error ~code:"SMAP-E020" ~contains:"generated line 2"
    ~generated_text:"x" (json ";AAAA")

let test_generated_column_must_fit_emitted_line _ =
  assert_generated_text_error ~code:"SMAP-E021"
    ~contains:"generated column 2 is outside line length 1"
    ~generated_text:"x" (json "EAAA")

let test_generated_end_column_and_trailing_line_are_valid _ =
  let at_end =
    Source_map.validate_generated_text ~generated_text:"x" (json "CAAA")
  in
  let trailing_line =
    Source_map.validate_generated_text ~generated_text:"x\n" (json ";AAAA")
  in
  assert_bool "a mapping may land exactly at end of a generated line"
    (Result.is_ok at_end);
  assert_bool "a final newline creates a real empty generated line"
    (Result.is_ok trailing_line)

let suite =
  "source_map_v3"
  >::: [
         "one-field segment" >:: test_one_field_segment;
         "four-field located segment" >:: test_four_field_located_segment;
         "five-field named segment" >:: test_five_field_named_segment;
         "exact named tuple from AAAAA" >:: test_exact_named_tuple_from_aaaaa;
         "named tuple source delta" >:: test_named_tuple_tracks_source_delta;
         "named tuple line delta" >:: test_named_tuple_tracks_original_line_delta;
         "named tuple column delta"
         >:: test_named_tuple_tracks_original_column_delta;
         "unmapped name excluded" >:: test_unmapped_name_is_not_reported;
         "mapped names sorted and deduplicated"
         >:: test_mapped_names_are_sorted_and_deduplicated;
         "empty map allowed" >:: test_empty_map_allowed;
         "empty map rejected when required" >:: test_empty_map_rejected_when_required;
         "empty generated lines" >:: test_empty_generated_lines_are_valid;
         "empty comma segment rejected" >:: test_empty_comma_segment_is_invalid;
         "invalid alphabet" >:: test_invalid_base64_alphabet;
         "unterminated VLQ" >:: test_unterminated_vlq;
         "two-field segment rejected" >:: test_two_field_segment_is_invalid;
         "three-field segment rejected" >:: test_three_field_segment_is_invalid;
         "six-field segment rejected" >:: test_six_field_segment_is_invalid;
         "negative source index" >:: test_negative_source_index;
         "out-of-bounds source index" >:: test_out_of_bounds_source_index;
         "negative name index" >:: test_negative_name_index;
         "out-of-bounds name index" >:: test_out_of_bounds_name_index;
         "generated column reset" >:: test_negative_generated_column_after_line_reset;
         "negative original line" >:: test_negative_original_line;
         "multi-byte negative original line"
         >:: test_multibyte_negative_original_line;
         "negative original column" >:: test_negative_original_column;
         "VLQ overflow" >:: test_vlq_overflow;
         "invalid JSON" >:: test_invalid_json;
         "non-object root" >:: test_non_object_root;
         "wrong version" >:: test_wrong_version;
         "duplicate version" >:: test_duplicate_version;
         "duplicate mappings" >:: test_duplicate_mappings;
         "missing required field" >:: test_missing_required_field;
         "wrong required field types" >:: test_wrong_required_field_types;
         "all-or-nothing validation" >:: test_invalid_map_has_no_partial_result;
         "cross-line accumulators" >:: test_cross_line_accumulators;
         "writer preserves ascending columns on every line"
         >:: test_writer_preserves_ascending_columns_on_completed_and_final_lines;
         "last of many names resolved from precomputed lookup"
         >:: test_last_of_many_names_resolved;
         "name index past many names is bounds error"
         >:: test_name_index_past_many_names_is_bounds_error;
         "generated line exists in emitted text"
         >:: test_generated_line_must_exist_in_emitted_text;
         "generated column fits emitted line"
         >:: test_generated_column_must_fit_emitted_line;
         "generated end column and trailing line are valid"
         >:: test_generated_end_column_and_trailing_line_are_valid;
       ]

let () = run_test_tt_main suite
