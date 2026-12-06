(** Wave 0 — Karda paradigm-guardrail regression tests.

    Pins every row of the Karda column of the guardrail matrix
    (OPEN-WORLD-GOLDEN-SPEC.md §3) on the locked product route
    ([Surface.compile_auto] plus the real [karda check]/[compile] CLI):

    - hard-refused SQL/`q` English query words: [SELECT], [FROM],
      [WHERE] (with the [xs @ & mask] / [+/ xs * mask] migration hint),
      [BY], [GROUP], [ORDER], [JOIN], [TABLE], [ROW], [SCHEMA], [IN]
      (with the lowercase-[in] hint) — exact-uppercase spellings refuse
      with located [KARD-E1008]. Lowercase [in] (membership) and [where]
      (extension-F masked selection) stay valid K and are pinned as
      positives alongside a compiling masked-fold program;
    - [TABLE]/[ROW]/[SCHEMA] also keep their statement-leading
      [KARD-E1008] migration refusal (owned by [Migration]).

    Scoping note (Wave 0): the golden [@]/[?] idioms do not lex on the
    locked surface yet; their lowering is Wave 2d work. Lowercase [in]
    and [where] are load-bearing shipped surface (examples + extension-F
    tests) and are NOT refused — only the SQL-style uppercase spellings
    are drift.

    Sibling suites: test_karda_locked_route.ml (locked-route fences),
    test_karda_migration.ml (tabular [KARD-E1008]), test_w0_guardrails
    siblings in test/pascard, test/adabasic, test/cardalog. *)

open OUnit2

module Surface = Cabol_karda.Surface
module Diagnostic = Cabol_backend.Diagnostic
module Compile = Cabol_backend.Compile

let contains_sub ~sub text =
  let n = String.length text and m = String.length sub in
  let rec find idx =
    idx + m <= n
    && (String.sub text idx m = sub || find (idx + 1))
  in
  m = 0 || find 0

let project_root =
  let rec loop directory =
    if Sys.file_exists (Filename.concat directory "dune-project") then directory
    else
      let parent = Filename.dirname directory in
      if parent = directory then Sys.getcwd () else loop parent
  in
  loop (Filename.dirname Sys.executable_name)

let karda_exe =
  Filename.concat project_root "_build/default/src/karda/karda_main.exe"

let compile_auto ~path src =
  try Ok (Surface.compile_auto ~path src) with
  | Invalid_argument message -> Error message

(** Locked module with the probe statement alone on line 3. *)
let wrap_expr expr =
  String.concat "\n"
    [
      "imports:`PlutusV3;";
      "p:{[ctx]";
      "  s: " ^ expr ^ ";";
      "  1b";
      "};";
      "compiledValidator:PlutusV3.anyValidator[p];";
      "PlutusV3.exportValidator[`compiledValidator;compiledValidator];";
    ]

let assert_sql_refusal ~label ~word ~line ~column ?hint () =
  let src = wrap_expr (word ^ " ctx`tx") in
  match compile_auto ~path:(label ^ ".karda") src with
  | Ok _ -> assert_failure (label ^ ": expected refusal, compiled cleanly")
  | Error message ->
      assert_bool (label ^ ": expected KARD-E1008 in: " ^ message)
        (contains_sub ~sub:"KARD-E1008" message);
      assert_bool
        (label ^ ": expected located span in: " ^ message)
        (contains_sub
           ~sub:(Printf.sprintf "line %d, column %d" line column)
           message);
      assert_bool
        (label ^ ": names `" ^ word ^ "` in: " ^ message)
        (contains_sub ~sub:("`" ^ word ^ "`") message);
      (match hint with
      | None -> ()
      | Some needle ->
          assert_bool (label ^ ": migration hint in: " ^ message)
            (contains_sub ~sub:needle message))

