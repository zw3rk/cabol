(* EP-ADABASIC M5: format keeps comments and the locked spelling.

   - Formatting the locked fixture keeps its comment and its locked
     purpose line (no rewrite to the older spelling).
   - Leading and trailing comments round-trip on a small source, and
     the older header spelling stays the older spelling.
   - Known boundary (controller allowance): the formatter normalizes
     layout — blank lines are dropped and code is re-indented — so the
     output is not byte-identical with the fixture. Those two facts
     are pinned here. *)

open OUnit2

module Parser = Cabol_adabasic.Syntax_parser
module Format = Cabol_adabasic.Syntax_format
module Check = Cabol_adabasic.Basic_check
module Syntax = Cabol_adabasic.Syntax

let contains ~needle text =
  let needle_length = String.length needle in
  let rec loop index =
    index + needle_length <= String.length text
    && (String.sub text index needle_length = needle || loop (index + 1))
  in
  needle_length = 0 || loop 0

let project_root =
  let rec search directory =
    if Sys.file_exists (Filename.concat directory "dune-project") then
      directory
    else
      let parent = Filename.dirname directory in
      if String.equal parent directory then
        failwith "ep m5 test: could not find project root"
      else search parent
  in
  search (Filename.dirname Sys.executable_name)

let fixture_path =
  Filename.concat project_root "test/family/locked_fc01/family_vesting_claim.abas"

let parse_ok label ~filename source =
  match Parser.parse ~filename source with
  | Ok program -> program
  | Error error ->
      assert_failure
        (label ^ " parse failed: " ^ Syntax.error_to_string error)

let test_fixture_keeps_comment_and_spelling _ =
  assert_bool "locked fixture exists" (Sys.file_exists fixture_path);
  let source = In_channel.with_open_text fixture_path In_channel.input_all in
  let program = parse_ok "locked fixture" ~filename:"fmt.abas" source in
  let formatted = Format.format program in
  assert_bool "keeps the fixture comment"
    (contains
       ~needle:"' The beneficiary must sign, and the deadline must have passed."
       formatted);
  assert_bool "keeps the locked purpose line"
    (contains ~needle:"SPENDING CONTEXT Ctx" formatted);
  assert_bool "does not rewrite to the older spelling"
    (not (contains ~needle:"AS SCRIPTCONTEXT" formatted));
  assert_bool "header stays two-token"
    (contains ~needle:"VALIDATOR Claim\n" formatted);
  (* The formatted fixture still parses and checks. *)
  let reprogram = parse_ok "formatted fixture" ~filename:"fmt.abas" formatted in
  (match Check.check_source ~filename:"fmt.abas" formatted with
  | Ok _ -> ()
  | Error error ->
      assert_failure
        ("formatted fixture check failed: " ^ Syntax.error_to_string error));
  (* Formatting is idempotent on the fixture. *)
  assert_equal ~msg:"format is idempotent" ~printer:(fun s -> s) formatted
    (Format.format reprogram)

let test_layout_boundary _ =
  let source = In_channel.with_open_text fixture_path In_channel.input_all in
  let program = parse_ok "locked fixture" ~filename:"fmt.abas" source in
  let formatted = Format.format program in
  (* Blank lines are dropped and code is re-indented: not byte-identical. *)
  assert_bool "blank lines are dropped"
    (not (contains ~needle:"\n\n" formatted));
  assert_bool "comment is re-indented to the formatter width"
    (contains ~needle:"\n  ' The beneficiary must sign" formatted)

let comment_source =
  String.concat "\n"
    [ "CONTRACT T"; "TARGET PlutusV3"; "VALIDATOR V SPENDING";
      "CONTEXT Ctx AS SCRIPTCONTEXT"; "' leading note";
      "REQUIRE 1 < 2 ' trailing note"; "ACCEPT"; "END VALIDATOR";
      "END CONTRACT"; "" ]

let test_comments_round_trip _ =
  let program = parse_ok "comment source" ~filename:"fmt.abas" comment_source in
  let formatted = Format.format program in
  assert_bool "leading comment kept"
    (contains ~needle:"' leading note" formatted);
  assert_bool "trailing comment kept"
    (contains ~needle:"REQUIRE 1 < 2 ' trailing note" formatted);
  (* The older spelling stays the older spelling. *)
  assert_bool "older header kept"
    (contains ~needle:"VALIDATOR V SPENDING" formatted);
  assert_bool "older context line kept"
    (contains ~needle:"CONTEXT Ctx AS SCRIPTCONTEXT" formatted);
  (* Round-trips through parse and check. *)
  let reprogram =
    parse_ok "formatted comments" ~filename:"fmt.abas" formatted
  in
  (match Check.check_source ~filename:"fmt.abas" formatted with
  | Ok _ -> ()
  | Error error ->
      assert_failure
        ("formatted comments check failed: " ^ Syntax.error_to_string error));
  assert_equal ~msg:"format is idempotent" ~printer:(fun s -> s) formatted
    (Format.format reprogram)

let suite =
  "EP-ADABASIC M5 (format keeps comments)"
  >::: [ "fixture keeps comment and spelling"
         >:: test_fixture_keeps_comment_and_spelling;
         "layout boundary" >:: test_layout_boundary;
         "comments round trip" >:: test_comments_round_trip ]

let () = run_test_tt_main suite
