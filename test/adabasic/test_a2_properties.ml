open OUnit2

open Cabol_adabasic

module Eval = Basic_eval

let resolve_dependency path =
  let path = String.trim path in
  if Filename.is_relative path then
    Filename.concat (Filename.dirname Sys.executable_name) path
  else path

let cli =
  match Sys.getenv_opt "ADABASIC_A2_CLI" with
  | Some path -> resolve_dependency path
  | None -> resolve_dependency Adabasic_a2_properties_paths.cli

let sample =
  match Sys.getenv_opt "ADABASIC_A2_SAMPLE" with
  | Some path -> resolve_dependency path
  | None -> resolve_dependency Adabasic_a2_properties_paths.sample

let read path = In_channel.with_open_bin path In_channel.input_all

let write path text =
  Out_channel.with_open_bin path (fun channel -> output_string channel text)

let quote = Filename.quote

let rec temp_dir prefix =
  let directory = Filename.temp_file prefix "" in
  Sys.remove directory;
  try Unix.mkdir directory 0o700; directory with
  | Unix.Unix_error (Unix.EEXIST, _, _) -> temp_dir prefix

let with_temp_dir prefix f =
  let directory = temp_dir prefix in
  Fun.protect
    ~finally:(fun () ->
      Array.iter
        (fun name ->
          let path = Filename.concat directory name in
          try Sys.remove path with Sys_error _ -> ())
        (Sys.readdir directory);
      try Unix.rmdir directory with Unix.Unix_error _ -> ())
    (fun () -> f directory)

type cli_result = { status : int; stdout : string; stderr : string }

let run_cli ~directory args =
  let stdout_path = Filename.concat directory "stdout.txt" in
  let stderr_path = Filename.concat directory "stderr.txt" in
  let command =
    "cd " ^ quote directory ^ " && " ^ quote cli ^ " "
    ^ String.concat " " (List.map quote args) ^ " >" ^ quote stdout_path
    ^ " 2>" ^ quote stderr_path
  in
  let status = Sys.command command in
  let result =
    { status; stdout = read stdout_path; stderr = read stderr_path }
  in
  Sys.remove stdout_path;
  Sys.remove stderr_path;
  result

let contains text needle =
  let rec loop index =
    if index + String.length needle > String.length text then false
    else if String.sub text index (String.length needle) = needle then true
    else loop (index + 1)
  in
  loop 0

let replace_once source needle replacement =
  let rec seek index =
    if index + String.length needle > String.length source then
      assert_failure ("missing replacement needle: " ^ needle)
    else if String.sub source index (String.length needle) = needle then
      String.sub source 0 index ^ replacement
      ^ String.sub source (index + String.length needle)
          (String.length source - index - String.length needle)
    else seek (index + 1)
  in
  seek 0

let pipe_replace needle replacement source =
  replace_once source needle replacement

let no_locations text =
  let erase line =
    match String.rindex_opt line '[' with
    | Some start
      when start > 0 && String.length line > start + 4
           && String.sub line start 4 = "[at "
           && line.[String.length line - 1] = ']' ->
        String.sub line 0 (start - 1)
    | _ -> line
  in
  text |> String.split_on_char '\n' |> List.map erase
  |> String.concat "\n"

let uppercase_outside_strings text =
  let buffer = Buffer.create (String.length text) in
  let rec scan index in_string =
    if index >= String.length text then Buffer.contents buffer
    else
      let c = text.[index] in
      if c = '"' then (
        Buffer.add_char buffer c;
        if in_string && index + 1 < String.length text
           && text.[index + 1] = '"' then (
          Buffer.add_char buffer text.[index + 1];
          scan (index + 2) true)
        else scan (index + 1) (not in_string))
      else (
        Buffer.add_char buffer (if in_string then c else Char.uppercase_ascii c);
        scan (index + 1) in_string)
  in
  scan 0 false

let checked_signature ~filename source =
  match Basic_check.check_source ~filename source with
  | Ok contract -> no_locations (Basic_core_explain.render contract)
  | Error error -> assert_failure (Syntax.error_to_string error)

let assert_checked ~filename source =
  match Basic_check.check_source ~filename source with
  | Ok contract -> contract
  | Error error -> assert_failure (Syntax.error_to_string error)

