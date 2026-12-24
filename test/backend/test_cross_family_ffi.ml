(** Cross-family authentic-lineage foreign syntax (v0.8.0 Wave 3A
    part 2): CABOL [FOREIGN-LIBRARY], PasCard [external], AdaBasic
    [DECLARE], CardaLog [:- foreign] and Karda ["lib" 2:] declarations
    lower through the shared [Foreign_ffi]/[Ffi_program] substrate to
    direct [uplcrane] programs.

    For every language: a foreign declaration on the default Cardano
    target is refused [FFI-E4001]; with the uplcrane target selected
    (in-source selector or CLI/config target) an authentic [abs(-7)]
    program compiles to UPLC and executes live on the companion
    [uplcrane] binary returning [7]; an unused declaration against an
    imaginary library is reachability-filtered out of the prologue.
    CardaLog impure calls inside [\+]/[sum_all]/[count_all] and Karda
    malformed/variadic/width CIFs are refused at compile time. *)

open OUnit2

module Pascard = Cabol_pascard.Pascard
module Adabasic = Cabol_adabasic.Adabasic
module Cardalog = Cabol_cardalog.Cardalog
module Karda = Cabol_karda.Karda
module FF = Cabol_backend.Foreign_ffi
module BC = Cabol_backend.Backend_config
module D = Cabol_backend.Diagnostic

let contains haystack needle =
  let n = String.length needle in
  let rec find i =
    i + n <= String.length haystack
    && (String.sub haystack i n = needle || find (i + 1))
  in
  find 0

let assert_contains haystack needle =
  assert_bool
    (Printf.sprintf "expected %S in %S" needle haystack)
    (contains haystack needle)

let assert_not_contains haystack needle =
  assert_bool
    (Printf.sprintf "unexpected %S in %S" needle haystack)
    (not (contains haystack needle))

let diags_text ds =
  String.concat "\n" (List.map D.to_string ds)

(* ------------------------------------------------------------------ *)
(* Processes                                                           *)
(* ------------------------------------------------------------------ *)

let uplcrane_default =
  "/Users/angerman/Projects/zw3rk/uplcrane/target/release/uplcrane"

let binary_or_skip env_var fallback () =
  match Sys.getenv_opt env_var with
  | Some p ->
      if Sys.file_exists p then p
      else
        assert_failure
          (Printf.sprintf "%s=%s is set but missing" env_var p)
  | None ->
      if Sys.file_exists fallback then fallback
      else begin
        skip_if true (env_var ^ " binary not found");
        assert_failure "unreachable: skip_if raises"
      end

let uplcrane_bin () = binary_or_skip "UPLCRANE_BIN" uplcrane_default ()

let cabol_bin () =
  let fallback =
    let rel =
      Filename.concat (Filename.dirname Sys.executable_name)
        "../../src/cabol.exe"
    in
    if Filename.is_relative rel then Filename.concat (Sys.getcwd ()) rel
    else rel
  in
  binary_or_skip "CROSS_FFI_CABOL" fallback ()

(* Run [argv], capturing stdout+stderr to a temp file; 60s deadline. *)
let run_capture argv =
  let out_path = Filename.temp_file "cross_ffi_" ".out" in
  let pid = Unix.fork () in
  if pid = 0 then begin
    let fd =
      Unix.openfile out_path [ Unix.O_WRONLY; Unix.O_CREAT; Unix.O_TRUNC ] 0o644
    in
    Unix.dup2 fd Unix.stdout;
    Unix.dup2 fd Unix.stderr;
    (try Unix.execvp (Array.get argv 0) argv
     with Unix.Unix_error _ -> ());
    exit 127
  end;
  let deadline = Unix.gettimeofday () +. 60.0 in
  let rec wait () =
    match Unix.waitpid [ Unix.WNOHANG ] pid with
    | 0, _ ->
        if Unix.gettimeofday () > deadline then begin
          Unix.kill pid Sys.sigkill;
          ignore (Unix.waitpid [] pid);
          assert_failure "subprocess timed out after 60s"
        end;
        Unix.sleepf 0.05;
        wait ()
    | _, status -> status
  in
  let status = wait () in
  let text =
    In_channel.with_open_bin out_path In_channel.input_all
  in
  (status, text)

let write_temp content suffix =
  let path = Filename.temp_file "cross_family_ffi_" suffix in
  Out_channel.with_open_bin path (fun oc -> output_string oc content);
  path

let exit_code_of = function
  | Unix.WEXITED c -> c
  | _ -> -1

let eval_live text =
  let path = write_temp text ".uplc" in
  let status, out =
    run_capture [| uplcrane_bin (); "eval"; path; "--engine"; "fast" |]
  in
  assert_equal ~msg:(Printf.sprintf "uplcrane eval failed: %s" out) 0
    (exit_code_of status);
  match FF.parse_uplcrane_eval_output out with
  | Ok inner -> inner
  | Error e ->
      assert_failure
        (Printf.sprintf "cannot parse uplcrane output %S: %s" out e)

