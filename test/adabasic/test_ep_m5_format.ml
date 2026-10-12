(* EP-ADABASIC M5: format keeps comments and the locked spelling.

   - Formatting the locked fixture keeps its comment and its locked
     purpose line (no rewrite to the older spelling).
   - Leading and trailing comments round-trip on a small source, and
     the older header spelling stays the older spelling.
   - Fix-up B-1: formatting the locked fixture gives the fixture back,
     byte for byte (blank lines kept, 4-space indent for the locked
     spelling); older spellings keep the 2-space, no-blank layout.
   - Fix-up B-2: no comment is lost. A probe with 13 comments keeps all
     13, formats to a fixed point and compiles to the same UPLC; a
     comment the formatter cannot place makes the command refuse.
   - Fix-up B-5: [format] says plainly that it takes no module file. *)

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

let read_file path = In_channel.with_open_text path In_channel.input_all

(* B-1: replaces the lane's "blank lines dropped, 4->2 indent" boundary
   pin on purpose. *)
let test_fixture_byte_for_byte _ =
  let source = read_file fixture_path in
  let program = parse_ok "locked fixture" ~filename:"fmt.abas" source in
  assert_equal ~msg:"format gives the fixture back" ~printer:(fun s -> s)
    source (Format.format program);
  match Cabol_adabasic.Adabasic_canonical_cli.format_source
          ~filename:"fmt.abas" source with
  | Ok formatted ->
      assert_equal ~msg:"format_source gives the fixture back"
        ~printer:(fun s -> s) source formatted
  | Error error ->
      assert_failure ("format_source: " ^ Syntax.error_to_string error)

let older_layout_source =
  String.concat "\n"
    [ "CONTRACT T"; ""; "TARGET PlutusV3"; "VALIDATOR V SPENDING";
      "    CONTEXT Ctx AS SCRIPTCONTEXT"; ""; "    REQUIRE 1 < 2"; "";
      "    ACCEPT"; "END VALIDATOR"; "END CONTRACT"; "" ]

let test_older_layout_unchanged _ =
  let program = parse_ok "older layout" ~filename:"fmt.abas" older_layout_source in
  assert_equal ~msg:"older spelling keeps 2-space indent, no blank lines"
    ~printer:(fun s -> s)
    (String.concat "\n"
       [ "CONTRACT T"; "TARGET PlutusV3"; "VALIDATOR V SPENDING";
         "  CONTEXT Ctx AS SCRIPTCONTEXT"; "  REQUIRE 1 < 2"; "  ACCEPT";
         "END VALIDATOR"; "END CONTRACT" ])
    (Format.format program)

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

(* B-2: the probe has 13 comments in the positions the first run lost. *)
let probe_source =
  String.concat "\n"
    [ "' file header comment"; "CONTRACT Probe";
      "TARGET PlutusV3   ' after target"; "USES VestingDatumV1"; "";
      "' before validator"; "VALIDATOR Main";
      "    SPENDING CONTEXT Ctx   ' on the purpose line";
      "    DIM D AS VestingDatum = Ctx.Datum"; "    ' before require";
      "    REQUIRE D.Beneficiary IN Ctx.Signers   ' trailing on require";
      "    IF Ctx.ValidityStart >= D.Deadline THEN"; "        ' inside if";
      "        REQUIRE Ctx.ValidityStart >= D.Deadline";
      "        ' before else"; "    ELSE";
      "        REJECT   ' trailing on reject"; "        ' before end if";
      "    END IF"; "    ACCEPT"; "    ' before end validator";
      "END VALIDATOR"; "' before end contract"; "END CONTRACT";
      "' after end contract" ]

let format_ok source =
  match Cabol_adabasic.Adabasic_canonical_cli.format_source
          ~filename:"probe.abas" source with
  | Ok formatted -> formatted
  | Error error -> assert_failure ("format: " ^ Syntax.error_to_string error)

let test_probe_keeps_every_comment _ =
  let comments source = List.map snd (Syntax.source_comments source) in
  assert_equal ~msg:"the probe has 13 comments" ~printer:string_of_int 13
    (List.length (comments probe_source));
  let formatted = format_ok probe_source in
  assert_equal ~msg:"all 13 comments survive, in order"
    ~printer:(String.concat "|") (comments probe_source) (comments formatted);
  assert_equal ~msg:"formatting twice gives the same text"
    ~printer:(fun s -> s) formatted (format_ok formatted);
  (* The formatted text still checks (compile equivalence is proved
     through the CLI below). *)
  match Check.check_source ~filename:"probe.abas" formatted with
  | Ok _ -> ()
  | Error error ->
      assert_failure ("formatted probe: " ^ Syntax.error_to_string error)

