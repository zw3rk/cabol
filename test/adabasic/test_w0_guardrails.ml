(** Wave 0 — AdaBasic paradigm-guardrail regression tests.

    Pins every row of the AdaBasic column of the guardrail matrix
    (OPEN-WORLD-GOLDEN-SPEC.md §3) on the product route
    ([Syntax_parser], [Basic_check], [Surface], plus the real [adabasic
    check]/[compile] CLI):

    - hard-refused VB.NET LINQ / SQL drift: statement-leading [FROM],
      [WHERE], [JOIN] (any letter case) refuse with located [ABAS-E2308];
      bare [SELECT] (outside [SELECT CASE]) refuses with located
      [ABAS-E2101]; [GOTO]/[GOSUB] refuse with located [ABAS-E2302]
      (GOSUB had no dedicated pin before this suite);
    - an embedded LINQ query expression refuses located ([ABAS-E2101]);
    - positive Structured BASIC: the R1 [ACCEPT] validator checks clean,
      and [SELECT CASE], [FOR EACH]/[NEXT], [IF]/[END IF] parse as the
      structured dispatch/loop/branching constructs (full lowering of
      parameterized bodies is Wave 2b work).

    Sibling suites: test_ox_f07_nongoal_negatives.ml (retro-control
    non-goals), test_w0_guardrails siblings in test/pascard,
    test/cardalog, test/karda. *)

open OUnit2

module A = Cabol_adabasic
module Diagnostic = Cabol_backend.Diagnostic

let contains ~sub s =
  let n = String.length s and m = String.length sub in
  let rec scan i = i + m <= n && (String.sub s i m = sub || scan (i + 1)) in
  m = 0 || scan 0

let count_sub ~sub s =
  let n = String.length s and m = String.length sub in
  let rec scan i acc =
    if i + m > n then acc
    else if String.sub s i m = sub then scan (i + 1) (acc + 1)
    else scan (i + 1) acc
  in
  if m = 0 then 0 else scan 0 0

let project_root =
  let rec loop dir =
    if Sys.file_exists (Filename.concat dir "dune-project") then dir
    else
      let parent = Filename.dirname dir in
      if parent = dir then Sys.getcwd () else loop parent
  in
  loop (Filename.dirname Sys.executable_name)

let adabasic_exe =
  Filename.concat project_root "_build/default/src/adabasic/adabasic_main.exe"

(** Minimal CONTRACT wrapper: the drift statement sits alone on line 4. *)
let wrap_validator body =
  String.concat "\n"
    [
      "CONTRACT W0";
      "TARGET Cardano.PlutusV3";
      "VALIDATOR Check SPENDING";
      body;
      "END VALIDATOR";
      "END CONTRACT";
      "";
    ]

type expect = { code : string; line : int; column : int }

let assert_parser_reject ~label expect source =
  match A.Syntax_parser.parse ~filename:(label ^ ".abas") source with
  | Ok _ -> assert_failure (label ^ ": expected parse failure")
  | Error error ->
      assert_equal ~msg:(label ^ " parse code") ~printer:(fun s -> s)
        expect.code error.A.Syntax.code;
      assert_equal ~msg:(label ^ " parse line") ~printer:string_of_int
        expect.line error.A.Syntax.span.start.line;
      assert_equal ~msg:(label ^ " parse column") ~printer:string_of_int
        expect.column error.A.Syntax.span.start.column

let assert_check_reject ~label expect source =
  match A.Basic_check.check_source ~filename:(label ^ ".abas") source with
  | Ok _ -> assert_failure (label ^ ": expected check failure")
  | Error error ->
      assert_equal ~msg:(label ^ " check code") ~printer:(fun s -> s)
        expect.code error.A.Syntax.code;
      assert_equal ~msg:(label ^ " check line") ~printer:string_of_int
        expect.line error.A.Syntax.span.start.line;
      assert_equal ~msg:(label ^ " check column") ~printer:string_of_int
        expect.column error.A.Syntax.span.start.column