let assert_live_abs7 text =
  assert_contains text "ffiCall";
  let inner = eval_live text in
  assert_contains inner "Integer(7)"

let text_of_outcome out =
  match out.Cabol_backend.Compile.artifacts with
  | Some a -> a.Cabol_backend.Backend_artifacts.uplc_text
  | None ->
      assert_failure
        (Printf.sprintf "expected artifacts, diagnostics: %s"
           (diags_text out.Cabol_backend.Compile.diagnostics))

let result_text = function
  | Ok out -> text_of_outcome out
  | Error ds ->
      assert_failure
        (Printf.sprintf "expected Ok, diagnostics: %s" (diags_text ds))

let result_diags_text = function
  | Ok _ -> assert_failure "expected Error result, got Ok"
  | Error ds -> diags_text ds

(* ------------------------------------------------------------------ *)
(* Sources                                                             *)
(* ------------------------------------------------------------------ *)

let unused_lib = "does_not_exist_lib_xyz"

let pas_source ~target ~unused =
  (if target then "{$TARGET UPLCRANE_V1}\n" else "")
  ^ "program FfiAbs;\n"
  ^ "function CAbs(x: Int32): Int32; external '' name 'abs';\n"
  ^ (if unused then
       Printf.sprintf
         "function CNope(x: Int32): Int32; external '%s' name 'nope_abs';\n"
         unused_lib
     else "")
  ^ "var r: Int32;\nbegin\n  r := CAbs(-7);\nend.\n"

let abas_source ~target ~unused =
  (if target then "OPTION TARGET UPLCRANE_V1\n" else "")
  ^ "DECLARE FUNCTION CAbs LIB \"\" ALIAS \"abs\" (BYVAL x AS LONG) AS LONG\n"
  ^ (if unused then
       Printf.sprintf
         "DECLARE FUNCTION CNope LIB \"%s\" ALIAS \"nope_abs\" (BYVAL x AS LONG) AS LONG\n"
         unused_lib
     else "")
  ^ "DIM r AS LONG\nr = CAbs(-7)\n"

let clog_source ~target ~unused ~main_goal =
  (if target then ":- target(uplcrane_v1).\n" else "")
  ^ ":- foreign(c_abs(+i32,-i32), library(''), symbol('abs')).\n"
  ^ (if unused then
       Printf.sprintf
         ":- foreign(c_nope(+i32,-i32), library('%s'), symbol('nope_abs')).\n"
         unused_lib
     else "")
  ^ "main(X) :- " ^ main_goal ^ ".\n"

let karda_source ~target ~unused ~cif =
  (if target then "--target uplcrane-v1\n" else "")
  ^ Printf.sprintf "CAbs: \"\" 2: (\"abs\"; \"%s\")\n" cif
  ^ (if unused then
       Printf.sprintf "CNope: \"%s\" 2: (\"nope_abs\"; \"i->i\")\n" unused_lib
     else "")
  ^ "CAbs[-7]\n"

let cabol_source ~target ~unused =
  "       IDENTIFICATION DIVISION.\n"
  ^ "       PROGRAM-ID. FFIABS.\n"
  ^ "       ENVIRONMENT DIVISION.\n"
  ^ "       CONFIGURATION SECTION.\n"
  ^ (if target then "       COMPILER-TARGET. UPLCRANE-V1.\n" else "")
  ^ "       DATA DIVISION.\n"
  ^ "       WORKING-STORAGE SECTION.\n"
  ^ "       01 WS-IN PIC S9(9) COMP-5 VALUE -7.\n"
  ^ "       01 WS-OUT PIC S9(9) COMP-5.\n"
  ^ "       FOREIGN-LIBRARY \"\" SYMBOL \"abs\" AS C-ABS USING BY VALUE PIC S9(9) COMP-5 RETURNING PIC S9(9) COMP-5.\n"
  ^ (if unused then
       Printf.sprintf
         "       FOREIGN-LIBRARY \"%s\" SYMBOL \"nope_abs\" AS C-NOPE USING BY VALUE PIC S9(9) COMP-5 RETURNING PIC S9(9) COMP-5.\n"
         unused_lib
     else "")
  ^ "       PROCEDURE DIVISION.\n"
  ^ "       MAIN-PARA.\n"
  ^ "           CALL C-ABS USING WS-IN RETURNING WS-OUT.\n"
  ^ "           DISPLAY WS-OUT.\n"
  ^ "           STOP RUN.\n"

let compile_pas src = Pascard.compile_source ~filename:"ffi.pascard" src
let compile_abas src = Adabasic.compile ~filename:"ffi.abas" src

