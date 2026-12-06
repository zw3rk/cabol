(** Wave 0 — PasCard paradigm-guardrail regression tests.

    Pins every row of the PasCard column of the guardrail matrix
    (OPEN-WORLD-GOLDEN-SPEC.md §3) on the product route
    ([Pascard.compile_source] plus the real [pascard check] CLI):

    - hard-refused C drift: [==], [!=], [&&], [||], [}], an unterminated
      [{] comment opener, and hyphenated [require-tx-*] line directives —
      each with its located code ([PASC-EP-E001]/[PASC-EP-E002]);
    - positive authentic Wirthian Pascal: the R1 always-accept shape,
      a [type]/record + [:=] program, a [function] routine, a
      [case ... of] redeemer dispatch, and a balanced [{...}] comment
      (Pascal comments stay valid — only C-style brace *blocks* refuse,
      and they refuse because [{] opens a comment or [}] is unexpected).

    Sibling suites: test_ox_e11_nongoal_negatives.ml (non-goal
    exclusions), test_ox_w0_guardrails siblings in
    test/adabasic, test/cardalog, test/karda. *)

open OUnit2

module Pascard = Cabol_pascard.Pascard
module Diag = Cabol_backend.Diagnostic

let contains ~sub s =
  let n = String.length s and m = String.length sub in
  let rec scan i = i + m <= n && (String.sub s i m = sub || scan (i + 1)) in
  m = 0 || scan 0

let project_root =
  let rec loop dir =
    if Sys.file_exists (Filename.concat dir "dune-project") then dir
    else
      let parent = Filename.dirname dir in
      if parent = dir then Sys.getcwd () else loop parent
  in
  loop (Filename.dirname Sys.executable_name)

let pascard_exe =
  Filename.concat project_root "_build/default/src/pascard/pascard_main.exe"

(** Locked-shape wrapper: the drift token sits alone on line 10. *)
let wrap body =
  String.concat "\n"
    [
      "program W0Guard;";
      "uses PlutusV3;";
      "plutus v3;";
      "params ctx: PlutusV3.ScriptContext;";
      "var";
      "  SpendScript: PlutusV3.SpendingScript;";
      "begin";
      "  SpendScript :=";
      "    ctx.ScriptInfo as PlutusV3.SpendingScript;";
      "  " ^ body;
      "  accept";
      "end.";
      "";
    ]

let errors_of out =
  List.filter
    (fun d -> d.Diag.severity = Diag.Error)
    out.Cabol_backend.Compile.diagnostics

let assert_library_refusal ~label ~code ~line ~column body =
  let out = Pascard.compile_source (wrap body) in
  assert_bool (label ^ ": no artifacts") (out.Cabol_backend.Compile.artifacts = None);
  let errors = errors_of out in
  assert_equal ~msg:(label ^ ": exactly one error") ~printer:string_of_int 1
    (List.length errors);
  let text = Diag.to_string (List.hd errors) in
  assert_bool (label ^ ": carries " ^ code ^ " in: " ^ text)
    (contains ~sub:code text);
  assert_bool
    (label ^ ": located <input>:" ^ string_of_int line ^ ":"
     ^ string_of_int column ^ ": in: " ^ text)
    (contains ~sub:(Printf.sprintf "<input>:%d:%d:" line column) text)

let assert_library_accept ~label src =
  let out = Pascard.compile_source src in
  assert_bool (label ^ ": artifacts") (out.Cabol_backend.Compile.artifacts <> None);
  assert_bool (label ^ ": no errors")
    (not (Diag.has_error out.Cabol_backend.Compile.diagnostics))

let run_cli_check ~label:_ src =
  let path = Filename.temp_file "w0_pascard_" ".pascard" in
  let oc = open_out_bin path in
  output_string oc src;
  close_out oc;
  let err_path = Filename.temp_file "w0_pascard_err_" ".txt" in
  let status =
    Sys.command
      (Printf.sprintf "%s check %s 2>%s" (Filename.quote pascard_exe)
         (Filename.quote path) (Filename.quote err_path))
  in
  let ic = open_in_bin err_path in
  let stderr =
    Fun.protect
      ~finally:(fun () -> close_in_noerr ic)
      (fun () -> really_input_string ic (in_channel_length ic))
  in
  (try Sys.remove path with _ -> ());
  (try Sys.remove err_path with _ -> ());
  (status, stderr)

let assert_cli_refusal ~label ~code ~line ~column body =
  skip_if
    (not (Sys.file_exists pascard_exe))
    "pascard_main.exe not built";
  let status, stderr = run_cli_check ~label (wrap body) in
  assert_bool (label ^ ": nonzero exit") (status <> 0);
  assert_equal ~msg:(label ^ ": single code occurrence") ~printer:string_of_int
    1
    (let n = String.length stderr and m = String.length code in
     let rec scan i acc =
       if i + m > n then acc
       else if String.sub stderr i m = code then scan (i + 1) (acc + 1)
       else scan (i + 1) acc
     in
     scan 0 0);
  assert_bool (label ^ ": located line:column")
    (contains ~sub:(Printf.sprintf ":%d:%d:" line column) stderr)

