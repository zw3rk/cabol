(** Test for COPY REPLACING fix *)

open OUnit2

let test_replacing_pattern _ =
  (* Test that the preprocessor correctly handles COPY REPLACING *)
  let content = {|01 DATUM-RECORD.
   05 :DATUM:-FIELD PIC X(10).
|} in
  let replacements = [(":DATUM:", "CONTRACT")] in
  let result = Cabol_preprocessor.Preprocessor.apply_replacements replacements content in
  (* Check if the result contains CONTRACT-FIELD *)
  let contains_contract_field = 
    try 
      let _ = Str.search_forward (Str.regexp "CONTRACT-FIELD") result 0 in
      true
    with Not_found -> false
  in
  assert_bool "Should replace :DATUM: with CONTRACT" contains_contract_field

let parse_fixture name =
  let path =
    Filename.concat "test/golden/sourcemaps"
      (Filename.concat name (name ^ ".cabol"))
  in
  match Cabol_parser.Parse.parse_file ~copy_dirs:[ "copybooks" ] path with
  | Ok program -> program
  | Error error -> assert_failure (Cabol_parser.Parse.format_error error)

let parse_path ?(copy_dirs = []) path =
  match Cabol_parser.Parse.parse_file ~copy_dirs path with
  | Ok program -> program
  | Error error -> assert_failure (Cabol_parser.Parse.format_error error)

let rec find_data_entry name entries =
  let rec find = function
    | [] -> raise Not_found
    | entry :: rest ->
        (match entry.Cabol_common.Ast.node with
        | Cabol_common.Ast.DataDescription desc when desc.name = name -> entry
        | Cabol_common.Ast.DataDescription desc ->
            (match find_data_entry name desc.subordinates with
            | entry -> entry
            | exception Not_found -> find rest)
        | Cabol_common.Ast.ConditionName _ -> find rest)
  in
  find entries

let find_linkage_entry name program =
  let entries =
    List.concat_map
      (fun (_, _, entries) -> entries)
      program.Cabol_common.Ast.data.node.linkage_records
  in
  find_data_entry name entries

let find_paragraph name program =
  List.find
    (fun (paragraph : Cabol_common.Ast.paragraph Cabol_common.Ast.node) ->
      paragraph.node.name = name)
    program.Cabol_common.Ast.procedure.node.paragraphs

let assert_loc message ~filename ~line ~column loc =
  assert_equal ~msg:(message ^ " source") filename loc.Cabol_common.Ast.filename;
  assert_equal ~msg:(message ^ " line") line loc.line_start;
  assert_equal ~msg:(message ^ " column") column loc.col_start

let assert_end message ~filename ~line ~column loc =
  assert_equal ~msg:(message ^ " source") filename loc.Cabol_common.Ast.filename;
  assert_equal ~msg:(message ^ " end line") line loc.line_end;
  assert_equal ~msg:(message ^ " end column") column loc.col_end

let test_copy_suppressing_origins _ =
  let program = parse_fixture "test_copy_suppressing" in
  let working_storage = program.Cabol_common.Ast.data.node.working_storage in
  let field1 = find_data_entry "FIELD1" working_storage in
  let field2 = find_data_entry "FIELD2" working_storage in
  let field3 = find_data_entry "FIELD3" working_storage in
  assert_loc "copied FIELD1" ~filename:"copybooks/test_suppress.cpy" ~line:2
    ~column:6 field1.loc;
  assert_loc "retained FIELD2 after SUPPRESS"
    ~filename:"copybooks/test_suppress.cpy" ~line:4 ~column:6 field2.loc;
  assert_loc "retained FIELD3 after SUPPRESS"
    ~filename:"copybooks/test_suppress.cpy" ~line:6 ~column:6 field3.loc;
  assert_end "retained FIELD3 at copybook EOF"
    ~filename:"copybooks/test_suppress.cpy" ~line:6 ~column:23 field3.loc;
  let script_info = find_linkage_entry "SCRIPT-INFO" program in
  assert_loc "main SCRIPT-INFO"
    ~filename:
      "test/golden/sourcemaps/test_copy_suppressing/test_copy_suppressing.cabol"
    ~line:20 ~column:10 script_info.loc;
  let paragraph = find_paragraph "MAIN-LOGIC" program in
  assert_loc "main paragraph"
    ~filename:"test/golden/sourcemaps/test_copy_suppressing/test_copy_suppressing.cabol"
    ~line:26 ~column:7 paragraph.loc