let compile_clog src =
  Cardalog.compile_source ~filename:"ffi.clog" src

let compile_karda src = Karda.compile_source ~path:"ffi.karda" src

let uplcrane_config =
  {
    (BC.default ()) with
    BC.target = BC.Uplcrane_v1;
    BC.entry_mode = BC.Main_zero;
  }

(* ------------------------------------------------------------------ *)
(* Guardrail: foreign declaration on the Cardano target -> FFI-E4001   *)
(* ------------------------------------------------------------------ *)

let test_guardrail _ =
  let pas = compile_pas (pas_source ~target:false ~unused:false) in
  assert_contains
    (diags_text pas.Cabol_backend.Compile.diagnostics)
    "FFI-E4001";
  assert_equal None pas.Cabol_backend.Compile.artifacts;
  assert_contains
    (result_diags_text
       (compile_abas (abas_source ~target:false ~unused:false)))
    "FFI-E4001";
  assert_contains
    (result_diags_text
       (compile_clog
          (clog_source ~target:false ~unused:false
             ~main_goal:"c_abs(-7, X)")))
    "FFI-E4001";
  assert_contains
    (result_diags_text
       (compile_karda (karda_source ~target:false ~unused:false ~cif:"i->i")))
    "FFI-E4001";
  (* CABOL guardrail goes through the real CLI. *)
  let src_path =
    write_temp (cabol_source ~target:false ~unused:false) ".cabol"
  in
  let out_path = src_path ^ ".uplc" in
  let status, out =
    run_capture [| cabol_bin (); "compile"; src_path; "-o"; out_path |]
  in
  assert_bool "cabol guardrail compile must fail" (exit_code_of status <> 0);
  assert_contains out "FFI-E4001"

(* ------------------------------------------------------------------ *)
(* Live execution per language                                         *)
(* ------------------------------------------------------------------ *)

let test_live_pascard _ =
  let text =
    text_of_outcome (compile_pas (pas_source ~target:true ~unused:false))
  in
  assert_live_abs7 text;
  (* CLI/config target without the in-source selector. *)
  let text2 =
    text_of_outcome
      (Pascard.compile_source ~config:uplcrane_config
         ~filename:"ffi.pascard"
         (pas_source ~target:false ~unused:false))
  in
  assert_live_abs7 text2

let test_live_adabasic _ =
  assert_live_abs7
    (result_text (compile_abas (abas_source ~target:true ~unused:false)))

let test_live_cardalog _ =
  assert_live_abs7
    (result_text
       (compile_clog
          (clog_source ~target:true ~unused:false
             ~main_goal:"c_abs(-7, X)")))

let test_live_karda _ =
  assert_live_abs7
    (result_text
       (compile_karda (karda_source ~target:true ~unused:false ~cif:"i->i")));
  let text2 =
    result_text
      (Karda.compile_source ~config:uplcrane_config ~path:"ffi.karda"
         (karda_source ~target:false ~unused:false ~cif:"i->i"))
  in
  assert_live_abs7 text2

let test_live_cabol _ =
  let src_path =
    write_temp (cabol_source ~target:true ~unused:false) ".cabol"
  in
  let out_path = src_path ^ ".uplc" in
  let status, out =
    run_capture [| cabol_bin (); "compile"; src_path; "-o"; out_path |]
  in
  assert_equal ~msg:(Printf.sprintf "cabol compile failed: %s" out) 0
    (exit_code_of status);
  let text = In_channel.with_open_bin out_path In_channel.input_all in
  assert_live_abs7 text

(* ------------------------------------------------------------------ *)
(* Unused declarations are not hoisted                                 *)
(* ------------------------------------------------------------------ *)

let test_unused_pascard _ =
  let text =
    text_of_outcome (compile_pas (pas_source ~target:true ~unused:true))
  in
  assert_not_contains text unused_lib;
  assert_live_abs7 text

let test_unused_adabasic _ =
  let text =
    result_text (compile_abas (abas_source ~target:true ~unused:true))
  in
  assert_not_contains text unused_lib;
  assert_live_abs7 text

let test_unused_cardalog _ =
  let text =
    result_text
      (compile_clog
         (clog_source ~target:true ~unused:true
            ~main_goal:"c_abs(-7, X)"))
  in
  assert_not_contains text unused_lib;
  assert_live_abs7 text

let test_unused_karda _ =
  let text =
    result_text
      (compile_karda (karda_source ~target:true ~unused:true ~cif:"i->i"))
  in
  assert_not_contains text unused_lib;
  assert_live_abs7 text