let int n = Eval.Integer (Z.of_int n)

let values elements =
  Eval.List
    { type_name = "Values"; elements = List.map int elements;
      max_size = Z.of_int 4 }

let decision contract choice items =
  match
    Eval.evaluate_validator contract ~validator:"Check"
      [ int choice; values items ]
  with
  | Ok { Eval.decision; _ } -> decision
  | Error error -> assert_failure (Eval.error_to_string error)

(* Split boundary: the legacy PROGRAM sample above uses its supported bounded
   FOR EACH/SELECT/IF surface but has no physical-continuation grammar.  This
   located fixture carries the real continuation and deeper nested blocks
   through Syntax_parser -> Basic_check -> Basic_eval. *)
let structured_source =
  {|CONTRACT StructuredMatrix
TARGET Cardano.PlutusV3
TYPE Values AS LIST OF Integer MAX 4
TYPE Status AS ENUM (Open, Closed)
REM CONTRACT ACCEPT END IF END SELECT must remain a comment.
VALIDATOR Check SPENDING
PARAMETER Choice AS Integer
PARAMETER Items AS Values
' CONTRACT ACCEPT END IF END SELECT must remain a comment.
FOR EACH Item IN Items
IF Item > 0 THEN
SELECT CASE Choice
CASE 1
REQUIRE Item >= 2 _
  AND Item <= 3
CASE ELSE
REQUIRE Item >= 1
END SELECT
ELSE
REJECT "negative item"
END IF
NEXT Item
ACCEPT
END VALIDATOR
END CONTRACT
|}

let assert_decision expected actual =
  match expected, actual with
  | `Accept, Eval.Accepted -> ()
  | `Reject, Eval.Rejected _ -> ()
  | `Accept, Eval.Rejected message ->
      assert_failure ("expected ACCEPT, got REJECT: " ^ message)
  | `Reject, Eval.Accepted -> assert_failure "expected REJECT, got ACCEPT"

type case_variant = { source : string; words : string list }