let assert_surface_refusal ~label expect source =
  let out = A.Surface.parse_and_compile source in
  assert_bool (label ^ ": no artifacts") (out.artifacts = None);
  let errors =
    List.filter
      (fun d -> d.Diagnostic.severity = Diagnostic.Error)
      out.diagnostics
  in
  assert_equal ~msg:(label ^ ": exactly one error") ~printer:string_of_int 1
    (List.length errors);
  let text = Diagnostic.to_string (List.hd errors) in
  assert_bool (label ^ ": carries " ^ expect.code) (contains ~sub:expect.code text);
  assert_bool
    (label ^ ": located")
    (contains ~sub:(Printf.sprintf "<input>:%d:%d:" expect.line expect.column) text)

let assert_reject_all_routes ~label expect source =
  assert_parser_reject ~label expect source;
  assert_check_reject ~label expect source;
  assert_surface_refusal ~label expect source

let assert_parses ~label source =
  match A.Syntax_parser.parse ~filename:(label ^ ".abas") source with
  | Ok _ -> ()
  | Error error ->
      assert_failure
        (label ^ ": expected parse OK, got " ^ A.Syntax.error_to_string error)

let assert_checks ~label source =
  match A.Basic_check.check_source ~filename:(label ^ ".abas") source with
  | Ok _ -> ()
  | Error error ->
      assert_failure
        (label ^ ": expected check OK, got " ^ A.Syntax.error_to_string error)

let run_cli_check ~label source =
  let path = Filename.temp_file "w0_abas_" ".abas" in
  let oc = open_out_bin path in
  output_string oc source;
  close_out oc;
  let err_path = Filename.temp_file "w0_abas_err_" ".txt" in
  let out_path = Filename.temp_file "w0_abas_out_" ".txt" in
  let status =
    Sys.command
      (Printf.sprintf "%s check %s >%s 2>%s" (Filename.quote adabasic_exe)
         (Filename.quote path) (Filename.quote out_path)
         (Filename.quote err_path))
  in
  let read p =
    let ic = open_in_bin p in
    Fun.protect
      ~finally:(fun () -> close_in_noerr ic)
      (fun () -> really_input_string ic (in_channel_length ic))
  in
  let stdout, stderr = (read out_path, read err_path) in
  List.iter (fun p -> try Sys.remove p with _ -> ()) [ path; out_path; err_path ];
  ignore label;
  (status, stdout, stderr)

let assert_cli_refusal ~label expect source =
  skip_if (not (Sys.file_exists adabasic_exe)) "adabasic_main.exe not built";
  let status, stdout, stderr = run_cli_check ~label source in
  assert_bool (label ^ ": nonzero exit") (status <> 0);
  assert_bool (label ^ ": pure stdout") (String.trim stdout = "");
  assert_equal ~msg:(label ^ ": single code") ~printer:string_of_int 1
    (count_sub ~sub:("error: [" ^ expect.code ^ "]") stderr);
  assert_bool
    (label ^ ": located line:column")
    (contains ~sub:(Printf.sprintf ":%d:%d:" expect.line expect.column) stderr)

(* ------------------------------------------------------------------ *)
(* Negatives: LINQ / SQL drift refuses located                        *)
(* ------------------------------------------------------------------ *)

let test_from _ =
  assert_reject_all_routes ~label:"from" { code = "ABAS-E2308"; line = 4; column = 1 }
    (wrap_validator "FROM o IN Ctx.Outputs")

let test_from_lowercase _ =
  assert_reject_all_routes ~label:"from-lower"
    { code = "ABAS-E2308"; line = 4; column = 1 }
    (wrap_validator "from o in Ctx.Outputs")

let test_where _ =
  assert_reject_all_routes ~label:"where" { code = "ABAS-E2308"; line = 4; column = 1 }
    (wrap_validator "WHERE x > 1")

let test_join _ =
  assert_reject_all_routes ~label:"join" { code = "ABAS-E2308"; line = 4; column = 1 }
    (wrap_validator "JOIN a b")