let test_unused_cabol _ =
  let src_path =
    write_temp (cabol_source ~target:true ~unused:true) ".cabol"
  in
  let out_path = src_path ^ ".uplc" in
  let status, out =
    run_capture [| cabol_bin (); "compile"; src_path; "-o"; out_path |]
  in
  assert_equal ~msg:(Printf.sprintf "cabol compile failed: %s" out) 0
    (exit_code_of status);
  let text = In_channel.with_open_bin out_path In_channel.input_all in
  assert_not_contains text unused_lib;
  assert_live_abs7 text

(* ------------------------------------------------------------------ *)
(* CardaLog static bans                                                *)
(* ------------------------------------------------------------------ *)

let test_clog_bans _ =
  let neg =
    clog_source ~target:true ~unused:false
      ~main_goal:"\\+ c_abs(-7, X)"
  in
  let text = result_diags_text (compile_clog neg) in
  assert_contains text "FFI-E4008";
  assert_contains text "negation";
  assert_contains text "c_abs";
  let sum =
    clog_source ~target:true ~unused:false
      ~main_goal:"sum_all(V, (c_abs(-7, V)), X)"
  in
  let text = result_diags_text (compile_clog sum) in
  assert_contains text "FFI-E4008";
  assert_contains text "sum_all";
  let count =
    clog_source ~target:true ~unused:false
      ~main_goal:"count_all(V, c_abs(-7, V), X)"
  in
  let text = result_diags_text (compile_clog count) in
  assert_contains text "FFI-E4008";
  assert_contains text "count_all"

(* ------------------------------------------------------------------ *)
(* Karda compile-time CIF validation                                   *)
(* ------------------------------------------------------------------ *)

let test_karda_cif _ =
  let malformed =
    karda_source ~target:true ~unused:false ~cif:"i->"
  in
  assert_contains
    (result_diags_text (compile_karda malformed))
    "FFI-E4002";
  let variadic =
    karda_source ~target:true ~unused:false ~cif:"i|i->i"
  in
  assert_contains
    (result_diags_text (compile_karda variadic))
    "FFI-E4005";
  let width = karda_source ~target:true ~unused:false ~cif:"c->c" in
  assert_contains
    (result_diags_text (compile_karda width))
    "FFI-E4007";
  (* The same CIFs are accepted on the ext target. *)
  let ext_config =
    {
      (BC.default ()) with
      BC.target = BC.Uplcrane_v1_ext;
      BC.entry_mode = BC.Main_zero;
    }
  in
  ignore
    (result_text
       (Karda.compile_source ~config:ext_config ~path:"ffi.karda"
          (karda_source ~target:false ~unused:false ~cif:"c->c")));
  ignore
    (result_text
       (Karda.compile_source ~config:ext_config ~path:"ffi.karda"
          "CAbs: \"\" 2: (\"abs\"; \"i|i->i\")\nCAbs[-7; 0]\n"))

(* Wave-5A 5a/5b/5c: foreign-main head-unify, unbound is/2 operand,
   and bound-variable overwrite all refuse with CLOG-EFFI1. *)
let test_clog_foreign_main_guards _ =
  let src main =
    ":- target(uplcrane_v1).\n"
    ^ ":- foreign(c_abs(+i32,-i32), library(''), symbol('abs')).\n"
    ^ main ^ "\n"
  in
  let refuses _label main =
    assert_contains
      (result_diags_text (compile_clog (src main)))
      "CLOG-EFFI1"
  in
  refuses "5a multi-arg head" "main(X, Y) :- c_abs(-7, X).";
  refuses "5a compound head" "main(f(X)) :- c_abs(-7, X).";
  refuses "5b unbound is operand" "main(X) :- c_abs(-7, Y), X is Y + Z.";
  refuses "5c = overwrite" "main(X) :- X = 1, X = 2.";
  (* +/reg: bound arithmetic and equal re-unification still compile. *)
  ignore
    (result_text
       (compile_clog (src "main(X) :- c_abs(-7, Y), X is Y + 1.")));
  ignore
    (result_text (compile_clog (src "main(X) :- X = 1, X = 1.")))

let suite =
  "cross-family-ffi" >::: [
    "guardrail-FFI-E4001" >:: test_guardrail;
    "live-pascard" >:: test_live_pascard;
    "live-adabasic" >:: test_live_adabasic;
    "live-cardalog" >:: test_live_cardalog;
    "live-karda" >:: test_live_karda;
    "live-cabol" >:: test_live_cabol;
    "unused-pascard" >:: test_unused_pascard;
    "unused-adabasic" >:: test_unused_adabasic;
    "unused-cardalog" >:: test_unused_cardalog;
    "unused-karda" >:: test_unused_karda;
    "unused-cabol" >:: test_unused_cabol;
    "cardalog-bans" >:: test_clog_bans;
    "karda-cif-validation" >:: test_karda_cif;
    "cardalog foreign-main guards (5a/5b/5c)"
    >:: test_clog_foreign_main_guards;
  ]

let () = run_test_tt_main suite
