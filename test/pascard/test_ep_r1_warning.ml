(* PasCard always-accept warning PASC-W001 (lane 88 r24, ADDENDUM 13(6);
   lane 88 r28 N2 extends it to degenerate R2).

   An R1 script (no params, single accept, no context reads) compiles to
   [(lam ctx (con unit ()))]. Every such compile and check carries one
   located warning [PASC-W001] ("this script accepts every transaction
   (no purpose declared)") on stderr, exit 0, with the artifact
   byte-identical. The degenerate R2 form ([params ctx] + [accept] with
   no cast) also accepts every ledger transaction, so it carries PASC-W001
   too (controller ruling, lane 88 r28 N2; artifact unchanged). Purposeful
   (cast) scripts and R2 scripts with a non-trivial body carry no warning. *)

open OUnit2

module Diag = Cabol_backend.Diagnostic
module Compile = Cabol_backend.Compile

let r1_canon =
  "program AlwaysAccept; plutus v3; begin accept end."

let r1_multiline =
  "(* an always-accept validator *)\nprogram MultiLine;\nplutus v3;\nbegin\n  accept\nend.\n"

let r1_upper = "PROGRAM UpperAccept; PLUTUS V3; BEGIN ACCEPT END."

let r1_comments =
  "program Commented; (* c1 *) plutus v3; begin (* c2 *) accept (* c3 *) end."

let r1_semi = "program SemiAccept; plutus v3; begin accept; end."

let r1_switches =
  "{$PURPOSECHECKS OFF} program SwitchedAccept; plutus v3; begin accept end."

let r1_expected_shape = "(program1.1.0(lam_ctx_0(conunit())))"

let r2_params_accept =
  {|program P; uses PlutusV3; plutus v3; params ctx: PlutusV3.ScriptContext; begin accept end.|}

let purposeful_cast_accept =
  {|program P; uses PlutusV3; plutus v3; params ctx: PlutusV3.ScriptContext; var SpendScript: PlutusV3.SpendingScript; begin SpendScript := ctx.ScriptInfo as PlutusV3.SpendingScript; accept end.|}

let reject_alone = "program NeverAccept; plutus v3; begin reject end."

let norm s =
  String.concat ""
    (String.split_on_char ' '
       (String.concat "" (String.split_on_char '\n' (String.trim s))))

let errors_of diags =
  List.filter (fun (d : Diag.t) -> d.Diag.severity = Diag.Error) diags

let r1_warnings diags =
  List.filter
    (fun (d : Diag.t) -> String.equal d.Diag.code "PASC-W001")
    diags

let compile_or_fail ~label src =
  let out = Cabol_pascard.Pascard.compile_source src in
  (match out.Compile.artifacts with
  | Some _ -> ()
  | None ->
      assert_failure
        (label ^ " did not compile: "
        ^ String.concat "; "
            (List.map Diag.to_string out.Compile.diagnostics)));
  out

let check_warns ~label ~line ~col src =
  let diags = Cabol_pascard.Pascard.check_source src in
  assert_equal ~msg:(label ^ ": check has no errors")
    [] (errors_of diags);
  let warns = r1_warnings diags in
  assert_equal ~msg:(label ^ ": exactly one PASC-W001") 1
    (List.length warns);
  let w = List.hd warns in
  assert_equal ~msg:(label ^ ": warning message")
    "this script accepts every transaction (no purpose declared)"
    w.Diag.message;
  (match w.Diag.primary with
  | None -> assert_failure (label ^ ": warning has no location")
  | Some loc ->
      assert_equal ~msg:(label ^ ": warning line") line loc.Diag.line_start;
      assert_equal ~msg:(label ^ ": warning col") col loc.Diag.col_start)

let test_r1_canon_compile_warns _ =
  let out = compile_or_fail ~label:"canon" r1_canon in
  assert_equal ~msg:"canon compile: no errors" []
    (errors_of out.Compile.diagnostics);
  let warns = r1_warnings out.Compile.diagnostics in
  assert_equal ~msg:"canon compile: exactly one PASC-W001" 1
    (List.length warns);
  let w = List.hd warns in
  assert_equal ~msg:"canon compile: warning message"
    "this script accepts every transaction (no purpose declared)"
    w.Diag.message;
  (match w.Diag.primary with
  | None -> assert_failure "canon compile: warning has no location"
  | Some loc ->
      assert_equal ~msg:"canon compile: warning line" 1 loc.Diag.line_start;
      assert_equal ~msg:"canon compile: warning col (program name)" 9
        loc.Diag.col_start;
      assert_equal ~msg:"canon compile: exact stderr line"
        "file:1:9: warning: [PASC-W001] this script accepts every transaction \
         (no purpose declared)"
        (Diag.to_string
           { w with
             Diag.primary =
               Some { loc with Diag.filename = "file" };
           }));
  let arts =
    match out.Compile.artifacts with
    | Some a -> a
    | None -> assert_failure "unreachable"
  in
  assert_equal ~msg:"canon artifact is the accept-everything lambda"
    r1_expected_shape
    (norm arts.Cabol_backend.Backend_artifacts.uplc_text)

let test_r1_canon_check_warns _ =
  check_warns ~label:"canon check" ~line:1 ~col:9 r1_canon

let test_r1_multiline_check_warns _ =
  check_warns ~label:"multiline check" ~line:2 ~col:9 r1_multiline

let test_r1_shape_variants_warn _ =
  List.iter
    (fun (label, src) ->
      let out = compile_or_fail ~label src in
      assert_equal ~msg:(label ^ ": no errors") []
        (errors_of out.Compile.diagnostics);
      assert_equal ~msg:(label ^ ": exactly one PASC-W001") 1
        (List.length (r1_warnings out.Compile.diagnostics));
      let arts =
        match out.Compile.artifacts with
        | Some a -> a
        | None -> assert_failure "unreachable"
      in
      assert_equal ~msg:(label ^ ": artifact is the accept-everything lambda")
        r1_expected_shape
        (norm arts.Cabol_backend.Backend_artifacts.uplc_text);
      let diags = Cabol_pascard.Pascard.check_source src in
      assert_equal ~msg:(label ^ ": check carries PASC-W001") 1
        (List.length (r1_warnings diags)))
    [ ("upper", r1_upper); ("comments", r1_comments); ("semi", r1_semi);
      ("switches", r1_switches) ]

let test_r1_warns_at_o1 _ =
  let out =
    Cabol_pascard.Pascard.compile_source_with
      ~requested_optimization:Cabol_common.Optimization_level.O1 r1_canon
  in
  (match out.Compile.artifacts with
  | Some _ -> ()
  | None -> assert_failure "o1 R1 did not compile");
  assert_equal ~msg:"o1 R1: no errors" []
    (errors_of out.Compile.diagnostics);
  assert_equal ~msg:"o1 R1: exactly one PASC-W001" 1
    (List.length (r1_warnings out.Compile.diagnostics));
  let arts =
    match out.Compile.artifacts with
    | Some a -> a
    | None -> assert_failure "unreachable"
  in
  assert_equal ~msg:"o1 R1: artifact is the accept-everything lambda"
    r1_expected_shape
    (norm arts.Cabol_backend.Backend_artifacts.uplc_text)

let r2_case_accept =
  {|program P; uses PlutusV3; plutus v3; params ctx: PlutusV3.ScriptContext; begin case ctx.Redeemer of constr 0: accept; end; end.|}

let r2_reject =
  {|program P; uses PlutusV3; plutus v3; params ctx: PlutusV3.ScriptContext; begin reject end.|}

(* Lane 88 r28 N2 (controller ruling): the degenerate R2 form [params ctx]
   + [accept] with no cast accepts every ledger transaction, so it carries
   one located PASC-W001 on compile and check, exit 0, artifact unchanged. *)
let test_r2_params_accept_warns _ =
  let out = compile_or_fail ~label:"r2 params+accept" r2_params_accept in
  assert_equal ~msg:"r2: no errors" [] (errors_of out.Compile.diagnostics);
  let warns = r1_warnings out.Compile.diagnostics in
  assert_equal ~msg:"r2: exactly one PASC-W001 on compile" 1
    (List.length warns);
  let w = List.hd warns in
  assert_equal ~msg:"r2: warning message"
    "this script accepts every transaction (no purpose declared)"
    w.Diag.message;
  (match w.Diag.primary with
  | None -> assert_failure "r2: warning has no location"
  | Some loc ->
      assert_equal ~msg:"r2: warning line" 1 loc.Diag.line_start;
      assert_equal ~msg:"r2: warning col (program name)" 9
        loc.Diag.col_start);
  check_warns ~label:"r2 check" ~line:1 ~col:9 r2_params_accept

(* R2 programs that do not accept unconditionally carry no warning:
   redeemer dispatch (non-trivial policy) and bare reject (rejects every
   transaction). Controller ruling, lane 88 r28 N2. *)
let test_r2_nontrivial_body_no_warning _ =
  List.iter
    (fun (label, src) ->
      let out = compile_or_fail ~label src in
      assert_equal ~msg:(label ^ ": no errors") []
        (errors_of out.Compile.diagnostics);
      assert_equal ~msg:(label ^ ": no PASC-W001 on compile") []
        (r1_warnings out.Compile.diagnostics);
      let diags = Cabol_pascard.Pascard.check_source src in
      assert_equal ~msg:(label ^ ": no errors on check") []
        (errors_of diags);
      assert_equal ~msg:(label ^ ": no PASC-W001 on check") []
        (r1_warnings diags))
    [ ("r2 case dispatch", r2_case_accept); ("r2 reject", r2_reject) ]

let test_purposeful_cast_accept_no_warning _ =
  let out =
    compile_or_fail ~label:"purposeful cast+accept" purposeful_cast_accept
  in
  assert_equal ~msg:"purposeful: no errors" []
    (errors_of out.Compile.diagnostics);
  assert_equal ~msg:"purposeful: no PASC-W001 on compile" []
    (r1_warnings out.Compile.diagnostics);
  let diags = Cabol_pascard.Pascard.check_source purposeful_cast_accept in
  assert_equal ~msg:"purposeful: no errors on check" [] (errors_of diags);
  assert_equal ~msg:"purposeful: no PASC-W001 on check" []
    (r1_warnings diags)

let test_reject_alone_no_warning _ =
  let diags = Cabol_pascard.Pascard.check_source reject_alone in
  assert_bool "reject-alone is an error, not R1"
    (errors_of diags <> []);
  assert_equal ~msg:"reject-alone: no PASC-W001" [] (r1_warnings diags)

let suite =
  "ep r1 always-accept warning"
  >::: [ "r1 canon compile warns" >:: test_r1_canon_compile_warns;
         "r1 canon check warns" >:: test_r1_canon_check_warns;
         "r1 multiline check warns" >:: test_r1_multiline_check_warns;
         "r1 shape variants warn" >:: test_r1_shape_variants_warn;
         "r1 warns at O1" >:: test_r1_warns_at_o1;
         "r2 params accept warns" >:: test_r2_params_accept_warns;
         "r2 nontrivial bodies have no warning"
         >:: test_r2_nontrivial_body_no_warning;
         "purposeful cast accept has no warning"
         >:: test_purposeful_cast_accept_no_warning;
         "reject alone has no warning" >:: test_reject_alone_no_warning;
       ]

let () = run_test_tt_main suite