(* ------------------------------------------------------------------ *)
(* Negatives: C drift refuses located                                  *)
(* ------------------------------------------------------------------ *)

let test_double_eq _ =
  assert_library_refusal ~label:"double-eq" ~code:"PASC-EP-E002" ~line:10
    ~column:14 "require(1 == 1);"

let test_bang_eq _ =
  assert_library_refusal ~label:"bang-eq" ~code:"PASC-EP-E001" ~line:10
    ~column:13 "require(1 != 1);"

let test_amp_amp _ =
  assert_library_refusal ~label:"amp-amp" ~code:"PASC-EP-E001" ~line:10
    ~column:16 "require(TRUE && FALSE);"

let test_bar_bar _ =
  assert_library_refusal ~label:"bar-bar" ~code:"PASC-EP-E001" ~line:10
    ~column:16 "require(TRUE || FALSE);"

let test_rbrace _ =
  assert_library_refusal ~label:"rbrace" ~code:"PASC-EP-E001" ~line:10
    ~column:13 "require(1 });"

let test_unterminated_brace _ =
  assert_library_refusal ~label:"unterminated-brace" ~code:"PASC-EP-E001"
    ~line:13 ~column:1 "{ unterminated"

let test_require_tx _ =
  assert_library_refusal ~label:"require-tx" ~code:"PASC-EP-E002" ~line:10
    ~column:10 "require-tx-signed-by(SpendScript);"

let test_cli_double_eq _ =
  assert_cli_refusal ~label:"cli-double-eq" ~code:"PASC-EP-E002" ~line:10
    ~column:14 "require(1 == 1);"

let test_cli_require_tx _ =
  assert_cli_refusal ~label:"cli-require-tx" ~code:"PASC-EP-E002" ~line:10
    ~column:10 "require-tx-signed-by(SpendScript);"

(* ------------------------------------------------------------------ *)
(* Positives: authentic Wirthian Pascal stays green                    *)
(* ------------------------------------------------------------------ *)

let r1_src =
  "program AlwaysAccept;\nplutus v3;\nbegin accept end.\n"

let record_src =
  {|program W0Record;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
type
  VestingDatum = record
    beneficiary: PaymentKeyHash;
    deadline: PosixTime;
  end;
var
  SpendScript: PlutusV3.SpendingScript;
  ClaimDatum: VestingDatum;
begin
  SpendScript :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  ClaimDatum :=
    SpendScript.Datum as VestingDatum;
  require(SignedBy(ctx.TxInfo, ClaimDatum.beneficiary));
  require(StartsAtOrAfter(ctx.TxInfo.Validity, ClaimDatum.deadline));
  accept
end.
|}

let function_src =
  {|program W0Func;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
var
  SpendScript: PlutusV3.SpendingScript;
function Timely(v: ValidityRange; d: PosixTime): Boolean;
begin
  Timely := StartsAtOrAfter(v, d);
end;
begin
  SpendScript :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  require(StartsAtOrAfter(ctx.TxInfo.Validity, 1000) and Timely(ctx.TxInfo.Validity, 2000));
  accept
end.
|}

let case_src =
  {|program DispatchAccept;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;

var
  SpendScript: PlutusV3.SpendingScript;

begin
  SpendScript :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;

  case ctx.Redeemer of
    constr 0:
      accept;
    constr 1:
      accept;
  end;
end.|}

let brace_comment_src =
  "program AlwaysAccept;\nplutus v3;\nbegin { a pascal comment } accept end.\n"

let test_positive_r1 _ = assert_library_accept ~label:"r1" r1_src
let test_positive_record _ = assert_library_accept ~label:"record" record_src

let test_positive_function _ =
  assert_library_accept ~label:"function" function_src

let test_positive_case _ = assert_library_accept ~label:"case" case_src

let test_positive_brace_comment _ =
  assert_library_accept ~label:"brace-comment" brace_comment_src

let test_cli_positive_r1 _ =
  skip_if (not (Sys.file_exists pascard_exe)) "pascard_main.exe not built";
  let status, _ = run_cli_check ~label:"cli-r1" r1_src in
  assert_equal ~msg:"cli r1 exit 0" ~printer:string_of_int 0 status

let suite =
  "w0_pascard_guardrails"
  >::: [
         "double_eq" >:: test_double_eq;
         "bang_eq" >:: test_bang_eq;
         "amp_amp" >:: test_amp_amp;
         "bar_bar" >:: test_bar_bar;
         "rbrace" >:: test_rbrace;
         "unterminated_brace" >:: test_unterminated_brace;
         "require_tx" >:: test_require_tx;
         "cli_double_eq" >:: test_cli_double_eq;
         "cli_require_tx" >:: test_cli_require_tx;
         "positive_r1" >:: test_positive_r1;
         "positive_record" >:: test_positive_record;
         "positive_function" >:: test_positive_function;
         "positive_case" >:: test_positive_case;
         "positive_brace_comment" >:: test_positive_brace_comment;
         "cli_positive_r1" >:: test_cli_positive_r1;
       ]

let () = run_test_tt_main suite