let is_word_char c =
  (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')
  || (c >= '0' && c <= '9') || c = '_'

let has_letter word =
  String.exists
    (fun c -> (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z'))
    word

let case_fold_variant variant source =
  let length = String.length source in
  let is_space c = c = ' ' || c = '\t' in
  let word_is_rem word = String.uppercase_ascii word = "REM" in
  let occurrence = ref 0 in
  let words = ref [] in
  let choose_upper occurrence =
    (* A 5-bit Gray-code matrix gives 32 deterministic renderings.  Every
       occurrence sees both polarities, while the vector of occurrences has
       substantially more than two byte-distinct renderings. *)
    let gray = variant lxor (variant lsr 1) in
    (gray lsr (occurrence mod 5)) land 1 = 1
  in
  let rec copy_string index buffer =
    if index >= length then index
    else (
      Buffer.add_char buffer source.[index];
      if source.[index] = '"' then
        if index + 1 < length && source.[index + 1] = '"' then (
          Buffer.add_char buffer source.[index + 1];
          copy_string (index + 2) buffer)
        else index + 1
      else copy_string (index + 1) buffer)
  in
  let rec copy_comment index buffer =
    if index >= length then index
    else (
      Buffer.add_char buffer source.[index];
      if source.[index] = '\n' then index + 1
      else copy_comment (index + 1) buffer)
  in
  let rec scan index at_line_start buffer =
    if index >= length then Buffer.contents buffer
    else
      match source.[index] with
      | '"' ->
          Buffer.add_char buffer source.[index];
          scan (copy_string (index + 1) buffer) false buffer
      | '\'' ->
          scan (copy_comment index buffer) true buffer
      | '\n' ->
          Buffer.add_char buffer '\n';
          scan (index + 1) true buffer
      | c when is_word_char c ->
          let finish =
            let rec find j =
              if j < length && is_word_char source.[j] then find (j + 1) else j
            in
            find index
          in
          let word = String.sub source index (finish - index) in
          let before_word = at_line_start in
          let after_word = if finish < length then source.[finish] else ' ' in
          if before_word && word_is_rem word
             && (finish = length || is_space after_word || after_word = '\n') then
            scan (copy_comment index buffer) true buffer
          else (
            let foldable = has_letter word in
            let current_occurrence = !occurrence in
            if foldable then incr occurrence;
            let upper = foldable && choose_upper current_occurrence in
            let rendered =
              if upper then String.uppercase_ascii word
              else String.lowercase_ascii word
            in
            if foldable then words := rendered :: !words;
            Buffer.add_string buffer rendered;
            scan finish false buffer)
      | c ->
          Buffer.add_char buffer c;
          scan (index + 1) (at_line_start && is_space c) buffer
  in
  let source = scan 0 true (Buffer.create length) in
  { source; words = List.rev !words }

let protected_fragments source =
  let length = String.length source in
  let is_space c = c = ' ' || c = '\t' in
  let word_end index =
    let rec loop j = if j < length && is_word_char source.[j] then loop (j + 1) else j in
    loop index
  in
  let comment_end index =
    match String.index_from_opt source index '\n' with
    | Some newline -> newline
    | None -> length
  in
  let string_end index =
    let rec loop j =
      if j >= length then length
      else if source.[j] = '"' then
        if j + 1 < length && source.[j + 1] = '"' then loop (j + 2)
        else j + 1
      else loop (j + 1)
    in
    loop index
  in
  let rec scan index at_line_start reversed =
    if index >= length then List.rev reversed
    else
      match source.[index] with
      | '"' ->
          let finish = string_end (index + 1) in
          let fragment = String.sub source index (finish - index) in
          scan finish false (fragment :: reversed)
      | '\'' ->
          let finish = comment_end index in
          let fragment = String.sub source index (finish - index) in
          scan finish true (fragment :: reversed)
      | '\n' -> scan (index + 1) true reversed
      | c when is_word_char c ->
          let finish = word_end index in
          let word = String.sub source index (finish - index) in
          let rem_comment =
            at_line_start && String.uppercase_ascii word = "REM"
            && (finish = length || is_space source.[finish]
                || source.[finish] = '\n')
          in
          if rem_comment then
            let comment_finish = comment_end index in
            let fragment = String.sub source index (comment_finish - index) in
            scan comment_finish true (fragment :: reversed)
          else scan finish false reversed
      | c -> scan (index + 1) (at_line_start && is_space c) reversed
  in
  scan 0 true []

let source_map_segment_count map_text =
  let json =
    try Yojson.Safe.from_string (String.trim map_text)
    with Yojson.Json_error message ->
      assert_failure ("source-map JSON is invalid: " ^ message)
  in
  let field name =
    match json with
    | `Assoc fields ->
        (match List.assoc_opt name fields with
         | Some value -> value
         | None -> assert_failure ("source-map field is missing: " ^ name))
    | _ -> assert_failure "source-map root is not an object"
  in
  (match field "version" with
   | `Int 3 | `Intlit "3" -> ()
   | _ -> assert_failure "source-map version is not integer 3");
  let mappings =
    match field "mappings" with
    | `String value -> value
    | _ -> assert_failure "source-map mappings is not a string"
  in
  let raw_segments =
    mappings |> String.split_on_char ';'
    |> List.fold_left
         (fun acc line ->
           List.fold_left
             (fun acc segment ->
               if String.trim segment = "" then acc else segment :: acc)
             acc (String.split_on_char ',' line))
         []
  in
  assert_bool "source-map has non-empty encoded mapping segments"
    (raw_segments <> []);
  let decoded =
    match
      Cabol_backend.Source_map_v3.decode
        ~empty_policy:Cabol_backend.Source_map_v3.Require_nonempty map_text
    with
    | Ok decoded -> decoded
    | Error error ->
        assert_failure (Cabol_backend.Source_map_v3.error_to_string error)
  in
  assert_bool "source-map decoder found mapping segments"
    (decoded.stats.segment_count > 0);
  decoded.stats.segment_count

let test_program_route_and_anti_template _ =
  let source_text = read sample in
  (match Surface.parse_program source_text with
   | Error { line; message } ->
       assert_failure (Printf.sprintf "sample line %d: %s" line message)
   | Ok program ->
       assert_equal "StructuredPropertyGate" program.name);
  with_temp_dir "adabasic-a2-route-" (fun directory ->
    let first = Filename.concat directory "first.uplc" in
    let second = Filename.concat directory "second.uplc" in
    let first_result =
      run_cli ~directory
        [ "program"; "compile"; sample; "-o"; first; "--source-map" ]
    in
    assert_equal ~msg:first_result.stderr 0 first_result.status;
    assert_bool "PROGRAM compile reports host-fold route"
      (contains first_result.stdout "mode=host-fold");
    assert_bool "PROGRAM compile did not enter a canonical FC route"
      (not (contains first_result.stdout "FC01")
       && not (contains first_result.stdout "FC03")
       && not (contains first_result.stdout "FC05"));
    let first_uplc = read first in
    let first_map = read (first ^ ".map") in
    let first_uplc_trimmed = String.trim first_uplc in
    let first_map_trimmed = String.trim first_map in
    assert_bool "PROGRAM UPLC is not empty"
      (first_uplc_trimmed <> "");
    assert_bool "PROGRAM compile emits a real UPLC program"
      (String.starts_with ~prefix:"(program " first_uplc_trimmed);
    assert_bool "PROGRAM source map is not empty" (first_map_trimmed <> "");
    let first_segments = source_map_segment_count first_map in
    assert_bool "PROGRAM source map has decoded segments" (first_segments > 0);
    let function_variant =
      pipe_replace "FUNCTION Add(left, right) = left + right"
        "fUnCtIoN Add(left, right) = left + right" source_text
    in
    let function_variant_path =
      Filename.concat directory "function-variant.abas"
    in
    let function_variant_uplc_path =
      Filename.concat directory "function-variant.uplc"
    in
    write function_variant_path function_variant;
    let function_variant_result =
      run_cli ~directory
        [ "program"; "compile"; function_variant_path; "-o";
          function_variant_uplc_path; "--source-map" ]
    in
    assert_equal ~msg:function_variant_result.stderr 0
      function_variant_result.status;
    assert_bool "FUNCTION case variant reports host-fold route"
      (contains function_variant_result.stdout "mode=host-fold");
    assert_bool "FUNCTION case variant did not enter a canonical FC route"
      (not (contains function_variant_result.stdout "FC01")
       && not (contains function_variant_result.stdout "FC03")
       && not (contains function_variant_result.stdout "FC05"));
    let function_variant_uplc = read function_variant_uplc_path in
    let function_variant_map = read (function_variant_uplc_path ^ ".map") in
    let function_variant_uplc_trimmed = String.trim function_variant_uplc in
    let function_variant_map_trimmed = String.trim function_variant_map in
    assert_bool "FUNCTION case variant UPLC is not empty"
      (function_variant_uplc_trimmed <> "");
    assert_bool "FUNCTION case variant emits a real UPLC program"
      (String.starts_with ~prefix:"(program " function_variant_uplc_trimmed);
    assert_bool "FUNCTION case variant source map is not empty"
      (function_variant_map_trimmed <> "");
    assert_bool "FUNCTION case variant source map has decoded segments"
      (source_map_segment_count function_variant_map > 0);
    assert_equal first_uplc function_variant_uplc;
    assert_equal first_map function_variant_map;
    let generic =
      run_cli ~directory [ "compile"; sample; "-o"; second; "--source-map" ]
    in
    assert_equal ~msg:generic.stderr 0 generic.status;
    assert_equal first_uplc (read second);
    assert_equal first_map (read (second ^ ".map"));
    let check = run_cli ~directory [ "check"; sample ] in
    assert_equal ~msg:check.stderr 0 check.status;
    assert_bool "check accepts the PROGRAM sample" (contains check.stdout "ok:");
    let route = run_cli ~directory [ "contract"; "format"; sample ] in
    assert_equal 1 route.status;
    assert_equal "" route.stdout;
    assert_bool "canonical route rejects the rich legacy sample"
      (contains route.stderr "[ABAS-E2101]");
    assert_bool "canonical route diagnostic retains the sample filename"
      (contains route.stderr sample);
    (* The rich legacy sample deliberately contains Surface-only FUNCTION/TYPE
       and range-FOR syntax.  The located parser rejects it before the shared
       PROGRAM-vs-CONTRACT guard.  Pin that guard separately with the smallest
       route-compatible PROGRAM probe; this keeps the split explicit without
       weakening the sample's native structured surface. *)
    let route_probe = Filename.concat directory "route-probe.abas" in
    write route_probe "PROGRAM RouteProbe\nLET x = 1\nACCEPT\n";
    let probe = run_cli ~directory [ "contract"; "format"; route_probe ] in
    assert_equal 1 probe.status;
    assert_equal "" probe.stdout;
    assert_equal
      "[ABAS-CLI-CONTRACT-ROUTE] adabasic contract format requires canonical CONTRACT input; for legacy PROGRAM input, use: adabasic format FILE.abas\n"
      probe.stderr;
    let variant =
      source_text
      |> pipe_replace "PROGRAM StructuredPropertyGate" "PROGRAM RenamedPropertyGate"
      |> pipe_replace "CONST Minimum = 3" "CONST Minimum = 4"
      |> pipe_replace "' CONTRACT ACCEPT END IF END SELECT: comment text must stay inert."
           "' CONTRACT ACCEPT END IF END SELECT: changed comment remains inert."
      |> pipe_replace "DIM Base AS INT = Add(1, 2)"
           "DIM   Base AS INT = Add(1, 2)"
      |> pipe_replace "CASE Open" "CASE Closed"
      |> pipe_replace "FUNCTION Add(left, right) = left + right"
           "fUnCtIoN Add(left, right) = left + right"
    in
    let variant_path = Filename.concat directory "variant.abas" in
    let variant_uplc_path = Filename.concat directory "variant.uplc" in
    write variant_path variant;
    let variant_result =
      run_cli ~directory
        [ "program"; "compile"; variant_path; "-o"; variant_uplc_path;
          "--source-map" ]
    in
    assert_equal ~msg:variant_result.stderr 0 variant_result.status;
    assert_bool "anti-template variant remains ordinary host-fold PROGRAM"
      (contains variant_result.stdout "mode=host-fold");
    assert_bool "anti-template variant did not enter a canonical FC route"
      (not (contains variant_result.stdout "FC01")
       && not (contains variant_result.stdout "FC03")
       && not (contains variant_result.stdout "FC05"));
    let variant_uplc = read variant_uplc_path in
    let variant_map = read (variant_uplc_path ^ ".map") in
    let variant_uplc_trimmed = String.trim variant_uplc in
    let variant_map_trimmed = String.trim variant_map in
    assert_bool "anti-template UPLC is not empty" (variant_uplc_trimmed <> "");
    assert_bool "anti-template variant emits a real UPLC program"
      (String.starts_with ~prefix:"(program " variant_uplc_trimmed);
    assert_bool "anti-template source map is not empty"
      (variant_map_trimmed <> "");
    assert_bool "anti-template source map has decoded segments"
      (source_map_segment_count variant_map > 0);
    assert_bool "literal/branch/name variant changes the artifact"
      (variant_uplc <> first_uplc))

let test_case_folding_and_semantics _ =
  let baseline = assert_checked ~filename:"a2-properties.abas" structured_source in
  let baseline_shape =
    no_locations (Basic_core_explain.render baseline)
    |> uppercase_outside_strings
  in
  let comment_text = "CONTRACT ACCEPT END IF END SELECT must remain a comment." in
  assert_bool "REM comment text is present" (contains structured_source comment_text);
  assert_bool "apostrophe comment text is present"
    (contains structured_source "' CONTRACT ACCEPT END IF END SELECT");
  let without_rem_comment =
    pipe_replace ("REM " ^ comment_text ^ "\n") "" structured_source
  in
  let without_apostrophe_comment =
    pipe_replace
      "' CONTRACT ACCEPT END IF END SELECT must remain a comment.\n" ""
      structured_source
  in
  let with_inserted_rem_comment =
    replace_once structured_source "PARAMETER Items AS Values\n"
      ("PARAMETER Items AS Values\n"
       ^ "REM ACCEPT CONTRACT END SELECT inserted at a legal boundary.\n")
  in
  let with_inserted_apostrophe_comment =
    replace_once structured_source "PARAMETER Items AS Values\n"
      ("PARAMETER Items AS Values\n"
       ^ "' END IF REJECT NEXT inserted at a legal boundary.\n")
  in
  List.iter
    (fun (label, source) ->
      let contract = assert_checked ~filename:(label ^ ".abas") source in
      assert_equal baseline_shape
        (no_locations (Basic_core_explain.render contract)
         |> uppercase_outside_strings);
      assert_decision `Accept (decision contract 1 [ 2; 3 ]);
      assert_decision `Reject (decision contract 1 [ 4 ]))
    [ ("a2-rem-removed", without_rem_comment);
      ("a2-apostrophe-removed", without_apostrophe_comment);
      ("a2-rem-inserted", with_inserted_rem_comment);
      ("a2-apostrophe-inserted", with_inserted_apostrophe_comment) ];
  let baseline_protected = protected_fragments structured_source in
  let variants =
    List.init 32 (fun variant -> case_fold_variant variant structured_source)
  in
  let distinct_sources =
    variants |> List.map (fun variant -> variant.source) |> List.sort_uniq String.compare
  in
  assert_equal 32 (List.length distinct_sources);
  let occurrence_count =
    match variants with
    | first :: _ -> List.length first.words
    | [] -> assert_failure "case-fold corpus unexpectedly empty"
  in
  assert_bool "case-fold corpus found case-foldable token occurrences"
    (occurrence_count > 0);
  for occurrence = 0 to occurrence_count - 1 do
    let polarities =
      variants
      |> List.map (fun variant ->
             let word = List.nth variant.words occurrence in
             String.uppercase_ascii word = word)
    in
    assert_bool
      (Printf.sprintf "occurrence %d is uppercased in the matrix" occurrence)
      (List.exists (fun upper -> upper) polarities);
    assert_bool
      (Printf.sprintf "occurrence %d is lowercased in the matrix" occurrence)
      (List.exists (fun upper -> not upper) polarities)
  done;
  List.iter
    (fun variant ->
      assert_equal baseline_protected (protected_fragments variant.source);
      let contract = assert_checked ~filename:"a2-case-fold.abas" variant.source in
      assert_equal baseline_shape
        (no_locations (Basic_core_explain.render contract)
         |> uppercase_outside_strings);
      assert_decision `Accept (decision contract 1 [ 2; 3 ]);
      assert_decision `Reject (decision contract 1 [ 1 ]);
      assert_decision `Reject (decision contract 1 [ 4 ]))
    variants

let test_block_variants_and_evaluator _ =
  let accepting = assert_checked ~filename:"a2-blocks.abas" structured_source in
  let cases =
    [ (1, [ 2; 3 ], `Accept); (1, [ 1 ], `Reject);
      (0, [ 1; 2 ], `Accept); (0, [ 0 ], `Reject);
      (0, [ -1 ], `Reject) ]
  in
  List.iter
    (fun (choice, items, expected) ->
      assert_decision expected (decision accepting choice items))
    cases;
  let nested_case =
    replace_once structured_source "CASE ELSE\nREQUIRE Item >= 1"
      "CASE ELSE\nIF Item >= 1 THEN\nREQUIRE TRUE\nELSE\nREJECT \"closed\"\nEND IF"
  in
  let nested = assert_checked ~filename:"a2-nested.abas" nested_case in
  assert_decision `Accept (decision nested 0 [ 1; 2 ]);
  assert_decision `Reject (decision nested 0 [ 0 ])

let test_continuation_and_physical_evidence _ =
  let filename = "a2-continuation.abas" in
  (match Syntax.lex ~filename structured_source with
   | Error error -> assert_failure (Syntax.error_to_string error)
   | Ok lines ->
       let continued =
         List.find
           (fun line -> List.length line.Syntax.physical_spans = 2)
           lines
       in
       let spans = continued.Syntax.physical_spans in
       assert_equal 2 (List.length spans);
       assert_equal filename (List.hd spans).Syntax.start.filename;
       assert_equal 14 (List.hd spans).Syntax.start.line;
       assert_equal 15 (List.hd (List.tl spans)).Syntax.start.line;
       let and_token =
         List.find
           (fun (token : Syntax.token) -> token.Syntax.span.start.line = 15)
           (Syntax.logical_tokens continued)
       in
       assert_equal (Syntax.Keyword Syntax.And) and_token.Syntax.kind;
       assert_equal filename and_token.Syntax.span.start.filename;
       assert_equal 15 and_token.Syntax.span.start.line;
       assert_equal 3 and_token.Syntax.span.start.column;
       assert_equal 15 and_token.Syntax.span.stop.line;
       assert_equal 6 and_token.Syntax.span.stop.column);
  let contract = assert_checked ~filename structured_source in
  assert_decision `Accept (decision contract 1 [ 2; 3 ]);
  assert_decision `Reject (decision contract 1 [ 4 ]);
  let one_line =
    replace_once structured_source "REQUIRE Item >= 2 _\n  AND Item <= 3"
      "REQUIRE Item >= 2 AND Item <= 3"
  in
  assert_equal
    (checked_signature ~filename structured_source)
    (checked_signature ~filename one_line);
  let failed_continuation =
    replace_once structured_source "AND Item <= 3" "AND Item <= 2"
  in
  let failed_contract = assert_checked ~filename failed_continuation in
  assert_decision `Reject (decision failed_contract 1 [ 2; 3 ]);
  let dangling =
    "CONTRACT C\nTARGET Cardano.PlutusV3\nVALIDATOR V SPENDING\n"
    ^ "REQUIRE TRUE _\n"
  in
  match Syntax_parser.parse ~filename dangling with
  | Ok _ -> assert_failure "dangling continuation unexpectedly parsed"
  | Error error ->
      assert_equal "ABAS-E-DANGLING-CONTINUATION" error.Syntax.code;
      assert_equal "continuation marker has no following physical line"
        error.Syntax.message;
      assert_equal filename error.Syntax.span.start.filename;
      assert_equal 4 error.Syntax.span.start.line;
      assert_equal 14 error.Syntax.span.start.column

let expect_located_error ~label source ~code ~line ~column ~message () =
  let filename = "a2-diagnostics.abas" in
  match Syntax_parser.parse ~filename source with
  | Ok _ -> assert_failure (label ^ ": expected located error")
  | Error error ->
      assert_equal ~msg:label code error.Syntax.code;
      assert_equal ~msg:(label ^ ": message") message error.Syntax.message;
      assert_equal ~msg:(label ^ ": filename") filename
        error.Syntax.span.start.filename;
      assert_equal ~msg:(label ^ ": line") line error.Syntax.span.start.line;
      assert_equal ~msg:(label ^ ": column") column error.Syntax.span.start.column

let test_fail_closed_diagnostics _ =
  let missing_if = replace_once structured_source "END IF\nNEXT Item" "NEXT Item" in
  expect_located_error ~label:"missing END IF" missing_if ~code:"ABAS-E2101"
    ~line:21 ~column:1 ~message:"unexpected block terminator" ();
  let missing_select = replace_once structured_source "END SELECT\nELSE" "ELSE" in
  expect_located_error ~label:"missing END SELECT" missing_select ~code:"ABAS-E2101"
    ~line:18 ~column:1 ~message:"unexpected block terminator" ();
  let misplaced_if = replace_once structured_source "END IF\nNEXT Item" "END SELECT\nNEXT Item" in
  expect_located_error ~label:"misplaced END IF" misplaced_if ~code:"ABAS-E2101"
    ~line:21 ~column:1 ~message:"unexpected block terminator" ();
  let mismatched_next = replace_once structured_source "NEXT Item" "NEXT Other" in
  expect_located_error ~label:"mismatched NEXT" mismatched_next ~code:"ABAS-E2101"
    ~line:22 ~column:1 ~message:"NEXT names \"Other\", expected \"Item\"" ();
  let missing_terminal = replace_once structured_source "ACCEPT\nEND VALIDATOR" "END VALIDATOR" in
  (match Basic_check.check_source ~filename:"a2-diagnostics.abas" missing_terminal with
   | Ok _ -> assert_failure "missing terminal unexpectedly checked"
   | Error error ->
       assert_equal Basic_check.missing_terminal error.Syntax.code;
       assert_equal "validator \"Check\" must terminate on every path"
         error.Syntax.message;
       assert_equal "a2-diagnostics.abas" error.Syntax.span.start.filename;
       assert_equal 6 error.Syntax.span.start.line;
       assert_equal 1 error.Syntax.span.start.column);
  let unreachable = replace_once structured_source "ACCEPT\nEND VALIDATOR"
      "ACCEPT\nREQUIRE TRUE\nEND VALIDATOR" in
  expect_located_error ~label:"unreachable after terminal" unreachable
    ~code:"ABAS-E2104" ~line:24 ~column:1
    ~message:"unreachable statement after terminal" ();
  let malformed_continuation = replace_once structured_source "REQUIRE Item >= 2 _"
      "REQUIRE Item >= 2_" in
  expect_located_error ~label:"malformed continuation" malformed_continuation
    ~code:"ABAS-E2101" ~line:14 ~column:18
    ~message:"unexpected token in expression" ();
  let comment_boundary = replace_once structured_source
      "REM CONTRACT ACCEPT END IF END SELECT must remain a comment."
      "REMARK CONTRACT ACCEPT END IF END SELECT" in
  expect_located_error ~label:"comment boundary near miss" comment_boundary
    ~code:"ABAS-E2101" ~line:5 ~column:1
    ~message:"expected VALIDATOR or END CONTRACT" ()

let formatted_via_cli ~source_path ~directory =
  let result = run_cli ~directory [ "contract"; "format"; source_path ] in
  assert_equal ~msg:result.stderr 0 result.status;
  assert_equal "" result.stderr;
  assert_bool "formatter emits a final newline"
    (String.length result.stdout > 0
     && result.stdout.[String.length result.stdout - 1] = '\n');
  let rec trailing_newlines index count =
    if index = 0 || result.stdout.[index - 1] <> '\n' then count
    else trailing_newlines (index - 1) (count + 1)
  in
  assert_equal 1
    (trailing_newlines (String.length result.stdout) 0);
  result.stdout

let test_formatter_determinism_and_parallelism _ =
  let source_path = Filename.concat (temp_dir "adabasic-a2-format-source-") "fixture.abas" in
  let source_directory = Filename.dirname source_path in
  Fun.protect
    ~finally:(fun () ->
      try Sys.remove source_path with Sys_error _ -> ();
      try Unix.rmdir source_directory with Unix.Unix_error _ -> ())
    (fun () ->
      write source_path structured_source;
      let run_once () =
        let directory = temp_dir "adabasic-a2-format-run-" in
        Fun.protect
          ~finally:(fun () ->
            Array.iter
              (fun name ->
                try Sys.remove (Filename.concat directory name)
                with Sys_error _ -> ())
              (Sys.readdir directory);
            try Unix.rmdir directory with Unix.Unix_error _ -> ())
          (fun () -> directory, formatted_via_cli ~source_path ~directory)
      in
      let first_directory, first = run_once () in
      let second_directory, second = run_once () in
      assert_bool "sequential formatter runs own distinct temp paths"
        (first_directory <> second_directory);
      assert_equal first second;
      let formatted = String.sub first 0 (String.length first - 1) in
      let original_parsed =
        match Syntax_parser.parse ~filename:"a2-original.abas" structured_source with
        | Ok program -> program
        | Error error -> assert_failure (Syntax.error_to_string error)
      in
      assert_equal first (Syntax_format.format original_parsed ^ "\n");
      let reparsed =
        match Syntax_parser.parse ~filename:"a2-formatted.abas" formatted with
          | Ok program -> program
          | Error error -> assert_failure (Syntax.error_to_string error)
      in
      let reformatted = Syntax_format.format reparsed ^ "\n" in
      assert_equal first reformatted;
      assert_equal (Syntax_format.format original_parsed)
        (Syntax_format.format reparsed);
      assert_equal
        (checked_signature ~filename:"a2-original.abas" structured_source)
        (checked_signature ~filename:"a2-formatted.abas" formatted);
      let parallel =
        List.init 4 (fun _ -> Domain.spawn run_once)
        |> List.map Domain.join
      in
      let parallel_directories = List.map fst parallel in
      assert_equal 4
        (parallel_directories |> List.sort_uniq String.compare |> List.length);
      List.iter (fun (_, result) -> assert_equal first result) parallel)

let suite =
  "a2-properties" >::: [
    "program-route-and-anti-template" >:: test_program_route_and_anti_template;
    "case-folding-and-semantics" >:: test_case_folding_and_semantics;
    "block-variants-and-evaluator" >:: test_block_variants_and_evaluator;
    "continuation-and-physical-evidence" >:: test_continuation_and_physical_evidence;
    "fail-closed-diagnostics" >:: test_fail_closed_diagnostics;
    "formatter-determinism-and-parallelism"
      >:: test_formatter_determinism_and_parallelism;
  ]

let () = run_test_tt_main suite