let test_unplaceable_comment_refuses _ =
  (* A comment on a continued line has no place in the output. *)
  let source =
    String.concat "\n"
      [ "CONTRACT T"; "TARGET PlutusV3"; "VALIDATOR V SPENDING";
        "CONTEXT Ctx AS SCRIPTCONTEXT"; "REQUIRE 1 < _ ' lost note"; "2";
        "ACCEPT"; "END VALIDATOR"; "END CONTRACT"; "" ]
  in
  match Cabol_adabasic.Adabasic_canonical_cli.format_source
          ~filename:"cont.abas" source with
  | Ok formatted -> assert_failure ("format dropped a comment: " ^ formatted)
  | Error error ->
      assert_equal ~msg:"refusal code" ~printer:(fun s -> s)
        "ABAS-E-FORMAT-COMMENT" error.Syntax.code;
      assert_equal ~msg:"refusal is located at the comment line"
        ~printer:string_of_int 5 error.Syntax.span.Syntax.start.Syntax.line

(* ---- CLI ---- *)

let cli_exe = Sys.getenv "ADABASIC_CLI"

let temp_dir =
  let path = Filename.temp_file "ep_m5_" "" in
  Sys.remove path;
  Sys.mkdir path 0o700;
  path

(* Run [adabasic args]; stdout and stderr land in files. *)
let run_cli args =
  let out = Filename.concat temp_dir "out.txt"
  and err = Filename.concat temp_dir "err.txt" in
  let command =
    String.concat " "
      (List.map Filename.quote (cli_exe :: args))
    ^ " > " ^ Filename.quote out ^ " 2> " ^ Filename.quote err
  in
  let status = Sys.command command in
  (status, read_file out, read_file err)

let test_cli_fixture_byte_for_byte _ =
  let status, out, _ = run_cli [ "format"; fixture_path ] in
  assert_equal ~msg:"exit" ~printer:string_of_int 0 status;
  assert_equal ~msg:"the CLI prints the fixture back" ~printer:(fun s -> s)
    (read_file fixture_path) out

let test_cli_probe_same_uplc _ =
  let probe = Filename.concat temp_dir "probe.abas" in
  Out_channel.with_open_text probe (fun oc ->
      output_string oc probe_source);
  let status, formatted, _ = run_cli [ "format"; probe ] in
  assert_equal ~msg:"format exit" ~printer:string_of_int 0 status;
  let again = Filename.concat temp_dir "probe_formatted.abas" in
  Out_channel.with_open_text again (fun oc -> output_string oc formatted);
  let uplc_of path name =
    let target = Filename.concat temp_dir name in
    let status, _, err = run_cli [ "compile"; path; "-o"; target ] in
    assert_equal ~msg:("compile " ^ name ^ ": " ^ err) ~printer:string_of_int
      0 status;
    read_file target
  in
  assert_equal ~msg:"formatted text compiles to the same UPLC"
    (uplc_of probe "a.uplc") (uplc_of again "b.uplc")

let test_cli_refuses_lost_comment _ =
  let path = Filename.concat temp_dir "cont.abas" in
  Out_channel.with_open_text path (fun oc ->
      output_string oc
        (String.concat "\n"
           [ "CONTRACT T"; "TARGET PlutusV3"; "VALIDATOR V SPENDING";
             "CONTEXT Ctx AS SCRIPTCONTEXT"; "REQUIRE 1 < _ ' lost note"; "2";
             "ACCEPT"; "END VALIDATOR"; "END CONTRACT"; "" ]));
  let status, out, err = run_cli [ "format"; path ] in
  assert_bool "non-zero exit" (status <> 0);
  assert_equal ~msg:"no output text" "" out;
  assert_bool ("located diagnostic: " ^ err)
    (contains ~needle:"ABAS-E-FORMAT-COMMENT" err
     && contains ~needle:"lost note" err)

(* B-5: a module file is not a legacy PROGRAM. *)
let test_cli_module_file _ =
  let module_path = Sys.getenv "ADABASIC_MODULE_FILE" in
  let status, out, err = run_cli [ "format"; module_path ] in
  assert_bool "non-zero exit" (status <> 0);
  assert_equal ~msg:"no output text" "" out;
  assert_bool ("says it takes no module file: " ^ err)
    (contains ~needle:"MODULE" err && contains ~needle:"does not format" err);
  assert_bool ("not the legacy PROGRAM message: " ^ err)
    (not (contains ~needle:"LEGACY-RETIRE" err))

let suite =
  "EP-ADABASIC M5 (format keeps comments)"
  >::: [ "fixture keeps comment and spelling"
         >:: test_fixture_keeps_comment_and_spelling;
         "fixture byte for byte" >:: test_fixture_byte_for_byte;
         "older layout unchanged" >:: test_older_layout_unchanged;
         "comments round trip" >:: test_comments_round_trip;
         "probe keeps every comment" >:: test_probe_keeps_every_comment;
         "unplaceable comment refuses" >:: test_unplaceable_comment_refuses;
         "cli fixture byte for byte" >:: test_cli_fixture_byte_for_byte;
         "cli probe same uplc" >:: test_cli_probe_same_uplc;
         "cli refuses lost comment" >:: test_cli_refuses_lost_comment;
         "cli module file" >:: test_cli_module_file ]

let () = run_test_tt_main suite