let test_replace_directive_origins _ =
  let program = parse_fixture "test_replace_directive" in
  let replacement_decl =
    find_data_entry "WS-TEST-VALUE"
      program.Cabol_common.Ast.data.node.working_storage
  in
  assert_loc "replacement declaration"
    ~filename:
      "test/golden/sourcemaps/test_replace_directive/test_replace_directive.cabol"
    ~line:18 ~column:14 replacement_decl.loc;
  let script_info = find_linkage_entry "SCRIPT-INFO" program in
  assert_loc "replaced-source SCRIPT-INFO"
    ~filename:
      "test/golden/sourcemaps/test_replace_directive/test_replace_directive.cabol"
    ~line:29 ~column:10 script_info.loc;
  let paragraph = find_paragraph "MAIN-LOGIC" program in
  assert_loc "replaced-source paragraph"
    ~filename:
      "test/golden/sourcemaps/test_replace_directive/test_replace_directive.cabol"
    ~line:34 ~column:7 paragraph.loc;
  match paragraph.node.sentences with
  | (move :: _) :: _ ->
      assert_loc "replaced-source MOVE"
        ~filename:
          "test/golden/sourcemaps/test_replace_directive/test_replace_directive.cabol"
        ~line:36 ~column:11 move.loc
  | _ -> assert_failure "expected MAIN-LOGIC to start with MOVE"

let test_replace_adjacent_token_end _ =
  let path = "test/fixtures/source_origin/replace_adjacent.cabol" in
  let program = parse_path path in
  let replacement =
    find_data_entry "RENAMED-FIELD"
      program.Cabol_common.Ast.data.node.working_storage
  in
  assert_loc "REPLACE-adjacent declaration" ~filename:path ~line:10 ~column:10
    replacement.loc;
  assert_end "REPLACE-adjacent declaration before removed directive"
    ~filename:path ~line:10 ~column:27 replacement.loc

let test_multibyte_byte_columns _ =
  let module Preprocessor = Cabol_preprocessor.Preprocessor in
  let text = "\195\169TOKEN" in
  let preprocessed =
    Preprocessor.preprocess_file_with_origins ~copy_dirs:[]
      ~filename:"multibyte.cabol" ~content:text
  in
  let token = Preprocessor.origin_at preprocessed 2 in
  let eof = Preprocessor.origin_at preprocessed (String.length text) in
  assert_equal ~msg:"UTF-8 token starts after two source bytes" 2 token.column;
  assert_equal ~msg:"UTF-8 EOF column counts bytes" 7 eof.column

let test_source_qualified_copybook_collision _ =
  let path = "test/fixtures/source_origin/collision.cabol" in
  let copybook = "test/fixtures/source_origin/origin_collision.cpy" in
  let program = parse_path ~copy_dirs:[ Filename.dirname copybook ] path in
  let entries = program.Cabol_common.Ast.data.node.working_storage in
  let copied = find_data_entry "COPY-FIELD" entries in
  let main = find_data_entry "MAIN-FIELD" entries in
  assert_loc "copybook side of coordinate collision" ~filename:copybook ~line:9
    ~column:10 copied.loc;
  assert_loc "main side of coordinate collision" ~filename:path ~line:10
    ~column:10 main.loc;
  assert_bool "same coordinates must retain distinct physical sources"
    (copied.loc.filename <> main.loc.filename)

let suite =
  "COPY REPLACING tests" >::: [
    "replacing pattern" >:: test_replacing_pattern;
    "COPY/SUPPRESS physical origins" >:: test_copy_suppressing_origins;
    "REPLACE physical origins" >:: test_replace_directive_origins;
    "REPLACE-adjacent token end" >:: test_replace_adjacent_token_end;
    "multibyte source columns are bytes" >:: test_multibyte_byte_columns;
    "source-qualified copybook collision"
    >:: test_source_qualified_copybook_collision;
  ]

let () = run_test_tt_main suite