let assert_compiles ~label src =
  match compile_auto ~path:(label ^ ".karda") src with
  | Error message ->
      assert_failure (label ^ ": expected compile, got refusal: " ^ message)
  | Ok (outcome : Compile.compile_outcome) ->
      assert_bool (label ^ ": artifacts") (outcome.artifacts <> None);
      assert_bool (label ^ ": no Error diagnostics")
        (not (Diagnostic.has_error outcome.diagnostics))

let run_cli args src =
  let path = Filename.temp_file "w0_karda_" ".karda" in
  let oc = open_out_bin path in
  output_string oc src;
  close_out oc;
  let err_path = Filename.temp_file "w0_karda_err_" ".txt" in
  let out_path = Filename.temp_file "w0_karda_out_" ".txt" in
  let out_fd =
    Unix.openfile out_path [ Unix.O_WRONLY; Unix.O_CREAT; Unix.O_TRUNC ] 0o600
  in
  let err_fd =
    Unix.openfile err_path [ Unix.O_WRONLY; Unix.O_CREAT; Unix.O_TRUNC ] 0o600
  in
  let argv = Array.of_list ([ karda_exe ] @ args @ [ path ]) in
  let pid = Unix.create_process karda_exe argv Unix.stdin out_fd err_fd in
  (try Unix.close out_fd with Unix.Unix_error _ -> ());
  (try Unix.close err_fd with Unix.Unix_error _ -> ());
  let _, status = Unix.waitpid [] pid in
  let read p =
    let ic = open_in_bin p in
    Fun.protect
      ~finally:(fun () -> close_in_noerr ic)
      (fun () -> really_input_string ic (in_channel_length ic))
  in
  let stdout, stderr = (read out_path, read err_path) in
  List.iter (fun p -> try Sys.remove p with _ -> ()) [ path; out_path; err_path ];
  let code =
    match status with
    | Unix.WEXITED c -> c
    | Unix.WSIGNALED s | Unix.WSTOPPED s -> 128 + s
  in
  (code, stdout, stderr)

(* ------------------------------------------------------------------ *)
(* Negatives: SQL drift refuses located with KARD-E1008                *)
(* ------------------------------------------------------------------ *)

let test_select _ =
  assert_sql_refusal ~label:"select" ~word:"SELECT" ~line:3 ~column:6 ()

let test_from _ =
  assert_sql_refusal ~label:"from" ~word:"FROM" ~line:3 ~column:6 ()

let test_where _ =
  assert_sql_refusal ~label:"where" ~word:"WHERE" ~line:3 ~column:6
    ~hint:"xs @ & mask" ()

let test_by _ = assert_sql_refusal ~label:"by" ~word:"BY" ~line:3 ~column:6 ()
let test_group _ =
  assert_sql_refusal ~label:"group" ~word:"GROUP" ~line:3 ~column:6 ()

let test_order _ =
  assert_sql_refusal ~label:"order" ~word:"ORDER" ~line:3 ~column:6 ()

let test_join _ =
  assert_sql_refusal ~label:"join" ~word:"JOIN" ~line:3 ~column:6 ()

let test_table _ =
  assert_sql_refusal ~label:"table" ~word:"TABLE" ~line:3 ~column:6 ()

let test_row _ = assert_sql_refusal ~label:"row" ~word:"ROW" ~line:3 ~column:6 ()

let test_schema _ =
  assert_sql_refusal ~label:"schema" ~word:"SCHEMA" ~line:3 ~column:6 ()

let test_in _ =
  assert_sql_refusal ~label:"in" ~word:"IN" ~line:3 ~column:6
    ~hint:"lowercase `x in list`" ()

let test_where_hint_sum _ =
  let src = wrap_expr "ctx`tx WHERE foo" in
  match compile_auto ~path:"where-hint.karda" src with
  | Ok _ -> assert_failure "where-hint: expected refusal, compiled cleanly"
  | Error message ->
      assert_bool "where-hint: KARD-E1008" (contains_sub ~sub:"KARD-E1008" message);
      assert_bool "where-hint: sum hint"
        (contains_sub ~sub:"+/ xs * mask" message)