let test_select_bare _ =
  assert_reject_all_routes ~label:"select-bare"
    { code = "ABAS-E2101"; line = 4; column = 1 }
    (wrap_validator "SELECT Foo")

let test_linq_let_expression _ =
  assert_reject_all_routes ~label:"linq-let"
    { code = "ABAS-E2101"; line = 5; column = 19 }
    (String.concat "\n"
       [
         "CONTRACT W0";
         "TARGET Cardano.PlutusV3";
         "VALIDATOR Check";
         "SPENDING CONTEXT Ctx";
         "LET Total = (FROM o IN Ctx.Outputs SELECT o.Lovelace).Sum()";
         "REQUIRE Total >= 40";
         "ACCEPT";
         "END VALIDATOR";
         "END CONTRACT";
         "";
       ])

let test_goto _ =
  assert_reject_all_routes ~label:"goto" { code = "ABAS-E2302"; line = 4; column = 1 }
    (wrap_validator "GOTO 10")

let test_gosub _ =
  assert_reject_all_routes ~label:"gosub" { code = "ABAS-E2302"; line = 4; column = 1 }
    (wrap_validator "GOSUB 100")

let test_cli_from _ =
  assert_cli_refusal ~label:"cli-from" { code = "ABAS-E2308"; line = 4; column = 1 }
    (wrap_validator "FROM o IN Ctx.Outputs")

let test_cli_select_bare _ =
  assert_cli_refusal ~label:"cli-select-bare"
    { code = "ABAS-E2101"; line = 4; column = 1 }
    (wrap_validator "SELECT Foo")

(* ------------------------------------------------------------------ *)
(* Positives: Structured BASIC stays green                             *)
(* ------------------------------------------------------------------ *)

let r1_src = wrap_validator "ACCEPT"

let select_case_src =
  String.concat "\n"
    [
      "CONTRACT W0";
      "TARGET Cardano.PlutusV3";
      "VALIDATOR Check SPENDING";
      "SELECT CASE Flag";
      "CASE TRUE";
      "ACCEPT";
      "CASE ELSE";
      "REJECT \"no\"";
      "END SELECT";
      "END VALIDATOR";
      "END CONTRACT";
      "";
    ]

let structured_src =
  String.concat "\n"
    [
      "CONTRACT W0";
      "TARGET Cardano.PlutusV3";
      "TYPE Values AS LIST OF Integer MAX 8";
      "VALIDATOR Check SPENDING";
      "PARAMETER Items AS Values";
      "IF TRUE THEN";
      "FOR EACH Item IN Items";
      "REQUIRE Item > 0";
      "NEXT Item";
      "ACCEPT";
      "ELSE";
      "REJECT \"no\"";
      "END IF";
      "END VALIDATOR";
      "END CONTRACT";
      "";
    ]

let test_positive_r1 _ = assert_checks ~label:"r1" r1_src
let test_positive_select_case _ = assert_parses ~label:"select-case" select_case_src
let test_positive_structured _ = assert_parses ~label:"structured" structured_src

let test_cli_positive_r1 _ =
  skip_if (not (Sys.file_exists adabasic_exe)) "adabasic_main.exe not built";
  let status, _, _ = run_cli_check ~label:"cli-r1" r1_src in
  assert_equal ~msg:"cli r1 exit 0" ~printer:string_of_int 0 status

let suite =
  "w0_adabasic_guardrails"
  >::: [
         "from" >:: test_from;
         "from_lowercase" >:: test_from_lowercase;
         "where" >:: test_where;
         "join" >:: test_join;
         "select_bare" >:: test_select_bare;
         "linq_let_expression" >:: test_linq_let_expression;
         "goto" >:: test_goto;
         "gosub" >:: test_gosub;
         "cli_from" >:: test_cli_from;
         "cli_select_bare" >:: test_cli_select_bare;
         "positive_r1" >:: test_positive_r1;
         "positive_select_case" >:: test_positive_select_case;
         "positive_structured" >:: test_positive_structured;
         "cli_positive_r1" >:: test_cli_positive_r1;
       ]

let () = run_test_tt_main suite