let test_cli_select _ =
  skip_if (not (Sys.file_exists karda_exe)) "karda_main.exe not built";
  let code, _, stderr = run_cli [ "check" ] (wrap_expr "SELECT ctx`tx") in
  assert_bool "cli select: nonzero exit" (code <> 0);
  assert_bool "cli select: KARD-E1008" (contains_sub ~sub:"KARD-E1008" stderr);
  assert_bool "cli select: located"
    (contains_sub ~sub:"line 3, column 6" stderr)

let test_cli_where _ =
  skip_if (not (Sys.file_exists karda_exe)) "karda_main.exe not built";
  let code, _, stderr = run_cli [ "check" ] (wrap_expr "ctx`tx WHERE foo") in
  assert_bool "cli where: nonzero exit" (code <> 0);
  assert_bool "cli where: KARD-E1008" (contains_sub ~sub:"KARD-E1008" stderr);
  assert_bool "cli where: migration hint"
    (contains_sub ~sub:"xs @ & mask" stderr)

(* ------------------------------------------------------------------ *)
(* Positives: K vector algebra stays green                             *)
(* ------------------------------------------------------------------ *)

(** Extension-F masked selection over SoA ledger columns. *)
let where_src =
  String.concat "\n"
    [
      "imports:`PlutusV3;";
      "p:{[ctx]";
      "  m: Minting $ ctx`scriptInfo;";
      "  under_current: ctx`tx[`mint;`policy] = m`currencySymbol;";
      "  selected_qty: ctx`tx[`mint;`quantity] where under_current;";
      "  current_quantity: +/ selected_qty;";
      "  current_ok: current_quantity = 1;";
      "  require[\"w0 where\"; current_ok];";
      "  1b";
      " };";
      "compiledValidator:PlutusV3.anyValidator[p];";
      "PlutusV3.exportValidator[`compiledValidator;compiledValidator];";
    ]

(** Lowercase [in] membership (shipped surface; golden [?] is Wave 2d). *)
let in_src =
  String.concat "\n"
    [
      "imports:`PlutusV3;";
      "signedLogic:{[ctx]";
      "  s: Spending $ ctx`scriptInfo;";
      "  require[\"w0 in\"; 0x070aaad364e0aa33e3fd51816ccb04f9162489064a9e378ea5afcbf3 in ctx[`tx;`signatories]];";
      "  1b";
      "};";
      "compiledValidator:PlutusV3.anyValidator[signedLogic];";
      "PlutusV3.exportValidator[`compiledValidator;compiledValidator];";
    ]

let test_positive_where _ = assert_compiles ~label:"where" where_src
let test_positive_in _ = assert_compiles ~label:"in" in_src

let test_cli_positive_in _ =
  skip_if (not (Sys.file_exists karda_exe)) "karda_main.exe not built";
  let code, _, _ = run_cli [ "check" ] in_src in
  assert_equal ~msg:"cli in exit 0" ~printer:string_of_int 0 code

let suite =
  "w0_karda_guardrails"
  >::: [
         "select" >:: test_select;
         "from" >:: test_from;
         "where" >:: test_where;
         "by" >:: test_by;
         "group" >:: test_group;
         "order" >:: test_order;
         "join" >:: test_join;
         "table" >:: test_table;
         "row" >:: test_row;
         "schema" >:: test_schema;
         "in" >:: test_in;
         "where_hint_sum" >:: test_where_hint_sum;
         "cli_select" >:: test_cli_select;
         "cli_where" >:: test_cli_where;
         "positive_where" >:: test_positive_where;
         "positive_in" >:: test_positive_in;
         "cli_positive_in" >:: test_cli_positive_in;
       ]

let () = run_test_tt_main suite
